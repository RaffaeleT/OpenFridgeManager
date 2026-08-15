import 'dart:io';

import 'package:drift/native.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

/// Creates a unique temporary directory for a test, and removes it afterwards.
///
/// Every backup test that touches the filesystem works inside one of these:
/// the restore code moves and deletes database files, so a test that used a
/// shared path could destroy another test's fixture — or, worse, a real file.
Directory createTempDir(String prefix) =>
    Directory.systemTemp.createTempSync('ofm-$prefix-');

/// Opens a real, file-backed [AppDatabase] at [path].
///
/// File-backed rather than in-memory on purpose: `VACUUM INTO`, the file swap
/// and the WAL/journal handling are all properties of a database *on disk*,
/// and an in-memory database would make the tests pass without exercising any
/// of it.
AppDatabase openFileDatabase(String path) =>
    AppDatabase.forTesting(NativeDatabase(File(path)));

/// Inserts a product so a database has recognizable content to assert on
/// after a restore.
Future<void> insertMarkerProduct(AppDatabase db, String name) async {
  await db
      .into(db.productItems)
      .insert(
        ProductItemsCompanion.insert(
          id: 'marker-$name',
          name: name,
          categoryId: 'cat_dairy',
          locationId: 'loc_fridge',
          addedAt: DateTime(2026, 8, 13, 12),
          updatedAt: DateTime(2026, 8, 13, 12),
          sourceDeviceId: 'test-device',
        ),
      );
}

/// Returns the names of all products in [db].
Future<List<String>> productNames(AppDatabase db) async {
  final rows = await db.select(db.productItems).get();
  return rows.map((r) => r.name).toList()..sort();
}

/// Builds a valid, fully seeded database file at [path] containing a product
/// named [markerName], and closes it so the file is complete on disk.
Future<void> buildDatabaseFile(String path, String markerName) async {
  final db = openFileDatabase(path);
  // Any query forces `onCreate` (schema + seed) to run.
  await db.appSettingsDao.ensureSettings();
  await insertMarkerProduct(db, markerName);
  await db.close();
}

/// Path of the live database inside [dir], matching what the app uses.
String databasePathIn(Directory dir) =>
    p.join(dir.path, '${AppDatabase.databaseName}.sqlite');

/// The **verbatim** schema drift generated at `kSchemaVersion` 1.
///
/// A frozen historical artifact: this is the schema installed on the devices of
/// everyone who used the previous build, so it must never be edited to match a
/// later schema. Doing that would turn every test built on it into a tautology
/// that passes while the real upgrade — and the real restore of an old
/// snapshot — is broken.
///
/// Lives here rather than in `test/db/schema_migration_test.dart` because two
/// unrelated tests now need it: that one checks the migration, and the backup
/// suite checks that a **v1 snapshot is still restorable on a v2 app**. A second
/// copy would be free to drift out of sync with the first, which is precisely
/// the failure this constant exists to catch.
const String kV1Schema = '''
CREATE TABLE "app_settings" ("id" INTEGER NOT NULL DEFAULT 1 CHECK (id = 1), "expiring_threshold_days" INTEGER NOT NULL DEFAULT 3, "drive_account_email" TEXT NULL, "auto_backup" INTEGER NOT NULL DEFAULT 0 CHECK ("auto_backup" IN (0, 1)), "last_backup_at" INTEGER NULL, "contribute_to_off" INTEGER NOT NULL DEFAULT 0 CHECK ("contribute_to_off" IN (0, 1)), "device_id" TEXT NOT NULL, PRIMARY KEY ("id"));
CREATE TABLE "categories" ("updated_at" INTEGER NOT NULL, "deleted_at" INTEGER NULL, "sync_version" INTEGER NOT NULL DEFAULT 1, "source_device_id" TEXT NOT NULL, "id" TEXT NOT NULL, "name" TEXT NOT NULL, "off_tag" TEXT NULL, "is_built_in" INTEGER NOT NULL DEFAULT 0 CHECK ("is_built_in" IN (0, 1)), "sort_order" INTEGER NOT NULL DEFAULT 0, PRIMARY KEY ("id"));
CREATE TABLE "locations" ("updated_at" INTEGER NOT NULL, "deleted_at" INTEGER NULL, "sync_version" INTEGER NOT NULL DEFAULT 1, "source_device_id" TEXT NOT NULL, "id" TEXT NOT NULL, "name" TEXT NOT NULL, "color_key" TEXT NULL, "is_built_in" INTEGER NOT NULL DEFAULT 0 CHECK ("is_built_in" IN (0, 1)), "sort_order" INTEGER NOT NULL DEFAULT 0, PRIMARY KEY ("id"));
CREATE TABLE "off_product_cache" ("barcode" TEXT NOT NULL, "name" TEXT NOT NULL, "brand" TEXT NULL, "off_category_tag" TEXT NULL, "quantity" TEXT NULL, "image_url" TEXT NULL, "raw_json" TEXT NULL, "fetched_at" INTEGER NOT NULL, PRIMARY KEY ("barcode"));
CREATE TABLE "product_items" ("updated_at" INTEGER NOT NULL, "deleted_at" INTEGER NULL, "sync_version" INTEGER NOT NULL DEFAULT 1, "source_device_id" TEXT NOT NULL, "id" TEXT NOT NULL, "name" TEXT NOT NULL, "brand" TEXT NULL, "barcode" TEXT NULL, "category_id" TEXT NOT NULL REFERENCES categories (id) ON DELETE RESTRICT, "location_id" TEXT NOT NULL REFERENCES locations (id) ON DELETE RESTRICT, "quantity" REAL NOT NULL DEFAULT 1.0, "unit" TEXT NOT NULL DEFAULT 'pcs', "expiry_date" INTEGER NULL, "added_at" INTEGER NOT NULL, "image_path" TEXT NULL, "notes" TEXT NULL, PRIMARY KEY ("id"));
CREATE TABLE "status_rules" ("updated_at" INTEGER NOT NULL, "deleted_at" INTEGER NULL, "sync_version" INTEGER NOT NULL DEFAULT 1, "source_device_id" TEXT NOT NULL, "id" TEXT NOT NULL, "status_key" TEXT NOT NULL, "name" TEXT NOT NULL, "threshold_days" INTEGER NOT NULL DEFAULT 0, "is_built_in" INTEGER NOT NULL DEFAULT 0 CHECK ("is_built_in" IN (0, 1)), "sort_order" INTEGER NOT NULL DEFAULT 0, PRIMARY KEY ("id"), UNIQUE ("status_key"));
CREATE INDEX idx_categories_deleted_at ON categories (deleted_at);
CREATE INDEX idx_categories_off_tag ON categories (off_tag);
CREATE INDEX idx_locations_deleted_at ON locations (deleted_at);
CREATE INDEX idx_off_cache_fetched_at ON off_product_cache (fetched_at);
CREATE INDEX idx_product_items_barcode ON product_items (barcode);
CREATE INDEX idx_product_items_category ON product_items (category_id) WHERE deleted_at IS NULL;
CREATE INDEX idx_product_items_deleted_at ON product_items (deleted_at);
CREATE INDEX idx_product_items_expiry ON product_items (expiry_date) WHERE deleted_at IS NULL;
CREATE INDEX idx_product_items_location ON product_items (location_id) WHERE deleted_at IS NULL;
CREATE INDEX idx_status_rules_deleted_at ON status_rules (deleted_at);
''';

/// Builds a complete, closed **schema-v1** database file at [path] containing a
/// product named [markerName], using raw SQL against [kV1Schema].
///
/// Raw SQL rather than `AppDatabase`: opening the app's database class would
/// stamp the file at the *current* `kSchemaVersion` and run the v2 `onCreate`,
/// producing exactly the file this helper exists to avoid. `user_version` is set
/// to 1 explicitly, because that stamp is what `SnapshotValidator` reads and
/// what `drift` uses to decide whether to migrate.
void buildV1DatabaseFile(String path, String markerName) {
  const deviceId = 'v1-device';
  final raw = sqlite3.open(path);
  try {
    raw.execute('PRAGMA user_version = 1;');
    raw.execute(kV1Schema);
    raw.execute(
      'INSERT INTO locations (updated_at, sync_version, source_device_id, '
      "id, name, is_built_in, sort_order) VALUES (1, 1, '$deviceId', "
      "'loc_fridge', 'Fridge', 1, 0);",
    );
    raw.execute(
      'INSERT INTO categories (updated_at, sync_version, source_device_id, '
      "id, name, is_built_in, sort_order) VALUES (1, 1, '$deviceId', "
      "'cat_dairy', 'Dairy', 1, 0);",
    );
    raw.execute(
      'INSERT INTO status_rules (updated_at, sync_version, source_device_id, '
      'id, status_key, name, threshold_days, is_built_in, sort_order) '
      "VALUES (1, 1, '$deviceId', 'sr_fresh', 'fresh', 'Fresh', 0, 1, 0);",
    );
    raw.execute(
      'INSERT INTO product_items (updated_at, sync_version, '
      'source_device_id, id, name, category_id, location_id, quantity, '
      "unit, added_at) VALUES (1, 1, '$deviceId', 'marker-$markerName', ?, "
      "'cat_dairy', 'loc_fridge', 1.0, 'pcs', 1);",
      <Object?>[markerName],
    );
    raw.execute(
      'INSERT INTO app_settings (id, expiring_threshold_days, '
      'drive_account_email, auto_backup, last_backup_at, contribute_to_off, '
      "device_id) VALUES (1, 3, NULL, 0, NULL, 0, '$deviceId');",
    );
  } finally {
    raw.close();
  }
}
