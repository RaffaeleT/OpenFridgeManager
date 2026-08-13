import 'dart:io';

import 'drive_snapshot.dart';

/// The subset of the Google Drive API this app needs, expressed without any
/// `googleapis` type.
///
/// # Why this interface exists
///
/// Every operation below is a network call against the user's real Drive.
/// Testing the backup/retention/restore logic against the real API is
/// impossible in CI (it needs credentials) and unacceptable in general (a
/// restore test would overwrite real data). Narrowing Drive to these four
/// operations means `DriveBackupService` — where all the risky decisions live
/// — can be exercised end to end against `FakeDriveApiClient`, with only the
/// thin `GoogleApisDriveClient` adapter left unverified without credentials.
///
/// Implementations must translate transport errors into
/// [DriveApiException] so callers can map them onto `DriveFailureReason`
/// without importing `googleapis` or `http`.
abstract interface class DriveApiClient {
  /// Lists the snapshots in `appDataFolder`, newest first.
  ///
  /// Files that are not recognizable snapshot names are omitted: retention
  /// must never delete a file it does not understand.
  Future<List<DriveSnapshot>> listSnapshots();

  /// Uploads [file] to `appDataFolder` under [fileName], returning the created
  /// snapshot.
  Future<DriveSnapshot> uploadSnapshot({
    required String fileName,
    required File file,
  });

  /// Downloads the snapshot [fileId] into [destination].
  ///
  /// [destination] must be a path the caller owns and is prepared to see left
  /// in a partially written state: implementations stream to it and do not
  /// clean up after a failure, because the caller needs to decide whether a
  /// partial file is worth resuming or discarding.
  Future<void> downloadSnapshot({
    required String fileId,
    required File destination,
  });

  /// Deletes the snapshot [fileId].
  ///
  /// Completes normally when the file is already gone: retention is allowed to
  /// race with another device's retention pass, and "the file I wanted removed
  /// is not there" is the desired end state either way.
  Future<void> deleteSnapshot(String fileId);
}

/// A transport-level or API-level failure raised by a [DriveApiClient].
///
/// Deliberately coarse: it carries just enough for the service layer to pick a
/// `DriveFailureReason`, and keeps the original error for logging.
class DriveApiException implements Exception {
  /// Creates an exception describing a failed Drive call.
  const DriveApiException(this.message, {this.statusCode, this.cause});

  /// A loggable description of what failed.
  final String message;

  /// The HTTP status code Drive responded with, when there was a response.
  final int? statusCode;

  /// The underlying error.
  final Object? cause;

  /// Whether this failure was caused by the request never reaching Drive.
  bool get isNetwork => statusCode == null && cause is! FormatException;

  @override
  String toString() =>
      'DriveApiException($message, status: $statusCode, cause: $cause)';
}
