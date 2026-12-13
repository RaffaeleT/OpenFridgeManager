import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../../core/result.dart';
import '../db/app_database.dart';
import '../db/migrations/schema_migrations.dart';
import 'backup_failure_reason.dart';
import 'backup_snapshot.dart';
import 'backup_storage_client.dart';
import 'database_file_swapper.dart';
import 'snapshot_validator.dart';

/// Creates, prunes and restores database snapshots in the chosen backup
/// folder.
///
/// # Snapshot, not sync
///
/// v1 backs up the whole database as one file and restores it wholesale. It
/// does not merge two devices' changes — see ADR-04 for why that is the right
/// trade for a first release and how the `updatedAt`/`deletedAt`/`syncVersion`/
/// `sourceDeviceId` columns already on every row let a later release add
/// last-writer-wins merging without a destructive migration.
///
/// # Where the snapshots go
///
/// Behind [BackupStorageClient]: a SAF folder (ADR-05) or, since ADR-11, the
/// app's folder in Google Drive; this class does not know which. The text below
/// describes the SAF case, which sets the stricter constraints.
///
/// A folder the user picks, reached only through the persisted Storage Access
/// Framework grant recorded in `app_settings.backup_folder_uri`. Two
/// consequences run through this class: the app has no ambient right to that
/// folder and must verify the grant before writing (see [_ensureWritable]), and
/// the folder is *shared* with whatever else the user keeps there, so nothing
/// here may delete a file it did not recognize as its own (see
/// [_pruneOldSnapshots]).
///
/// The consequence the user must understand, and which the restore UI states
/// explicitly, is that **restoring replaces everything**: changes made on this
/// device since the snapshot are gone.
class BackupService {
  /// Creates a backup service.
  ///
  /// [databasePath] is the live database file; [workingDirectory] is where
  /// snapshots are staged. They must be on the same filesystem — the restore
  /// relies on [File.rename] being atomic, which only holds within one device
  /// — so callers pass the database's own directory.
  ///
  /// [retainedSnapshots] comes from `app_settings.retained_snapshots`; `0`
  /// means "never delete anything". It defaults to
  /// [defaultRetainedSnapshots] only so tests and callers that do not care can
  /// omit it — the app passes the stored value.
  BackupService({
    required this.database,
    required this.client,
    required this.databasePath,
    required this.workingDirectory,
    required this.deviceId,
    this.retainedSnapshots = defaultRetainedSnapshots,
    SnapshotValidator? validator,
    DateTime Function()? now,
  }) : assert(
         retainedSnapshots >= 0,
         'retainedSnapshots must be >= 0 (0 means "keep every snapshot"); a '
         'negative value would make the retention window meaningless.',
       ),
       _validator =
           validator ??
           const SnapshotValidator(supportedSchemaVersion: kSchemaVersion),
       _now = now ?? DateTime.now;

  /// The live database, used to produce snapshots with `VACUUM INTO`.
  final AppDatabase database;

  /// The backup destination this service uploads to and downloads from.
  final BackupStorageClient client;

  /// Absolute path of the live database file.
  final String databasePath;

  /// Directory used to stage snapshots and downloads.
  final String workingDirectory;

  /// Identifier of this installation, embedded in snapshot names.
  final String deviceId;

  final SnapshotValidator _validator;
  final DateTime Function() _now;

  /// Default number of snapshots kept in the backup folder.
  ///
  /// Five. The value trades space in the user's own folder against how far back
  /// they can go, and five covers the realistic recovery cases: an accidental
  /// bulk delete noticed a few sessions later, or a device replaced after a
  /// couple of days. Keeping only one would mean a backup taken *after* the
  /// mistake has already overwritten the good copy — the single most likely way
  /// a backup system fails its user — and keeping many multiplies a
  /// multi-megabyte file in a folder the user may be syncing elsewhere.
  ///
  /// Mirrors the column default in `app_settings.retained_snapshots`; the
  /// stored value is what actually applies at runtime.
  static const int defaultRetainedSnapshots = 5;

  /// Name of the file the snapshot is staged into before upload.
  static const String stagingFileName = 'ofm-snapshot-staging.sqlite';

  /// Name of the file a snapshot is downloaded into before validation.
  static const String incomingFileName = 'ofm-restore-incoming.sqlite';

  /// How many snapshots to keep in the backup folder.
  ///
  /// **`0` means "keep everything, never delete", not "keep zero"** — the
  /// sentinel defined by `app_settings.retained_snapshots`, whose column doc
  /// requires pruning to short-circuit on it *before* computing a window.
  /// [_pruneOldSnapshots] does exactly that: read as a literal count, `0` would
  /// delete every backup the user has.
  final int retainedSnapshots;

  /// The swapper used to replace the live database during a restore.
  DatabaseFileSwapper get swapper =>
      DatabaseFileSwapper(databasePath: databasePath);

  /// Uploads a fresh snapshot and prunes old ones.
  ///
  /// The persisted permission on the destination is verified *first*, before
  /// any work is done: see [_ensureWritable].
  Future<Result<BackupSnapshot>> backupNow() async {
    final permission = await _ensureWritable();
    if (permission != null) {
      return Result.failure(permission);
    }

    final staging = File(p.join(workingDirectory, stagingFileName));
    try {
      await _createSnapshotFile(staging);
    } on Object catch (e) {
      await _deleteQuietly(staging);
      // Every way `VACUUM INTO` can fail here — no space left, an unwritable
      // directory, a locked database — is an I/O problem from the user's point
      // of view, and the message carries the detail for the log.
      return Result.failure(
        Failure(
          'Could not create a snapshot of the local database: $e',
          cause: BackupFailureReason.io,
        ),
      );
    }

    try {
      final name = BackupSnapshotNaming.buildFileName(
        createdAt: _now(),
        schemaVersion: kSchemaVersion,
        deviceId: deviceId,
      );
      final uploaded = await client.uploadSnapshot(
        fileName: name,
        file: staging,
      );

      // Retention runs after a *successful* upload, never before: pruning
      // first would, on an upload that then fails, leave the user with fewer
      // backups than they started with in exchange for nothing.
      await _pruneOldSnapshots();

      return Result.success(uploaded);
    } on BackupStorageException catch (e) {
      return Result.failure(_failureFrom(e));
    } finally {
      await _deleteQuietly(staging);
    }
  }

  /// Lists the snapshots available for restore, newest first.
  ///
  /// Only files whose names this app recognizes are returned — the client drops
  /// the rest (see `BackupStorageClient.listSnapshots`). The backup folder
  /// belongs to the user and may hold anything else they keep there, and that
  /// filtering is load-bearing twice over: it keeps retention from deleting a
  /// file it cannot identify, and it keeps the restore picker from offering a
  /// stranger's file as if this app had written it.
  ///
  /// No permission pre-check here, unlike [backupNow]: listing is read-only, so
  /// a lost grant costs the user an error message rather than a failed write,
  /// and paying a platform round trip to predict what the very next call is
  /// about to reveal would buy nothing.
  Future<Result<List<BackupSnapshot>>> listSnapshots() async {
    try {
      return Result.success(await client.listSnapshots());
    } on BackupStorageException catch (e) {
      return Result.failure(_failureFrom(e));
    }
  }

  /// Downloads [snapshot], validates it and replaces the local database.
  ///
  /// # Ordering, and why it is what it is
  ///
  /// 1. Download to a staging file. A failure here leaves the live database
  ///    untouched — nothing has been closed yet.
  /// 2. Validate the downloaded bytes ([SnapshotValidator]). A failure here
  ///    also leaves everything untouched. Together, steps 1–2 mean every
  ///    detectable problem is caught while the cost of stopping is zero.
  /// 3. Close the database. Only now is the app without a connection, and only
  ///    now can the file be moved safely: drift runs SQLite on a background
  ///    isolate (`NativeDatabase.createBackgroundConnection`), and swapping the
  ///    file underneath a live connection would corrupt both. [beforeSwap] is
  ///    the caller's hook to tear down the provider graph that owns the
  ///    connection.
  /// 4. Swap the files ([DatabaseFileSwapper.swapIn]), which keeps the old
  ///    database as a safety copy and puts it back if the move fails.
  /// 5. Reopen and read ([afterSwap]). If *that* fails — a database that
  ///    passed validation but cannot be opened in place — roll back to the
  ///    safety copy and report failure.
  /// 6. Only after a successful reopen, discard the safety copy.
  ///
  /// The caller supplies [beforeSwap] and [afterSwap] because closing and
  /// reopening the database is a Riverpod concern (invalidating
  /// `databaseProvider`) that this data-layer class must not reach into.
  Future<Result<void>> restore(
    BackupSnapshot snapshot, {
    required Future<void> Function() beforeSwap,
    required Future<void> Function() afterSwap,
  }) async {
    final incoming = File(p.join(workingDirectory, incomingFileName));
    await _deleteQuietly(incoming);

    // Step 1: download.
    try {
      await client.downloadSnapshot(uri: snapshot.uri, destination: incoming);
    } on BackupStorageException catch (e) {
      await _deleteQuietly(incoming);
      return Result.failure(await _downloadFailure(e, snapshot));
    } on FileSystemException catch (e) {
      await _deleteQuietly(incoming);
      return Result.failure(
        Failure(
          'Could not write the downloaded snapshot: ${e.message}',
          cause: BackupFailureReason.io,
        ),
      );
    }

    // Step 2: validate before anything is touched.
    final validation = await _validator.validate(incoming);
    if (!validation.isValid) {
      await _deleteQuietly(incoming);
      return Result.failure(
        Failure(validation.message!, cause: validation.reason),
      );
    }

    // Step 3: close the live database.
    await beforeSwap();

    final swapper = this.swapper;
    // Step 4: swap, with the previous database preserved as a safety copy.
    try {
      await swapper.swapIn(incoming);
    } on FileSystemException catch (e) {
      await _deleteQuietly(incoming);
      // `swapIn` already restored the previous state; reopen it so the app is
      // usable again. Best effort, and for the same reason as in step 5: the
      // user's database is already back on disk, and a reopen that fails must
      // still be reported as this typed I/O failure rather than thrown.
      try {
        await afterSwap();
      } on Object {
        // Ignored: the original database is in place; a restart will open it.
      }
      return Result.failure(
        Failure(
          'Could not replace the local database: ${e.message}',
          cause: BackupFailureReason.io,
        ),
      );
    }

    // Step 5: reopen and prove the restored database actually works.
    try {
      await afterSwap();
    } on Object {
      // Validation passed but the database is unusable in place. The safety
      // copy is the user's original data: put it back and reopen that.
      //
      // The rollback itself is what protects the user's data, and it has
      // already happened once `rollback()` returns — the original file is back
      // at `databasePath`. Reopening it is a separate, best-effort step: the
      // reopen hook rebuilds the Riverpod graph, and it can fail for reasons
      // that have nothing to do with which file is on disk (the isolate
      // spawning drift's SQLite connection failing, a migration erroring, the
      // process being out of memory). Letting *that* throw out of `restore`
      // would replace a typed `Result.failure` — the contract every caller
      // relies on — with an unhandled async error, and the user would be told
      // nothing at the exact moment they most need to hear that their own data
      // is intact. So it is swallowed, and the failure is reported either way.
      await swapper.rollback();
      try {
        await afterSwap();
      } on Object {
        // Deliberately ignored: see above. The database file on disk is the
        // user's original either way; the app may need a restart to open it.
      }
      return const Result.failure(
        Failure(
          'The restored database could not be opened; the previous database '
          'has been kept.',
          cause: BackupFailureReason.corruptedSnapshot,
        ),
      );
    } finally {
      // Whatever happened, the staged download is no longer needed. It has
      // either been renamed into place (so this is a no-op) or abandoned.
      await _deleteQuietly(incoming);
    }

    // Step 6: commit. Past this point there is no way back, which is exactly
    // why it is last.
    await swapper.discardSafetyCopy();
    return const Result.success(null);
  }

  /// Writes a consistent copy of the live database to [destination].
  ///
  /// `VACUUM INTO` is used rather than copying the file: it produces a
  /// transactionally consistent, defragmented copy *while the app keeps
  /// running*, taking a read lock only for the duration of the copy. Copying
  /// the file bytes instead would capture whatever half-written page happened
  /// to be on disk, and would need the journal to be copied with it to mean
  /// anything.
  Future<void> _createSnapshotFile(File destination) async {
    // VACUUM INTO refuses to overwrite an existing file.
    await _deleteQuietly(destination);
    await destination.parent.create(recursive: true);
    await database.customStatement('VACUUM INTO ?', <Object?>[
      destination.path,
    ]);
  }

  /// Deletes everything beyond the [retainedSnapshots] most recent snapshots.
  ///
  /// Failures are swallowed: retention is housekeeping, and a backup that
  /// uploaded successfully must not be reported as failed because a *deletion*
  /// of an old file did not go through. The next pass retries.
  ///
  /// Two things this must never do, both of which matter more now that the
  /// destination is a folder of the *user's* choosing rather than a private
  /// `appDataFolder`:
  ///
  /// - Delete anything when [retainedSnapshots] is `0`, which means "keep
  ///   everything" and is checked before any window is computed.
  /// - Delete a file it does not recognize. That guarantee is upstream, in
  ///   `listSnapshots`: it drops every name `BackupSnapshotNaming.parse`
  ///   returns `null` for, so unrecognized files are not merely skipped here —
  ///   they are never visible to this method at all. Whatever else the user
  ///   keeps in that folder is therefore unreachable from the delete path by
  ///   construction, not by a conditional that a later edit could invert.
  Future<void> _pruneOldSnapshots() async {
    // "Keep everything" — the `0` sentinel. Deliberately before the listing:
    // there is nothing to decide, and not even reading the folder is the
    // clearest expression of "this pass deletes nothing".
    if (retainedSnapshots == 0) {
      return;
    }
    try {
      final snapshots = await client.listSnapshots();
      if (snapshots.length <= retainedSnapshots) {
        return;
      }
      // `listSnapshots` returns newest first; everything past the retention
      // window is expendable.
      final expired = snapshots.sublist(retainedSnapshots);
      for (final snapshot in expired) {
        try {
          await client.deleteSnapshot(snapshot.uri);
        } on BackupStorageException {
          // One stubborn file must not stop the rest of the pass.
          continue;
        }
      }
    } on BackupStorageException {
      return;
    }
  }

  /// Verifies the destination still accepts writes, returning a [Failure] when
  /// it does not and `null` when it does.
  ///
  /// # Why this is a precondition and not error handling
  ///
  /// A SAF grant is persisted, so it survives reboots — but it is dropped when
  /// the user clears the app's data, uninstalls it, or deletes or moves the
  /// chosen folder. The stored URI therefore cannot be assumed valid just
  /// because it is stored, and the app finds out only by asking.
  ///
  /// Asking *first* is what makes [BackupFailureReason.permissionRevoked]
  /// trustworthy at all: the plugins report a lost grant with the same opaque
  /// `PluginError` they report a full disk with (see [_failureFrom]), so a
  /// revoked permission is not recoverable from the thrown error afterwards.
  /// It also avoids paying for a multi-megabyte `VACUUM INTO` before
  /// discovering the result cannot be written anywhere.
  ///
  /// This is a check, not a lock. The grant can still be revoked in the window
  /// between this call and the upload, in which case the upload fails and is
  /// reported as [BackupFailureReason.unexpected] — a worse message, but not a
  /// worse outcome: `backupNow` only ever *adds* a file, so a backup that dies
  /// midway leaves the local database and every existing snapshot untouched.
  /// Retention is the only destructive step and runs strictly after a
  /// successful upload.
  Future<Failure?> _ensureWritable() async {
    final bool writable;
    try {
      writable = await client.hasWritePermission();
    } on Object catch (e) {
      // A backend that *can* say why the question failed (Drive: "no token
      // without UI") is translated like any other storage failure. An
      // unclassified one (SAF, `kind == null`) gets the answer below,
      // unchanged.
      if (e is BackupStorageException && e.kind != null) {
        return _failureFrom(e);
      }
      // The question itself failed. That is not evidence the grant is gone, so
      // it must not be reported as a revoked permission — telling the user to
      // re-pick their folder when the provider merely hiccuped sends them to
      // fix something that is not broken.
      return Failure(
        'Could not verify access to the backup folder: $e',
        cause: BackupFailureReason.unexpected,
      );
    }
    if (!writable) {
      return const Failure(
        'The app no longer has permission to write to the backup folder. '
        'Choose it again to restore access.',
        cause: BackupFailureReason.permissionRevoked,
      );
    }
    return null;
  }

  /// Maps a storage-layer failure onto a typed [Failure].
  ///
  /// # Why this classifies so little
  ///
  /// `SafStorageClient` documents the evidence in full; the short version is
  /// that `saf_util` 3.1.0 and `saf_stream` 4.0.1 funnel *every* failure in the
  /// methods used here into one `PlatformException(code: 'PluginError')`, whose
  /// `message` is the raw text of whatever Java exception occurred. A revoked
  /// grant, a deleted document, a full disk and an unmounted volume are
  /// therefore indistinguishable by code, and separable only by matching on
  /// exception text that varies by Android version, OEM and document provider.
  ///
  /// This function does not do that matching. The rule the task fixes, and the
  /// right one, is that an unreliable classification is worse than none:
  /// `unexpected` produces a generic message and leaves the log to explain,
  /// whereas a wrong `permissionRevoked` sends the user to re-grant a
  /// permission that was never lost, and a wrong `snapshotNotFound` tells them
  /// a backup they still have is gone. Both are actively misleading about an
  /// operation whose failure mode is data loss.
  ///
  /// So the two reasons this app *can* establish are established elsewhere,
  /// structurally rather than by inspection:
  ///
  /// - [BackupFailureReason.permissionRevoked] comes from [_ensureWritable],
  ///   which asks before acting.
  /// - [BackupFailureReason.folderNotChosen] is decided before a service exists
  ///   at all: with no folder there is no client to construct, so no call can
  ///   fail this way. The controller reports it (see
  ///   `BackupDestinationController`, S4).
  /// - [BackupFailureReason.snapshotNotFound] is reachable only where the
  ///   *caller* supplies the missing-document context: see [_downloadFailure].
  /// - [BackupFailureReason.io] is likewise raised where the I/O is this app's
  ///   own — `FileSystemException` on the local staging path — not guessed from
  ///   a platform message.
  ///
  /// If a future `saf_stream` gains real error codes, this is the single place
  /// that should learn to read them.
  ///
  /// # Classified backends (ADR-11)
  ///
  /// Google Drive does have real error codes, and its adapter reports them as
  /// [BackupStorageException.kind]. Only one is turned into its own reason:
  /// [BackupStorageErrorKind.authorizationRequired] becomes
  /// [BackupFailureReason.authorizationRequired], because it is the one that
  /// changes what the user must do (reconnect) and what background code must
  /// not do (prompt). The other kinds stay `unexpected` with their message for
  /// the log: telling "no network" or "Drive full" apart in the UI would need
  /// reasons of their own, which nothing asks for yet. `kind == null` (SAF)
  /// keeps exactly the behaviour described above.
  Failure _failureFrom(BackupStorageException e) => failureFromStorage(e);

  /// The translation [_failureFrom] performs, exposed for the one caller
  /// outside this class that receives a [BackupStorageException] directly:
  /// the Settings controller, when it prepares the Drive folder before any
  /// service exists. Public so that translation still lives in one place.
  static Failure failureFromStorage(BackupStorageException e) {
    return switch (e.kind) {
      BackupStorageErrorKind.authorizationRequired => Failure(
        e.message,
        cause: BackupFailureReason.authorizationRequired,
      ),
      _ => Failure(e.message, cause: BackupFailureReason.unexpected),
    };
  }

  /// Maps a failed *download* onto a typed [Failure].
  ///
  /// Separate from [_failureFrom] for one reason: here, and only here, the app
  /// holds information the error does not carry. The snapshot being downloaded
  /// was listed a moment ago, so if it is no longer in the folder the failure
  /// is [BackupFailureReason.snapshotNotFound] — the ordinary outcome of
  /// retention on another device pruning it between listing and restoring, and
  /// worth telling the user plainly ("that backup is gone, pick another")
  /// rather than as an unexplained error.
  ///
  /// The existence probe is what makes this a fact rather than a guess, and it
  /// is deliberately re-checked *after* the failure instead of before: a
  /// pre-check would be a second round trip on every restore and would still
  /// race. Note the asymmetry with `permissionRevoked` — a missing document can
  /// be confirmed after the fact because "is it there?" is still answerable,
  /// whereas a revoked grant makes every subsequent question unanswerable too,
  /// which is why that one has to be asked first.
  ///
  /// If the probe itself fails or reports the file present, the original
  /// classification stands.
  Future<Failure> _downloadFailure(
    BackupStorageException e,
    BackupSnapshot snapshot,
  ) async {
    try {
      final snapshots = await client.listSnapshots();
      final stillThere = snapshots.any((s) => s.uri == snapshot.uri);
      if (!stillThere) {
        return Failure(
          'That backup is no longer in the backup folder; it may have been '
          'deleted or replaced. (${e.message})',
          cause: BackupFailureReason.snapshotNotFound,
        );
      }
    } on BackupStorageException {
      // Could not confirm. Fall through to the unclassified mapping rather
      // than assert something unverified about the user's backups.
    }
    return _failureFrom(e);
  }

  Future<void> _deleteQuietly(File file) async {
    try {
      if (file.existsSync()) {
        await file.delete();
      }
    } on FileSystemException {
      // Staging leftovers are harmless; the next run overwrites them.
    }
  }
}
