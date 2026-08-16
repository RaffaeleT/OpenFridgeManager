import 'package:drift/drift.dart';

import '../app_database.dart';
import 'builtin_taxonomies.dart';

/// Populates the built-in taxonomies and the settings singleton.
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
/// The whole seed runs inside a single transaction so a crash midway cannot
/// leave a partially seeded database (e.g. locations present but no fallback
/// category, which would make every product insert fail its foreign key).
Future<void> seedBuiltInData(
  AppDatabase db, {
  required String deviceId,
  DateTime? now,
}) async {
  final timestamp = now ?? DateTime.now();

  await db.transaction(() async {
    await db.batch((batch) {
      batch.insertAll(db.locations, [
        for (final location in builtInLocations)
          LocationsCompanion.insert(
            id: location.id,
            name: location.name,
            colorKey: Value(location.colorKey),
            isBuiltIn: const Value(true),
            sortOrder: Value(location.sortOrder),
            updatedAt: timestamp,
            sourceDeviceId: deviceId,
          ),
      ], mode: InsertMode.insertOrIgnore);

      batch.insertAll(db.categories, [
        for (final category in builtInCategories)
          CategoriesCompanion.insert(
            id: category.id,
            name: category.name,
            offTag: Value(category.offTag),
            isBuiltIn: const Value(true),
            sortOrder: Value(category.sortOrder),
            defaultLocationId: Value(category.defaultLocationId),
            updatedAt: timestamp,
            sourceDeviceId: deviceId,
          ),
      ], mode: InsertMode.insertOrIgnore);

      batch.insertAll(db.statusRules, [
        for (final rule in builtInStatusRules)
          StatusRulesCompanion.insert(
            id: rule.id,
            statusKey: rule.statusKey,
            name: rule.name,
            thresholdDays: Value(rule.thresholdDays),
            isBuiltIn: const Value(true),
            sortOrder: Value(rule.sortOrder),
            updatedAt: timestamp,
            sourceDeviceId: deviceId,
          ),
      ], mode: InsertMode.insertOrIgnore);

      batch.insert(
        db.appSettings,
        AppSettingsCompanion.insert(deviceId: deviceId),
        mode: InsertMode.insertOrIgnore,
      );
    });
  });
}
