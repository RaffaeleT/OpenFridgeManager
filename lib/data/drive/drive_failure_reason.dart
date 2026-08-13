/// Why a Google Drive backup or restore operation failed.
///
/// Carried as [Failure.cause] (see `lib/core/result.dart`) rather than as a
/// `Failure` subclass, because `Failure` is declared `final` and cannot be
/// extended. This mirrors `OffFailureReason` and lets the Settings UI branch on
/// `failure.cause` — the distinction matters here: "not signed in" is fixed by
/// tapping *Connect*, "no network" by waiting, and "incompatible schema" by
/// updating the app, and telling the user the wrong one wastes their time on an
/// operation whose failure mode is data loss.
enum DriveFailureReason {
  /// No Google account is connected, or the stored authorization was revoked.
  ///
  /// Recoverable by running the sign-in flow again.
  notAuthenticated,

  /// The user is signed in but has not granted (or has withdrawn) the
  /// `drive.appdata` scope.
  ///
  /// Distinct from [notAuthenticated] because the remedy is different: the app
  /// must request the scope incrementally, not sign the user in again.
  notAuthorized,

  /// The device is offline, or the request could not reach Drive.
  network,

  /// Drive rejected the request because the account is out of storage, or the
  /// app exceeded its API quota.
  quota,

  /// The downloaded snapshot is not a usable SQLite database (truncated
  /// download, wrong file, corrupted upload).
  corruptedSnapshot,

  /// The snapshot was written by a *newer* schema version than this app
  /// supports.
  ///
  /// Never recoverable by retrying: restoring it would hand a database from the
  /// future to a migration path that does not exist. See
  /// `SnapshotValidator.validate`.
  incompatibleSchema,

  /// A local filesystem operation failed (no space left, permission denied,
  /// the database file vanished).
  io,

  /// The requested snapshot no longer exists in `appDataFolder`.
  ///
  /// Expected in normal operation: retention on another device may have
  /// deleted it between listing and restoring.
  snapshotNotFound,

  /// Drive responded, but in a way this app does not understand.
  unexpected,
}
