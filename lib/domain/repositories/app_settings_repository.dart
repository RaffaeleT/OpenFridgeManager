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

  /// Records the active backup destination, or clears it when [destination]
  /// is `null`.
  ///
  /// One setter for every destination column, written in one update (ADR-11,
  /// D1): the app must never back up to one place while showing the user
  /// another, and the columns of the inactive destination are always cleared.
  Future<bool> setBackupDestination(BackupDestination? destination);

  /// Sets how many backup snapshots to keep.
  ///
  /// **`0` means "keep everything", not "keep zero".** Negative values are
  /// rejected with an [ArgumentError].
  Future<bool> setRetainedSnapshots(int count);

  /// Enables or disables automatic backup.
  Future<bool> setAutoBackup({required bool enabled});

  /// Records the timestamp of the last successful backup.
  Future<bool> setLastBackupAt(DateTime timestamp);

  /// Sets whether new products may be contributed to Open Food Facts.
  Future<bool> setContributeToOff({required bool enabled});
}
