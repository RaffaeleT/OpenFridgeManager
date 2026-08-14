/// The single, application-wide settings row.
///
/// Free of any Drift dependency, like every other domain entity.
class AppSettings {
  /// Creates the settings snapshot.
  const AppSettings({
    required this.expiringThresholdDays,
    required this.autoBackup,
    required this.contributeToOff,
    required this.deviceId,
    required this.retainedSnapshots,
    this.backupFolderUri,
    this.backupFolderName,
    this.lastBackupAt,
  });

  /// Number of days before the expiry date at which an item starts being shown
  /// as "expiring".
  final int expiringThresholdDays;

  /// Persisted Storage Access Framework URI of the user's backup folder, or
  /// `null` when no folder has been granted.
  ///
  /// Non-null is what "backup is configured" means; see the column doc in
  /// `lib/data/db/tables/app_settings.dart`.
  final String? backupFolderUri;

  /// Human-readable name of the backup folder, shown in Settings.
  ///
  /// Always set and cleared together with [backupFolderUri].
  final String? backupFolderName;

  /// How many backup snapshots to keep.
  ///
  /// **`0` means "keep everything", not "keep zero"** — see the column doc in
  /// `lib/data/db/tables/app_settings.dart`.
  final int retainedSnapshots;

  /// Whether automatic backup is enabled.
  final bool autoBackup;

  /// Timestamp of the last successful backup.
  final DateTime? lastBackupAt;

  /// Whether newly added products may be contributed back to Open Food Facts.
  final bool contributeToOff;

  /// Stable identifier of this installation.
  final String deviceId;

  /// Returns a copy of these settings with the given fields replaced.
  AppSettings copyWith({
    int? expiringThresholdDays,
    Object? backupFolderUri = _unset,
    Object? backupFolderName = _unset,
    int? retainedSnapshots,
    bool? autoBackup,
    Object? lastBackupAt = _unset,
    bool? contributeToOff,
    String? deviceId,
  }) {
    return AppSettings(
      expiringThresholdDays:
          expiringThresholdDays ?? this.expiringThresholdDays,
      backupFolderUri: identical(backupFolderUri, _unset)
          ? this.backupFolderUri
          : backupFolderUri as String?,
      backupFolderName: identical(backupFolderName, _unset)
          ? this.backupFolderName
          : backupFolderName as String?,
      retainedSnapshots: retainedSnapshots ?? this.retainedSnapshots,
      autoBackup: autoBackup ?? this.autoBackup,
      lastBackupAt: identical(lastBackupAt, _unset)
          ? this.lastBackupAt
          : lastBackupAt as DateTime?,
      contributeToOff: contributeToOff ?? this.contributeToOff,
      deviceId: deviceId ?? this.deviceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppSettings &&
          other.expiringThresholdDays == expiringThresholdDays &&
          other.backupFolderUri == backupFolderUri &&
          other.backupFolderName == backupFolderName &&
          other.retainedSnapshots == retainedSnapshots &&
          other.autoBackup == autoBackup &&
          other.lastBackupAt == lastBackupAt &&
          other.contributeToOff == contributeToOff &&
          other.deviceId == deviceId);

  @override
  int get hashCode => Object.hash(
    expiringThresholdDays,
    backupFolderUri,
    backupFolderName,
    retainedSnapshots,
    autoBackup,
    lastBackupAt,
    contributeToOff,
    deviceId,
  );

  @override
  String toString() => 'AppSettings(deviceId: $deviceId)';
}

const Object _unset = Object();
