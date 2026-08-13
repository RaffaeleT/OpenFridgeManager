import '../entities/entities.dart';

/// Read/write access to the single application settings row.
abstract interface class AppSettingsRepository {
  /// Returns the settings, creating the row if necessary.
  Future<AppSettings> ensureSettings();

  /// Watches the settings row.
  Stream<AppSettings?> watchSettings();

  /// Sets the number of days before expiry at which an item becomes
  /// "expiring".
  Future<bool> setExpiringThresholdDays(int days);

  /// Records the connected Drive account, or clears it when [email] is
  /// `null`.
  Future<bool> setDriveAccount(String? email);

  /// Enables or disables automatic backup.
  Future<bool> setAutoBackup({required bool enabled});

  /// Records the timestamp of the last successful backup.
  Future<bool> setLastBackupAt(DateTime timestamp);

  /// Sets whether new products may be contributed to Open Food Facts.
  Future<bool> setContributeToOff({required bool enabled});
}
