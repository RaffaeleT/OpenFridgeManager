/// Where backups go: one destination at a time (ADR-11, D1).
///
/// Sealed so that every consumer (the storage client selection, the auto-backup
/// gate, Settings) has to handle both kinds explicitly, and a third kind added
/// later is a compile error everywhere it matters instead of a silent fallback.
sealed class BackupDestination {
  const BackupDestination();
}

/// A folder chosen through the Storage Access Framework (ADR-05).
final class SafBackupDestination extends BackupDestination {
  /// Creates a SAF destination.
  const SafBackupDestination({required this.folderUri, this.folderName});

  /// Persisted SAF tree URI of the folder.
  final String folderUri;

  /// Human-readable folder name, for display.
  final String? folderName;

  @override
  bool operator ==(Object other) =>
      other is SafBackupDestination &&
      other.folderUri == folderUri &&
      other.folderName == folderName;

  @override
  int get hashCode => Object.hash(folderUri, folderName);
}

/// The app's `Open Fridge Manager/Backup` folder in the user's Google Drive.
final class DriveBackupDestination extends BackupDestination {
  /// Creates a Drive destination.
  const DriveBackupDestination({required this.folderId, this.accountEmail});

  /// Drive file id of the backup folder.
  final String folderId;

  /// Email of the Google account, for display.
  final String? accountEmail;

  @override
  bool operator ==(Object other) =>
      other is DriveBackupDestination &&
      other.folderId == folderId &&
      other.accountEmail == accountEmail;

  @override
  int get hashCode => Object.hash(folderId, accountEmail);
}
