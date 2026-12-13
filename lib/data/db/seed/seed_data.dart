import 'package:drift/drift.dart';

import '../app_database.dart';
import '../sync_write.dart';
import '../tables/sync_state.dart';
import 'builtin_ids.dart';
import 'builtin_taxonomies.dart';

/// Populates the built-in taxonomies and the two singletons (`app_settings`
/// and `sync_state`).
///
/// # Idempotency
///
/// Every insert uses `InsertMode.insertOrIgnore`, so running the seed twice is
/// a no-op. That relies on the built-in rows having deterministic primary keys
/// (see `builtin_ids.dart`): the second run collides on the same ids and the
/// conflict is ignored.
///
/// `insertOrIgnore` is deliberately preferred over `insertOnConflictUpdate`:
/// built-in taxonomy rows are **user-editable**. If the seed overwrote existing
/// rows, a user who renamed "Cellar" to "Garage" or changed the expiring
/// threshold would silently lose that edit on the next app launch (or, worse,
/// on every launch). Upgrading built-in rows, when it becomes necessary, is a
/// job for an explicit migration step that can be reasoned about, not for a
/// blanket overwrite on open.
///
/// # Sync metadata (ADR-11, D5)
///
/// The taxonomy rows get their metadata from `syncInsertable`, the single
/// definition local inserts use, but with the **built-in revision** as
/// `updated_at` ([builtInRevisionTimestamp], i.e. `R` unix seconds) and the
/// [kBuiltInSourceDeviceId] sentinel as `source_device_id` — not the seed's
/// wall clock and device. Two installations seeded months apart therefore hold
/// identical built-in rows, and a rename made on an older installation is not
/// beaten by the untouched "Fridge" of a newer one. Rows seeded before this
/// rule are normalized by the v4→v5 migration.
///
/// [deviceId] is only used to create the settings row when it is missing.
///
/// The whole seed runs inside a single transaction so a crash midway cannot
/// leave a partially seeded database (e.g. locations present but no fallback
/// category, which would make every product insert fail its foreign key).
Future<void> seedBuiltInData(AppDatabase db, {required String deviceId}) async {
  final updatedAt = builtInRevisionTimestamp;

  await db.transaction(() async {
    await db.batch((batch) {
      batch.insertAll(db.locations, [
        for (final location in builtInLocations)
          syncInsertable(
            LocationsCompanion(
              id: Value(location.id),
              name: Value(location.name),
              colorKey: Value(location.colorKey),
              isBuiltIn: const Value(true),
              sortOrder: Value(location.sortOrder),
            ),
            updatedAt: updatedAt,
            deviceId: kBuiltInSourceDeviceId,
          ),
      ], mode: InsertMode.insertOrIgnore);

      batch.insertAll(db.categories, [
        for (final category in builtInCategories)
          syncInsertable(
            CategoriesCompanion(
              id: Value(category.id),
              name: Value(category.name),
              offTag: Value(category.offTag),
              isBuiltIn: const Value(true),
              sortOrder: Value(category.sortOrder),
              defaultLocationId: Value(category.defaultLocationId),
            ),
            updatedAt: updatedAt,
            deviceId: kBuiltInSourceDeviceId,
          ),
      ], mode: InsertMode.insertOrIgnore);

      batch.insertAll(db.statusRules, [
        for (final rule in builtInStatusRules)
          syncInsertable(
            StatusRulesCompanion(
              id: Value(rule.id),
              statusKey: Value(rule.statusKey),
              name: Value(rule.name),
              thresholdDays: Value(rule.thresholdDays),
              isBuiltIn: const Value(true),
              sortOrder: Value(rule.sortOrder),
            ),
            updatedAt: updatedAt,
            deviceId: kBuiltInSourceDeviceId,
          ),
      ], mode: InsertMode.insertOrIgnore);

      batch.insert(
        db.appSettings,
        AppSettingsCompanion.insert(deviceId: deviceId),
        mode: InsertMode.insertOrIgnore,
      );

      batch.insert(
        db.syncState,
        const SyncStateCompanion(id: Value(SyncState.singletonId)),
        mode: InsertMode.insertOrIgnore,
      );
    });
  });
}
