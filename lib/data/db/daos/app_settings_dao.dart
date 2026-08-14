import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../app_database.dart';
import '../tables/app_settings.dart';

part 'app_settings_dao.g.dart';

/// Data access for the single-row application settings.
@DriftAccessor(tables: [AppSettings])
class AppSettingsDao extends DatabaseAccessor<AppDatabase>
    with _$AppSettingsDaoMixin {
  /// Creates the DAO for [db].
  AppSettingsDao(super.db);

  /// Returns the settings row, or `null` if it has not been created yet.
  ///
  /// Nullable on purpose: callers that run before the seed (notably
  /// `beforeOpen`) must be able to observe the absence of the row instead of
  /// triggering its creation as a side effect of reading.
  Future<AppSetting?> findSettings() =>
      (select(appSettings)
            ..where((t) => t.id.equals(AppSettings.singletonId))
            ..limit(1))
          .getSingleOrNull();

  /// Watches the settings row.
  Stream<AppSetting?> watchSettings() =>
      (select(appSettings)
            ..where((t) => t.id.equals(AppSettings.singletonId))
            ..limit(1))
          .watchSingleOrNull();

  /// Returns the settings row, creating it with a fresh [deviceId] if missing.
  ///
  /// The read and the conditional insert run in one transaction, and the insert
  /// uses `insertOrIgnore`, so two concurrent callers cannot end up generating
  /// two different device ids: the loser of the race silently keeps the winner's
  /// row. A device id that changed under concurrency would corrupt the
  /// provenance of every subsequent write.
  Future<AppSetting> ensureSettings({DateTime? now}) {
    return transaction(() async {
      final existing = await findSettings();
      if (existing != null) {
        return existing;
      }

      await into(appSettings).insert(
        AppSettingsCompanion.insert(deviceId: const Uuid().v4()),
        mode: InsertMode.insertOrIgnore,
      );

      final created = await findSettings();
      if (created == null) {
        throw StateError('Failed to create the application settings row.');
      }
      return created;
    });
  }

  /// Returns the stable identifier of this installation, creating the settings
  /// row if necessary.
  Future<String> deviceId() async => (await ensureSettings()).deviceId;

  /// Applies [changes] to the settings row.
  ///
  /// [AppSettingsCompanion.deviceId] and [AppSettingsCompanion.id] are ignored:
  /// the device id is immutable once generated (see `app_settings.dart`) and
  /// the primary key is pinned by a check constraint.
  Future<bool> updateSettings(AppSettingsCompanion changes) async {
    final sanitized = changes.copyWith(
      id: const Value.absent(),
      deviceId: const Value.absent(),
    );
    final affected = await (update(
      appSettings,
    )..where((t) => t.id.equals(AppSettings.singletonId))).write(sanitized);
    return affected > 0;
  }

  /// Sets the number of days before expiry at which an item becomes "expiring".
  Future<bool> setExpiringThresholdDays(int days) =>
      updateSettings(AppSettingsCompanion(expiringThresholdDays: Value(days)));

  /// Records the backup folder the user picked, or clears it when [uri] is
  /// `null`.
  ///
  /// The URI and the display name are written in a **single** update on purpose:
  /// they are two halves of one fact ("this is where backups go"), and Settings
  /// renders the name while every backup operation resolves the URI. Two
  /// separate setters would allow a window — and, with a failure between them, a
  /// permanent state — in which the app writes to one folder while telling the
  /// user it is using another.
  ///
  /// [name] is ignored when [uri] is `null`: clearing the destination clears
  /// both, since a name pointing at a folder the app can no longer reach is
  /// worse than no name at all.
  Future<bool> setBackupFolder({required String? uri, String? name}) =>
      updateSettings(
        AppSettingsCompanion(
          backupFolderUri: Value(uri),
          backupFolderName: Value(uri == null ? null : name),
        ),
      );

  /// Sets how many snapshots to keep.
  ///
  /// `0` means "keep everything" (see the column doc in
  /// `lib/data/db/tables/app_settings.dart`), so it is a valid value; negative
  /// values are not, and are rejected rather than stored as a second, undefined
  /// sentinel that pruning code would have to guess at.
  Future<bool> setRetainedSnapshots(int count) {
    if (count < 0) {
      throw ArgumentError.value(
        count,
        'count',
        'must be >= 0 (0 means "keep every snapshot")',
      );
    }
    return updateSettings(
      AppSettingsCompanion(retainedSnapshots: Value(count)),
    );
  }

  /// Enables or disables automatic backup.
  Future<bool> setAutoBackup({required bool enabled}) =>
      updateSettings(AppSettingsCompanion(autoBackup: Value(enabled)));

  /// Records the timestamp of the last successful backup.
  Future<bool> setLastBackupAt(DateTime timestamp) =>
      updateSettings(AppSettingsCompanion(lastBackupAt: Value(timestamp)));

  /// Sets whether new products may be contributed to Open Food Facts.
  Future<bool> setContributeToOff({required bool enabled}) =>
      updateSettings(AppSettingsCompanion(contributeToOff: Value(enabled)));
}
