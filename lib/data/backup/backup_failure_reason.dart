/// Why a backup or restore operation failed.
///
/// Carried as [Failure.cause] (see `lib/core/result.dart`) rather than as a
/// `Failure` subclass, because `Failure` is declared `final` and cannot be
/// extended. This mirrors `OffFailureReason` and lets the Settings UI branch on
/// `failure.cause` — the distinction matters here: "no folder chosen" is fixed
/// by picking one, "permission revoked" by re-granting it, and "incompatible
/// schema" by updating the app, and telling the user the wrong one wastes their
/// time on an operation whose failure mode is data loss.
enum BackupFailureReason {
  /// No backup folder has been chosen yet.
  ///
  /// Recoverable by running the folder picker (`ACTION_OPEN_DOCUMENT_TREE`).
  folderNotChosen,

  /// The persisted permission on the chosen folder is no longer valid — the
  /// user revoked it, uninstalled and reinstalled the app, or the document
  /// provider itself withdrew it.
  ///
  /// Distinct from [folderNotChosen] because the remedy is different: the app
  /// still remembers a destination, but must ask the user to re-grant access
  /// to it (or choose a new one), not treat backup as never configured.
  permissionRevoked,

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

  /// The requested snapshot no longer exists in the backup folder.
  ///
  /// Expected in normal operation: retention on another device may have
  /// deleted it between listing and restoring.
  snapshotNotFound,

  /// The Google Drive destination needs the user to authorize the app again:
  /// no access token can be obtained silently, or Drive rejected it.
  ///
  /// Distinct from [permissionRevoked] because the remedy is an interactive
  /// sign-in ("Reconnect Google Drive"), which background code must never
  /// start (ADR-11, D1): an automatic backup that hits this records it and
  /// stops, and Settings invites the user to reconnect.
  authorizationRequired,

  /// The storage backend responded, but in a way this app does not
  /// understand.
  unexpected,
}
