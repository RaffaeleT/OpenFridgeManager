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

  /// Records the active backup destination, or clears it when [destination] is
  /// `null`.
  ///
  /// The **only** writer of the five destination columns (ADR-11, D1), and it
  /// always writes all five in a single update. They are parts of one fact
  /// ("this is where backups go"): Settings renders the name or the email while
  /// every backup operation resolves the URI or the folder id, so separate
  /// setters would allow a window — and, with a failure between them, a
  /// permanent state — in which the app writes to one place while telling the
  /// user it is using another, or in which two destinations look active at
  /// once.
  ///
  /// - [AppSettings.destinationSaf] requires [folderUri]; [folderName] is kept.
  ///   The Drive columns are cleared.
  /// - [AppSettings.destinationDrive] requires [driveFolderId];
  ///   [googleAccountEmail] is kept. The SAF columns are cleared.
  /// - `null` clears everything: a label pointing at a destination the app no
  ///   longer uses is worse than no label at all.
  ///
  /// Arguments that do not belong to [destination] are ignored rather than
  /// stored, so the inactive destination can never leave a stale value behind.
  /// Any other [destination] value, or a missing required handle, throws an
  /// [ArgumentError] instead of storing a destination nothing can use.
  Future<bool> setBackupDestination({
    required String? destination,
    String? folderUri,
    String? folderName,
    String? driveFolderId,
    String? googleAccountEmail,
  }) {
    final isSaf = destination == AppSettings.destinationSaf;
    final isDrive = destination == AppSettings.destinationDrive;
    if (destination != null && !isSaf && !isDrive) {
      throw ArgumentError.value(
        destination,
        'destination',
        'must be "${AppSettings.destinationSaf}", '
            '"${AppSettings.destinationDrive}" or null',
      );
    }
    if (isSaf && folderUri == null) {
      throw ArgumentError.notNull('folderUri');
    }
    if (isDrive && driveFolderId == null) {
      throw ArgumentError.notNull('driveFolderId');
    }
    return updateSettings(
      AppSettingsCompanion(
        backupDestination: Value(destination),
        backupFolderUri: Value(isSaf ? folderUri : null),
        backupFolderName: Value(isSaf ? folderName : null),
        driveBackupFolderId: Value(isDrive ? driveFolderId : null),
        googleAccountEmail: Value(isDrive ? googleAccountEmail : null),
      ),
    );
  }

  /// Writes [preserved] back over the settings row, **device id included**.
  ///
  /// Restore-only (ADR-11, D7): a restore brings back the inventory, not this
  /// device's configuration or identity. The controller reads the row before
  /// the database file is swapped and calls this, inside `afterSwap`, on the
  /// reopened database. Everything in `app_settings` is device configuration —
  /// destination, retention, automatic backup, last backup, the OFF opt-in, the
  /// expiring threshold column and the device id — so the whole row is written,
  /// not a chosen subset that a later column could silently miss.
  ///
  /// This is the one sanctioned way to write `device_id` after creation; it
  /// writes back this installation's own id, so the "never changes" contract
  /// on the column holds. An upsert rather than an update, so a restored
  /// database that somehow lacks the row still ends up with this device's.
  ///
  /// Idempotent: `BackupService.restore` also runs `afterSwap` after a
  /// rollback, where it writes the same values onto the original database.
  ///
  /// `toCompanion(false)`: a `null` in [preserved] must be *written* as `NULL`,
  /// not skipped — skipping it would leave the snapshot's value in place (its
  /// SAF folder URI next to this device's Drive destination, for instance).
  Future<void> replaceDeviceSettings(AppSetting preserved) async {
    await into(appSettings).insertOnConflictUpdate(
      preserved.copyWith(id: AppSettings.singletonId).toCompanion(false),
    );
  }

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
