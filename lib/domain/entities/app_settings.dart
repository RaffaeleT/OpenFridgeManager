import 'backup_destination.dart';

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
    this.backupDestination,
    this.lastBackupAt,
  });

  /// Number of days before the expiry date at which an item starts being shown
  /// as "expiring".
  final int expiringThresholdDays;

  /// The active backup destination, or `null` when backup is not configured.
  ///
  /// Non-null is what "backup is configured" means (ADR-11, D1). Built from the
  /// `backup_destination` column and the handle of that kind — the SAF folder
  /// URI or the Drive folder id. A row whose kind names a destination without
  /// its handle, or an unknown kind, maps to `null`: a destination nothing can
  /// reach is not configured, and the setter never writes such a row anyway.
  final BackupDestination? backupDestination;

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
    Object? backupDestination = _unset,
    int? retainedSnapshots,
    bool? autoBackup,
    Object? lastBackupAt = _unset,
    bool? contributeToOff,
    String? deviceId,
  }) {
    return AppSettings(
      expiringThresholdDays:
          expiringThresholdDays ?? this.expiringThresholdDays,
      backupDestination: identical(backupDestination, _unset)
          ? this.backupDestination
          : backupDestination as BackupDestination?,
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
          other.backupDestination == backupDestination &&
          other.retainedSnapshots == retainedSnapshots &&
          other.autoBackup == autoBackup &&
          other.lastBackupAt == lastBackupAt &&
          other.contributeToOff == contributeToOff &&
          other.deviceId == deviceId);

  @override
  int get hashCode => Object.hash(
    expiringThresholdDays,
    backupDestination,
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
