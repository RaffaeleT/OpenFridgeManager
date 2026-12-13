import 'dart:io';

import 'backup_snapshot.dart';

/// The storage operations the backup feature needs, expressed without any
/// vendor-specific type.
///
/// # Why this interface exists
///
/// Every operation below is an I/O call against wherever the user chose to
/// keep their backups. Testing the backup/retention/restore logic against a
/// real folder is either impossible in CI (a SAF tree requires a live Android
/// document provider) or unacceptable in general (a restore test would
/// overwrite real data). Narrowing storage to these four operations means
/// `BackupService` — where all the risky decisions live — can be exercised
/// end to end against `FakeBackupStorageClient`, with only the thin
/// `SafStorageClient` adapter left unverified without a device.
///
/// Implementations must translate transport errors into
/// [BackupStorageException] so callers can map them onto `BackupFailureReason`
/// without importing any vendor-specific storage package.
abstract interface class BackupStorageClient {
  /// Whether the destination is still reachable *and writable* by this app.
  ///
  /// # Why this is on the interface and not just on the SAF implementation
  ///
  /// It is the only reliable way to produce
  /// `BackupFailureReason.permissionRevoked`. The SAF plugins collapse every
  /// native failure into a single `PlatformException(code: 'PluginError')`
  /// whose only distinguishing feature is the raw text of a Java exception
  /// message (see `SafStorageClient` for the evidence), so a revoked grant
  /// cannot be told apart from a full disk *after the fact*. Asking before
  /// acting can.
  ///
  /// That makes the check a precondition of the operation rather than an
  /// implementation detail of one backend, which is what puts it here: the
  /// service has to be able to ask through the seam, and
  /// `FakeBackupStorageClient` has to be able to answer "no" so the
  /// revoked-permission path is testable without an Android device. The
  /// alternative — downcasting to the concrete client inside the service —
  /// would defeat the seam and leave that path permanently unverified.
  ///
  /// Implementations return `false` rather than throwing when the answer is
  /// simply "no". A throw here means the question itself could not be answered.
  Future<bool> hasWritePermission();

  /// Lists the snapshots in the backup destination, newest first.
  ///
  /// Files that are not recognizable snapshot names are omitted: retention
  /// must never delete a file it does not understand.
  Future<List<BackupSnapshot>> listSnapshots();

  /// Uploads [file] to the backup destination under [fileName], returning the
  /// created snapshot.
  Future<BackupSnapshot> uploadSnapshot({
    required String fileName,
    required File file,
  });

  /// Downloads the snapshot at [uri] into [destination].
  ///
  /// [destination] must be a path the caller owns and is prepared to see left
  /// in a partially written state: implementations stream to it and do not
  /// clean up after a failure, because the caller needs to decide whether a
  /// partial file is worth resuming or discarding.
  Future<void> downloadSnapshot({
    required String uri,
    required File destination,
  });

  /// Deletes the snapshot at [uri].
  ///
  /// Completes normally when the file is already gone: retention is allowed to
  /// race with another device's retention pass, and "the file I wanted removed
  /// is not there" is the desired end state either way.
  Future<void> deleteSnapshot(String uri);
}

/// What kind of failure a [BackupStorageException] reports, when the backend
/// can tell (ADR-11, D1).
///
/// Only backends with structured errors set it. Google Drive answers with an
/// HTTP status and a `reason`, so `DriveBackupStorageClient` classifies; the
/// SAF plugins collapse every failure into one opaque `PluginError` (see
/// `SafStorageClient`), so that adapter leaves the kind `null` rather than
/// guess. `BackupService._failureFrom` stays the single place that turns a kind
/// into a `BackupFailureReason`.
enum BackupStorageErrorKind {
  /// No access token can be obtained without user interaction, or the backend
  /// rejected the one it got (HTTP 401, or a 403 for missing scopes).
  ///
  /// Never fixed by retrying in the background: only a user action
  /// ("Reconnect Google Drive") can re-authorize.
  authorizationRequired,

  /// The addressed file or folder does not exist (HTTP 404).
  notFound,

  /// The account's storage is full.
  quotaExceeded,

  /// The request never got an HTTP answer: no connectivity, DNS, TLS, a reset
  /// connection.
  network,
}

/// A storage-level failure raised by a [BackupStorageClient].
///
/// Deliberately coarse: it carries just enough for the service layer to pick a
/// `BackupFailureReason`, and keeps the original error for logging.
class BackupStorageException implements Exception {
  /// Creates an exception describing a failed storage call.
  const BackupStorageException(this.message, {this.cause, this.kind});

  /// A loggable description of what failed.
  final String message;

  /// The underlying error.
  final Object? cause;

  /// The classified failure, or `null` when the backend cannot tell (always
  /// `null` for SAF). See [BackupStorageErrorKind].
  final BackupStorageErrorKind? kind;

  @override
  String toString() =>
      'BackupStorageException($message, kind: $kind, cause: $cause)';
}
