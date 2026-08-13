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
    this.driveAccountEmail,
    this.lastBackupAt,
  });

  /// Number of days before the expiry date at which an item starts being shown
  /// as "expiring".
  final int expiringThresholdDays;

  /// Email of the connected Google Drive account, when signed in.
  final String? driveAccountEmail;

  /// Whether automatic backup to Drive is enabled.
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
    Object? driveAccountEmail = _unset,
    bool? autoBackup,
    Object? lastBackupAt = _unset,
    bool? contributeToOff,
    String? deviceId,
  }) {
    return AppSettings(
      expiringThresholdDays:
          expiringThresholdDays ?? this.expiringThresholdDays,
      driveAccountEmail: identical(driveAccountEmail, _unset)
          ? this.driveAccountEmail
          : driveAccountEmail as String?,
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
          other.driveAccountEmail == driveAccountEmail &&
          other.autoBackup == autoBackup &&
          other.lastBackupAt == lastBackupAt &&
          other.contributeToOff == contributeToOff &&
          other.deviceId == deviceId);

  @override
  int get hashCode => Object.hash(
    expiringThresholdDays,
    driveAccountEmail,
    autoBackup,
    lastBackupAt,
    contributeToOff,
    deviceId,
  );

  @override
  String toString() => 'AppSettings(deviceId: $deviceId)';
}

const Object _unset = Object();
