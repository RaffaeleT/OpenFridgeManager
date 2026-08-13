import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../../core/result.dart';
import '../db/app_database.dart';
import '../db/migrations/schema_migrations.dart';
import 'database_file_swapper.dart';
import 'drive_api_client.dart';
import 'drive_failure_reason.dart';
import 'drive_snapshot.dart';
import 'snapshot_validator.dart';

/// Creates, prunes and restores database snapshots on Google Drive.
///
/// # Snapshot, not sync
///
/// v1 backs up the whole database as one file and restores it wholesale. It
/// does not merge two devices' changes — see ADR-04 for why that is the right
/// trade for a first release and how the `updatedAt`/`deletedAt`/`syncVersion`/
/// `sourceDeviceId` columns already on every row let a later release add
/// last-writer-wins merging without a destructive migration.
///
/// The consequence the user must understand, and which the restore UI states
/// explicitly, is that **restoring replaces everything**: changes made on this
/// device since the snapshot are gone.
class DriveBackupService {
  /// Creates a backup service.
  ///
  /// [databasePath] is the live database file; [workingDirectory] is where
  /// snapshots are staged. They must be on the same filesystem — the restore
  /// relies on [File.rename] being atomic, which only holds within one device
  /// — so callers pass the database's own directory.
  DriveBackupService({
    required this.database,
    required this.client,
    required this.databasePath,
    required this.workingDirectory,
    required this.deviceId,
    this.retainedSnapshots = defaultRetainedSnapshots,
    SnapshotValidator? validator,
    DateTime Function()? now,
  }) : _validator =
           validator ??
           const SnapshotValidator(supportedSchemaVersion: kSchemaVersion),
       _now = now ?? DateTime.now;

  /// The live database, used to produce snapshots with `VACUUM INTO`.
  final AppDatabase database;

  /// The Drive API this service uploads to and downloads from.
  final DriveApiClient client;

  /// Absolute path of the live database file.
  final String databasePath;

  /// Directory used to stage snapshots and downloads.
  final String workingDirectory;

  /// Identifier of this installation, embedded in snapshot names.
  final String deviceId;

  final SnapshotValidator _validator;
  final DateTime Function() _now;

  /// How many snapshots are kept in `appDataFolder`.
  ///
  /// Five. The value trades Drive quota against how far back the user can go,
  /// and five covers the realistic recovery cases: an accidental bulk delete
  /// noticed a few sessions later, or a device replaced after a couple of
  /// days. Keeping only one would mean a backup taken *after* the mistake has
  /// already overwritten the good copy — the single most likely way a backup
  /// system fails its user — and keeping many multiplies a multi-megabyte file
  /// in a 15 GB quota shared with the user's Gmail and photos.
  static const int defaultRetainedSnapshots = 5;

  /// Name of the file the snapshot is staged into before upload.
  static const String stagingFileName = 'ofm-snapshot-staging.sqlite';

  /// Name of the file a snapshot is downloaded into before validation.
  static const String incomingFileName = 'ofm-restore-incoming.sqlite';

  /// How many snapshots to keep on Drive.
  final int retainedSnapshots;

  /// The swapper used to replace the live database during a restore.
  DatabaseFileSwapper get swapper =>
      DatabaseFileSwapper(databasePath: databasePath);

  /// Uploads a fresh snapshot and prunes old ones.
  Future<Result<DriveSnapshot>> backupNow() async {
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
          cause: DriveFailureReason.io,
        ),
      );
    }

    try {
      final name = DriveSnapshotNaming.buildFileName(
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
    } on DriveApiException catch (e) {
      return Result.failure(_failureFrom(e));
    } finally {
      await _deleteQuietly(staging);
    }
  }

  /// Lists the snapshots available for restore, newest first.
  Future<Result<List<DriveSnapshot>>> listSnapshots() async {
    try {
      return Result.success(await client.listSnapshots());
    } on DriveApiException catch (e) {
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
    DriveSnapshot snapshot, {
    required Future<void> Function() beforeSwap,
    required Future<void> Function() afterSwap,
  }) async {
    final incoming = File(p.join(workingDirectory, incomingFileName));
    await _deleteQuietly(incoming);

    // Step 1: download.
    try {
      await client.downloadSnapshot(fileId: snapshot.id, destination: incoming);
    } on DriveApiException catch (e) {
      await _deleteQuietly(incoming);
      return Result.failure(_failureFrom(e));
    } on FileSystemException catch (e) {
      await _deleteQuietly(incoming);
      return Result.failure(
        Failure(
          'Could not write the downloaded snapshot: ${e.message}',
          cause: DriveFailureReason.io,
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
          cause: DriveFailureReason.io,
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
          cause: DriveFailureReason.corruptedSnapshot,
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
  Future<void> _pruneOldSnapshots() async {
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
          await client.deleteSnapshot(snapshot.id);
        } on DriveApiException {
          // One stubborn file must not stop the rest of the pass.
          continue;
        }
      }
    } on DriveApiException {
      return;
    }
  }

  Failure _failureFrom(DriveApiException e) {
    final reason = switch (e.statusCode) {
      401 || 403 when _isAuthMessage(e) => DriveFailureReason.notAuthorized,
      401 => DriveFailureReason.notAuthenticated,
      403 => DriveFailureReason.quota,
      404 => DriveFailureReason.snapshotNotFound,
      429 => DriveFailureReason.quota,
      null when e.isNetwork => DriveFailureReason.network,
      _ => DriveFailureReason.unexpected,
    };
    return Failure(e.message, cause: reason);
  }

  static bool _isAuthMessage(DriveApiException e) {
    final message = e.message.toLowerCase();
    return message.contains('insufficient') ||
        message.contains('scope') ||
        message.contains('unauthorized');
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
