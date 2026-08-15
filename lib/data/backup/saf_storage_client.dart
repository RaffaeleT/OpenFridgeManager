import 'dart:io';

import 'package:saf_stream/saf_stream.dart';
import 'package:saf_util/saf_util.dart';

import 'backup_snapshot.dart';
import 'backup_storage_client.dart';

/// [BackupStorageClient] backed by the Storage Access Framework, scoped to a
/// single user-chosen folder tree.
///
/// # Why `pasteLocalFile`/`copyToLocalFile`
///
/// A database snapshot is megabytes; on Android 11+ `dart:io`'s `File` cannot
/// address a `content://` URI at all, so the transfer has to go through a SAF
/// plugin regardless. `saf_stream`'s `pasteLocalFile` (upload) and
/// `copyToLocalFile` (download) copy the bytes natively — on the platform
/// side, via `InputStream.copyTo(OutputStream)` — rather than marshalling them
/// through the Dart heap as a chunked stream would. That is the reason this
/// class exists as a thin wrapper rather than composing `readFileStream`/
/// `writeChunk`: those exist in the plugin for other use cases, but using them
/// here would reintroduce exactly the in-memory chunking this design avoids.
///
/// # MIME type
///
/// Snapshots are uploaded as `application/octet-stream` rather than a SQLite
/// specific MIME: SAF document providers do not need to interpret the file,
/// and `application/octet-stream` is the one type every provider is
/// guaranteed to accept without trying to reinterpret or transcode it (some
/// providers treat recognized media types specially, e.g. re-encoding images).
///
/// This adapter is kept deliberately thin — parameter marshalling and error
/// translation only, no decisions — so that the untested surface (it needs a
/// real Android document provider, unavailable on desktop test runs) is as
/// small as possible.
///
/// # What the plugins actually throw, and why nothing here is classified
///
/// Verified against `saf_util` 3.1.0 and `saf_stream` 4.0.1 (Kotlin sources in
/// `.pub-cache`): **every** failing path in the methods this class calls ends
/// in `result.error("PluginError", err.message, null)`. One error code for a
/// revoked grant, a deleted folder, a full disk and a provider crash alike; the
/// only thing that varies is `message`, which is the unstructured text of a
/// Java exception (`SecurityException`, `FileNotFoundException`, `IOException`,
/// or a bare `Exception("Directory not found")` raised by the plugin itself).
/// The typed codes that do exist (`NO_ACTIVITY`, `ALREADY_PICKING`,
/// `NOT_SUPPORTED`, `INVALID_ARGUMENT`) belong exclusively to the *picker*
/// methods, which this class never calls.
///
/// So this adapter classifies nothing: it wraps whatever arrives in
/// [BackupStorageException] and keeps the original as `cause`. Deciding *why*
/// an operation failed cannot be done by reading those messages — matching on
/// vendor- and locale-dependent exception text would be a guess, and a wrong
/// guess here tells the user to re-grant a permission when their disk is full,
/// or the reverse. `BackupService` instead establishes the one distinction that
/// matters, "is the grant still there", by asking
/// [hasWritePermission] *before* acting.
class SafStorageClient implements BackupStorageClient {
  /// Creates a client backed by the folder at [treeUri].
  ///
  /// [treeUri] is the SAF tree URI obtained from
  /// `SafUtil.pickDirectory(persistablePermission: true)` and persisted via
  /// `takePersistableUriPermission`. Callers are responsible for verifying the
  /// grant is still valid (see [hasWritePermission]) before constructing a
  /// client meant to be used — this class does not re-check it on every call.
  SafStorageClient(this.treeUri, {SafStream? safStream, SafUtil? safUtil})
    : _stream = safStream ?? SafStream(),
      _util = safUtil ?? SafUtil();

  /// The SAF tree URI of the chosen backup folder.
  final String treeUri;

  /// MIME type snapshots are written with. See the class doc for why this is
  /// not a SQLite-specific type.
  static const String snapshotMimeType = 'application/octet-stream';

  final SafStream _stream;
  final SafUtil _util;

  /// Whether the persisted permission on [treeUri] still allows writing.
  ///
  /// Delegates to `hasPersistedPermission`, which on the platform side walks
  /// `ContentResolver.persistedUriPermissions` and matches on the *document
  /// id* — so it reports the truth after a reboot (the grant survives) and
  /// after the user clears app data, uninstalls, or deletes/moves the folder
  /// (it does not). The saved URI is never assumed still valid.
  @override
  Future<bool> hasWritePermission() {
    return _util.hasPersistedPermission(treeUri, checkWrite: true);
  }

  @override
  Future<List<BackupSnapshot>> listSnapshots() async {
    return _translate('list snapshots', () async {
      final entries = await _util.list(treeUri);
      final snapshots = <BackupSnapshot>[];
      for (final entry in entries) {
        if (entry.isDir) {
          continue;
        }
        final parsed = BackupSnapshotNaming.parse(entry.name);
        if (parsed == null) {
          // Not one of ours (or written by a future format). Skipping keeps it
          // invisible to retention, which must never delete a file it cannot
          // identify.
          continue;
        }
        snapshots.add(
          BackupSnapshot(
            uri: entry.uri,
            name: entry.name,
            createdAt: parsed.createdAt,
            sizeBytes: entry.length,
            schemaVersion: parsed.schemaVersion,
            deviceId: parsed.deviceId,
          ),
        );
      }
      snapshots.sort((a, b) => b.name.compareTo(a.name));
      return snapshots;
    });
  }

  @override
  Future<BackupSnapshot> uploadSnapshot({
    required String fileName,
    required File file,
  }) async {
    return _translate('upload snapshot', () async {
      final length = await file.length();
      final result = await _stream.pasteLocalFile(
        file.path,
        treeUri,
        fileName,
        snapshotMimeType,
        overwrite: true,
      );
      final parsed = BackupSnapshotNaming.parse(fileName);
      return BackupSnapshot(
        uri: result.uri.toString(),
        name: result.fileName ?? fileName,
        createdAt: parsed?.createdAt ?? DateTime.now().toUtc(),
        sizeBytes: length,
        schemaVersion: parsed?.schemaVersion,
        deviceId: parsed?.deviceId,
      );
    });
  }

  @override
  Future<void> downloadSnapshot({
    required String uri,
    required File destination,
  }) async {
    return _translate('download snapshot', () async {
      await destination.parent.create(recursive: true);
      await _stream.copyToLocalFile(uri, destination.path);
    });
  }

  @override
  Future<void> deleteSnapshot(String uri) async {
    return _translate('delete snapshot', () async {
      try {
        await _util.delete(uri, false);
      } on Object {
        if (!await _util.exists(uri, false)) {
          // Already deleted — the desired end state. See the interface doc.
          return;
        }
        rethrow;
      }
    });
  }

  /// Runs [action], converting plugin errors into [BackupStorageException].
  Future<T> _translate<T>(String what, Future<T> Function() action) async {
    try {
      return await action();
    } on BackupStorageException {
      rethrow;
    } on FileSystemException catch (e, stack) {
      Error.throwWithStackTrace(
        BackupStorageException('Failed to $what: ${e.message}', cause: e),
        stack,
      );
    } on Object catch (e, stack) {
      Error.throwWithStackTrace(
        BackupStorageException('Failed to $what: $e', cause: e),
        stack,
      );
    }
  }
}
