import 'dart:io';

import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/db/migrations/schema_migrations.dart';
import 'package:open_fridge_manager/data/db/seed/builtin_ids.dart';
import 'package:open_fridge_manager/data/db/seed/builtin_taxonomies.dart';
import 'package:open_fridge_manager/data/db/sync_capture.dart';
import 'package:open_fridge_manager/data/db/tables/sync_state.dart';
import 'package:open_fridge_manager/data/repositories/mappers.dart';
import 'package:open_fridge_manager/domain/entities/entities.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../backup/backup_test_support.dart';

/// The **verbatim** schema drift generates at `kSchemaVersion` 2: after
/// `_v1ToV2` has run, before `default_location_id` existed on `categories`.
///
/// A frozen historical artifact, same rationale as [kV1Schema] (see its doc
/// comment): this is the shape of every device that upgraded to v2 before v3
/// shipped, so it must never be edited to match a later schema. Verified
/// against drift's actual output (not hand-guessed) by diffing
/// `sqlite_master` for a freshly created database against [kV1Schema]: only
/// the `app_settings` line differs from v1 (the v1→v2 change), and it is
/// reproduced here column-for-column in the Dart table's declared order.
const String _kV2Schema = '''
CREATE TABLE "app_settings" ("id" INTEGER NOT NULL DEFAULT 1 CHECK (id = 1), "expiring_threshold_days" INTEGER NOT NULL DEFAULT 3, "backup_folder_uri" TEXT NULL, "backup_folder_name" TEXT NULL, "retained_snapshots" INTEGER NOT NULL DEFAULT 5, "auto_backup" INTEGER NOT NULL DEFAULT 0 CHECK ("auto_backup" IN (0, 1)), "last_backup_at" INTEGER NULL, "contribute_to_off" INTEGER NOT NULL DEFAULT 0 CHECK ("contribute_to_off" IN (0, 1)), "device_id" TEXT NOT NULL, PRIMARY KEY ("id"));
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

/// The **verbatim** schema drift generates at `kSchemaVersion` 3, before the
/// ADR-11 backup destination columns.
///
/// A frozen historical artifact, same rationale as [kV1Schema] and
/// [_kV2Schema]. Captured from `sqlite_master` of a database freshly created by
/// the v3 code (commit a533a41) just before v4 was introduced — not
/// hand-written — so it is what a fresh v3 install really has on disk.
const String _kV3Schema = '''
CREATE TABLE "app_settings" ("id" INTEGER NOT NULL DEFAULT 1 CHECK (id = 1), "expiring_threshold_days" INTEGER NOT NULL DEFAULT 3, "backup_folder_uri" TEXT NULL, "backup_folder_name" TEXT NULL, "retained_snapshots" INTEGER NOT NULL DEFAULT 5, "auto_backup" INTEGER NOT NULL DEFAULT 0 CHECK ("auto_backup" IN (0, 1)), "last_backup_at" INTEGER NULL, "contribute_to_off" INTEGER NOT NULL DEFAULT 0 CHECK ("contribute_to_off" IN (0, 1)), "device_id" TEXT NOT NULL, PRIMARY KEY ("id"));
CREATE TABLE "categories" ("updated_at" INTEGER NOT NULL, "deleted_at" INTEGER NULL, "sync_version" INTEGER NOT NULL DEFAULT 1, "source_device_id" TEXT NOT NULL, "id" TEXT NOT NULL, "name" TEXT NOT NULL, "off_tag" TEXT NULL, "is_built_in" INTEGER NOT NULL DEFAULT 0 CHECK ("is_built_in" IN (0, 1)), "sort_order" INTEGER NOT NULL DEFAULT 0, "default_location_id" TEXT NULL REFERENCES locations (id) ON DELETE SET NULL, PRIMARY KEY ("id"));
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

/// The **verbatim** schema drift generates at `kSchemaVersion` 4: after
/// `_v3ToV4`, before `sync_state` and the capture triggers existed (ADR-11).
///
/// Frozen, like [_kV3Schema]: captured from `sqlite_master` of a database
/// freshly created by the v4 code, not hand-written. Only the `app_settings`
/// line differs from v3 (the three destination columns, appended).
const String _kV4Schema = '''
CREATE TABLE "app_settings" ("id" INTEGER NOT NULL DEFAULT 1 CHECK (id = 1), "expiring_threshold_days" INTEGER NOT NULL DEFAULT 3, "backup_folder_uri" TEXT NULL, "backup_folder_name" TEXT NULL, "retained_snapshots" INTEGER NOT NULL DEFAULT 5, "auto_backup" INTEGER NOT NULL DEFAULT 0 CHECK ("auto_backup" IN (0, 1)), "last_backup_at" INTEGER NULL, "contribute_to_off" INTEGER NOT NULL DEFAULT 0 CHECK ("contribute_to_off" IN (0, 1)), "device_id" TEXT NOT NULL, "backup_destination" TEXT NULL, "drive_backup_folder_id" TEXT NULL, "google_account_email" TEXT NULL, PRIMARY KEY ("id"));
CREATE TABLE "categories" ("updated_at" INTEGER NOT NULL, "deleted_at" INTEGER NULL, "sync_version" INTEGER NOT NULL DEFAULT 1, "source_device_id" TEXT NOT NULL, "id" TEXT NOT NULL, "name" TEXT NOT NULL, "off_tag" TEXT NULL, "is_built_in" INTEGER NOT NULL DEFAULT 0 CHECK ("is_built_in" IN (0, 1)), "sort_order" INTEGER NOT NULL DEFAULT 0, "default_location_id" TEXT NULL REFERENCES locations (id) ON DELETE SET NULL, PRIMARY KEY ("id"));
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

/// Values written into the v1 settings row, so the assertions after the upgrade
/// are about *this* data and not about column defaults that happen to match.
///
/// Every one is deliberately different from the v2 default: `expiring_threshold`
/// is not 3 and `auto_backup`/`contribute_to_off` are not 0, so a rebuild that
/// silently reset a column to its default would fail here instead of passing by
/// coincidence.
const int _v1ThresholdDays = 11;
const int _v1LastBackupAtSeconds = 1754000000;
const String _v1DeviceId = 'device-from-v1';
const String _v1DriveEmail = 'legacy.user@example.com';

void main() {
  late Directory dir;
  late String dbPath;

  setUp(() {
    dir = createTempDir('schema-migration');
    dbPath = p.join(dir.path, 'v1.sqlite');
    // Registered via `addTearDown` inside `setUp`, not as a `tearDown` callback:
    // tear-downs run last-registered-first, so this way the directory is removed
    // *after* the per-test `addTearDown(db.close)` calls below. Windows refuses
    // to delete a file that still has an open handle, so the reverse order would
    // fail the tests on the cleanup rather than on the assertions.
    addTearDown(() => dir.deleteSync(recursive: true));
  });

  /// Creates a populated schema-v1 database file at [dbPath] using raw SQL, and
  /// closes it so the file is complete on disk.
  ///
  /// File-backed, not in-memory: the upgrade runs `alterTable`, which drops and
  /// re-creates a table inside a transaction on a real connection. An in-memory
  /// fixture would not let the database be closed and reopened by
  /// `AppDatabase`, which is precisely what triggers `onUpgrade`.
  void createV1Database() {
    final raw = sqlite3.open(dbPath);
    try {
      raw.execute('PRAGMA user_version = 1;');
      // The frozen v1 schema now lives in `backup_test_support.dart`, shared
      // with the backup suite's "a v1 snapshot is still restorable" test. One
      // copy, so the two cannot disagree about what v1 was.
      raw.execute(kV1Schema);

      // A taxonomy row and a product, so the rebuild can be shown not to
      // disturb tables it does not touch and not to break the foreign keys
      // pointing at them.
      raw.execute(
        'INSERT INTO locations (updated_at, sync_version, source_device_id, '
        "id, name, is_built_in, sort_order) VALUES (1, 1, '$_v1DeviceId', "
        "'loc_fridge', 'Fridge', 1, 0);",
      );
      raw.execute(
        'INSERT INTO categories (updated_at, sync_version, source_device_id, '
        "id, name, is_built_in, sort_order) VALUES (1, 1, '$_v1DeviceId', "
        "'cat_dairy', 'Dairy', 1, 0);",
      );
      raw.execute(
        'INSERT INTO product_items (updated_at, sync_version, '
        'source_device_id, id, name, category_id, location_id, quantity, '
        "unit, added_at) VALUES (1, 1, '$_v1DeviceId', 'p1', 'Yogurt', "
        "'cat_dairy', 'loc_fridge', 2.0, 'pcs', 1);",
      );

      raw.execute(
        'INSERT INTO app_settings (id, expiring_threshold_days, '
        'drive_account_email, auto_backup, last_backup_at, contribute_to_off, '
        'device_id) VALUES (1, $_v1ThresholdDays, ?, 1, '
        "$_v1LastBackupAtSeconds, 1, '$_v1DeviceId');",
        <Object?>[_v1DriveEmail],
      );
    } finally {
      raw.close();
    }
  }

  /// Opens [AppDatabase] over the fixture, which runs `onUpgrade`, and forces
  /// a query so the migration has actually completed before returning.
  Future<AppDatabase> openUpgraded() async {
    final db = openFileDatabase(dbPath);
    await db.appSettingsDao.findSettings();
    return db;
  }

  test('the fixture really is at schema version 1', () {
    createV1Database();

    final raw = sqlite3.open(dbPath);
    addTearDown(raw.close);

    expect(raw.select('PRAGMA user_version').single['user_version'], 1);
    expect(
      raw
          .select(
            "SELECT name FROM pragma_table_info('app_settings') "
            "WHERE name = 'drive_account_email'",
          )
          .length,
      1,
      reason: 'a fixture without the dropped column would not test the drop',
    );
  });

  group('upgrade 1 -> 2', () {
    test('reports the current schema version', () async {
      createV1Database();
      final db = await openUpgraded();
      addTearDown(db.close);

      // Opening a v1 database runs every registered step in one transaction
      // (1→2, then 2→3, ...), landing on `kSchemaVersion` regardless of how
      // many steps exist — not hardcoded to 2, so this keeps passing as
      // later migrations are added.
      final row = await db.customSelect('PRAGMA user_version').getSingle();
      expect(row.read<int>('user_version'), kSchemaVersion);
    });

    test('preserves every retained settings value', () async {
      createV1Database();
      final db = await openUpgraded();
      addTearDown(db.close);

      final settings = await db.appSettingsDao.findSettings();

      expect(settings, isNotNull);
      expect(settings!.id, 1);
      expect(settings.expiringThresholdDays, _v1ThresholdDays);
      expect(settings.autoBackup, isTrue);
      expect(settings.contributeToOff, isTrue);
      expect(
        settings.lastBackupAt,
        DateTime.fromMillisecondsSinceEpoch(_v1LastBackupAtSeconds * 1000),
      );
      expect(
        settings.deviceId,
        _v1DeviceId,
        reason:
            'a regenerated device id would corrupt the provenance of every '
            'row already written by this installation',
      );
    });

    test('leaves the new backup folder columns null', () async {
      createV1Database();
      final db = await openUpgraded();
      addTearDown(db.close);

      final settings = await db.appSettingsDao.findSettings();

      expect(settings!.backupFolderUri, isNull);
      expect(settings.backupFolderName, isNull);
    });

    test('defaults retained_snapshots to 5, not 0', () async {
      createV1Database();
      final db = await openUpgraded();
      addTearDown(db.close);

      final settings = await db.appSettingsDao.findSettings();

      expect(
        settings!.retainedSnapshots,
        5,
        reason:
            '0 is the "keep everything" sentinel, so defaulting to it '
            'would silently disable pruning for every upgrading user',
      );
    });

    test('drops drive_account_email', () async {
      createV1Database();
      final db = await openUpgraded();
      addTearDown(db.close);

      final columns = await db
          .customSelect("SELECT name FROM pragma_table_info('app_settings')")
          .get();
      final names = columns.map((r) => r.read<String>('name')).toSet();

      expect(names, isNot(contains('drive_account_email')));
      expect(
        names,
        containsAll(<String>[
          'id',
          'expiring_threshold_days',
          'backup_folder_uri',
          'backup_folder_name',
          'retained_snapshots',
          'auto_backup',
          'last_backup_at',
          'contribute_to_off',
          'device_id',
        ]),
      );
    });

    test('keeps the single-row check constraint on the rebuilt table', () async {
      createV1Database();
      final db = await openUpgraded();
      addTearDown(db.close);

      // The rebuild re-creates the table from the current drift definition; if
      // the raw `CHECK (id = 1)` constraint were lost, the singleton invariant
      // would silently stop being enforced on upgraded devices only.
      await expectLater(
        db.customStatement(
          "INSERT INTO app_settings (id, device_id) VALUES (2, 'x')",
        ),
        throwsA(isA<SqliteException>()),
      );
    });

    test('leaves the other tables and their rows untouched', () async {
      createV1Database();
      final db = await openUpgraded();
      addTearDown(db.close);

      expect(await productNames(db), <String>['Yogurt']);

      final product = await db.productItemsDao.findById('p1');
      expect(product!.quantity, 2.0);
      expect(product.categoryId, 'cat_dairy');
      expect(product.locationId, 'loc_fridge');
      expect(product.sourceDeviceId, _v1DeviceId);
    });

    test(
      'leaves no foreign key violations and no leftover temp table',
      () async {
        createV1Database();
        final db = await openUpgraded();
        addTearDown(db.close);

        // `onUpgrade` already runs `PRAGMA foreign_key_check` and throws on
        // violations, so reaching this point proves it passed; asserted again
        // here so the guarantee is visible in the test, not only in the code.
        final violations = await db
            .customSelect('PRAGMA foreign_key_check')
            .get();
        expect(violations, isEmpty);

        final leftovers = await db
            .customSelect(
              "SELECT name FROM sqlite_master WHERE name LIKE 'tmp_for_copy_%'",
            )
            .get();
        expect(
          leftovers,
          isEmpty,
          reason:
              'a surviving copy table would be rebuilt again on the next '
              'migration and shadow the real one',
        );
      },
    );

    test('re-enables foreign key enforcement after migrating', () async {
      createV1Database();
      final db = await openUpgraded();
      addTearDown(db.close);

      // `onUpgrade` turns foreign keys off to rebuild the table. If they were
      // left off, every FK constraint in the app would be inert for the rest of
      // the session that performed the upgrade.
      final row = await db.customSelect('PRAGMA foreign_keys').getSingle();
      expect(row.read<int>('foreign_keys'), 1);
    });

    test('the seed still runs on the upgraded database', () async {
      createV1Database();
      final db = await openUpgraded();
      addTearDown(db.close);

      // `beforeOpen` re-seeds after the migration using the *existing* device
      // id. The fixture only has one location and one category, so the seed
      // filling in the rest proves the post-migration database is usable.
      expect((await db.locationsDao.getAll()).length, greaterThan(1));
      expect((await db.statusRulesDao.getAll()), hasLength(3));
      expect(await db.appSettingsDao.deviceId(), _v1DeviceId);
    });

    test('is idempotent across a close and reopen', () async {
      createV1Database();

      final first = await openUpgraded();
      await first.close();

      // Reopening an already-migrated database must not run the step again:
      // a second rebuild that lost the row would be indistinguishable from a
      // successful upgrade until the user noticed their settings had reset.
      final second = await openUpgraded();
      addTearDown(second.close);

      final settings = await second.appSettingsDao.findSettings();
      expect(settings!.expiringThresholdDays, _v1ThresholdDays);
      expect(settings.retainedSnapshots, 5);
      expect(settings.deviceId, _v1DeviceId);
      expect(await productNames(second), <String>['Yogurt']);
    });
  });

  group('upgrade 2 -> 3', () {
    String v2Path() => p.join(dir.path, 'v2.sqlite');

    /// Creates a populated schema-v2 database file using raw SQL against
    /// [_kV2Schema], and closes it so the file is complete on disk.
    ///
    /// Seeds one pre-existing built-in category (`cat_dairy`, matching
    /// [BuiltInCategoryIds.dairy]) and one pre-existing user-created category,
    /// both predating the `default_location_id` column, so the backfill can
    /// be shown to fill in the former and leave the latter alone.
    void createV2Database() {
      final raw = sqlite3.open(v2Path());
      try {
        raw.execute('PRAGMA user_version = 2;');
        raw.execute(_kV2Schema);
        raw.execute(
          'INSERT INTO locations (updated_at, sync_version, '
          'source_device_id, id, name, is_built_in, sort_order) VALUES '
          "(1, 1, '$_v1DeviceId', 'loc_fridge', 'Fridge', 1, 0);",
        );
        raw.execute(
          'INSERT INTO categories (updated_at, sync_version, '
          'source_device_id, id, name, is_built_in, sort_order) VALUES '
          "(1, 1, '$_v1DeviceId', '${BuiltInCategoryIds.dairy}', 'Dairy', "
          '1, 0);',
        );
        raw.execute(
          'INSERT INTO categories (updated_at, sync_version, '
          'source_device_id, id, name, is_built_in, sort_order) VALUES '
          "(1, 1, '$_v1DeviceId', 'cat_custom', 'My custom category', 0, "
          '50);',
        );
        raw.execute(
          'INSERT INTO app_settings (id, expiring_threshold_days, '
          'backup_folder_uri, backup_folder_name, retained_snapshots, '
          'auto_backup, last_backup_at, contribute_to_off, device_id) '
          "VALUES (1, 3, NULL, NULL, 5, 0, NULL, 0, '$_v1DeviceId');",
        );
      } finally {
        raw.close();
      }
    }

    Future<AppDatabase> openUpgradedV2() async {
      final db = openFileDatabase(v2Path());
      await db.appSettingsDao.findSettings();
      return db;
    }

    test('the fixture really is at schema version 2', () {
      createV2Database();

      final raw = sqlite3.open(v2Path());
      addTearDown(raw.close);

      expect(raw.select('PRAGMA user_version').single['user_version'], 2);
      expect(
        raw
            .select(
              "SELECT name FROM pragma_table_info('categories') "
              "WHERE name = 'default_location_id'",
            )
            .length,
        0,
        reason: 'a fixture with the column already would not test the add',
      );
    });

    test('adds default_location_id to categories', () async {
      createV2Database();
      final db = await openUpgradedV2();
      addTearDown(db.close);

      final columns = await db
          .customSelect("SELECT name FROM pragma_table_info('categories')")
          .get();
      expect(
        columns.map((r) => r.read<String>('name')),
        contains('default_location_id'),
      );
    });

    test(
      'backfills the default location of a pre-existing built-in category',
      () async {
        createV2Database();
        final db = await openUpgradedV2();
        addTearDown(db.close);

        final dairy = await db.categoriesDao.findById(BuiltInCategoryIds.dairy);
        expect(dairy!.defaultLocationId, BuiltInLocationIds.fridge);
      },
    );

    test('leaves a user-created category without a default location', () async {
      createV2Database();
      final db = await openUpgradedV2();
      addTearDown(db.close);

      final custom = await db.categoriesDao.findById('cat_custom');
      expect(custom!.defaultLocationId, isNull);
    });

    test('reports the current schema version', () async {
      createV2Database();
      final db = await openUpgradedV2();
      addTearDown(db.close);

      final row = await db.customSelect('PRAGMA user_version').getSingle();
      expect(row.read<int>('user_version'), kSchemaVersion);
    });

    test('leaves no foreign key violations', () async {
      createV2Database();
      final db = await openUpgradedV2();
      addTearDown(db.close);

      final violations = await db
          .customSelect('PRAGMA foreign_key_check')
          .get();
      expect(violations, isEmpty);
    });

    test('is idempotent across a close and reopen', () async {
      createV2Database();

      final first = await openUpgradedV2();
      await first.close();

      final second = await openUpgradedV2();
      addTearDown(second.close);

      final dairy = await second.categoriesDao.findById(
        BuiltInCategoryIds.dairy,
      );
      expect(dairy!.defaultLocationId, BuiltInLocationIds.fridge);
    });
  });

  group('upgrade 3 -> 4', () {
    String v3Path() => p.join(dir.path, 'v3.sqlite');

    const v3FolderUri = 'content://tree/primary%3ABackups';
    const v3FolderName = 'Backups';
    const v3DeviceId = 'device-from-v3';

    /// Creates a populated schema-v3 database file using raw SQL against
    /// [_kV3Schema], and closes it so the file is complete on disk.
    ///
    /// The settings row has a SAF folder when [withFolder] is true, and every
    /// other value differs from its default, so the assertions below are
    /// about this data and not about defaults that happen to match.
    void createV3Database({required bool withFolder}) {
      final raw = sqlite3.open(v3Path());
      try {
        raw.execute('PRAGMA user_version = 3;');
        raw.execute(_kV3Schema);
        raw.execute(
          'INSERT INTO locations (updated_at, sync_version, '
          'source_device_id, id, name, is_built_in, sort_order) VALUES '
          "(1, 1, '$v3DeviceId', 'loc_fridge', 'Fridge', 1, 0);",
        );
        raw.execute(
          'INSERT INTO categories (updated_at, sync_version, '
          'source_device_id, id, name, is_built_in, sort_order, '
          'default_location_id) VALUES '
          "(1, 1, '$v3DeviceId', 'cat_dairy', 'Dairy', 1, 0, 'loc_fridge');",
        );
        raw.execute(
          'INSERT INTO product_items (updated_at, sync_version, '
          'source_device_id, id, name, category_id, location_id, quantity, '
          "unit, added_at) VALUES (1, 1, '$v3DeviceId', 'p1', 'Yogurt', "
          "'cat_dairy', 'loc_fridge', 2.0, 'pcs', 1);",
        );
        raw.execute(
          'INSERT INTO app_settings (id, expiring_threshold_days, '
          'backup_folder_uri, backup_folder_name, retained_snapshots, '
          'auto_backup, last_backup_at, contribute_to_off, device_id) '
          'VALUES (1, 11, ?, ?, 0, 1, $_v1LastBackupAtSeconds, 1, '
          "'$v3DeviceId');",
          <Object?>[
            if (withFolder) v3FolderUri else null,
            if (withFolder) v3FolderName else null,
          ],
        );
      } finally {
        raw.close();
      }
    }

    Future<AppDatabase> openUpgradedV3() async {
      final db = openFileDatabase(v3Path());
      await db.appSettingsDao.findSettings();
      return db;
    }

    Future<List<String>> settingsColumns(AppDatabase db) async {
      final rows = await db
          .customSelect("SELECT name FROM pragma_table_info('app_settings')")
          .get();
      return rows.map((r) => r.read<String>('name')).toList();
    }

    test('the fixture really is at schema version 3', () {
      createV3Database(withFolder: true);

      final raw = sqlite3.open(v3Path());
      addTearDown(raw.close);

      expect(raw.select('PRAGMA user_version').single['user_version'], 3);
      expect(
        raw
            .select(
              "SELECT name FROM pragma_table_info('app_settings') "
              "WHERE name = 'backup_destination'",
            )
            .length,
        0,
        reason: 'a fixture with the column already would not test the add',
      );
    });

    test('adds the three destination columns', () async {
      createV3Database(withFolder: true);
      final db = await openUpgradedV3();
      addTearDown(db.close);

      expect(
        await settingsColumns(db),
        containsAll(<String>[
          'backup_destination',
          'drive_backup_folder_id',
          'google_account_email',
        ]),
      );
    });

    test(
      'gives the upgraded table the column order of a fresh install',
      () async {
        createV3Database(withFolder: false);
        final upgraded = await openUpgradedV3();
        addTearDown(upgraded.close);
        final fresh = openFileDatabase(p.join(dir.path, 'fresh.sqlite'));
        addTearDown(fresh.close);
        await fresh.appSettingsDao.ensureSettings();

        // `ADD COLUMN` appends; the table declares the v4 columns last for
        // exactly this reason. Diverging orders would be harmless today, but
        // invisible until something relied on column positions.
        expect(await settingsColumns(upgraded), await settingsColumns(fresh));
      },
    );

    test('backfills "saf" where a backup folder was configured', () async {
      createV3Database(withFolder: true);
      final db = await openUpgradedV3();
      addTearDown(db.close);

      final settings = await db.appSettingsDao.findSettings();
      expect(settings!.backupDestination, 'saf');
      expect(settings.backupFolderUri, v3FolderUri);
      expect(settings.backupFolderName, v3FolderName);
      expect(settings.driveBackupFolderId, isNull);
      expect(settings.googleAccountEmail, isNull);

      // And the domain view agrees: the destination is configured.
      final mapped = backupDestinationFromRow(settings);
      expect(mapped, isA<SafBackupDestination>());
      expect((mapped! as SafBackupDestination).folderUri, v3FolderUri);
    });

    test('leaves the destination null where no folder was chosen', () async {
      createV3Database(withFolder: false);
      final db = await openUpgradedV3();
      addTearDown(db.close);

      final settings = await db.appSettingsDao.findSettings();
      expect(settings!.backupDestination, isNull);
      expect(backupDestinationFromRow(settings), isNull);
    });

    test('preserves every other settings value and the data rows', () async {
      createV3Database(withFolder: true);
      final db = await openUpgradedV3();
      addTearDown(db.close);

      final settings = await db.appSettingsDao.findSettings();
      expect(settings!.expiringThresholdDays, 11);
      expect(
        settings.retainedSnapshots,
        0,
        reason: 'the "keep everything" sentinel must survive the upgrade',
      );
      expect(settings.autoBackup, isTrue);
      expect(settings.contributeToOff, isTrue);
      expect(
        settings.lastBackupAt,
        DateTime.fromMillisecondsSinceEpoch(_v1LastBackupAtSeconds * 1000),
      );
      expect(settings.deviceId, v3DeviceId);

      expect(await productNames(db), <String>['Yogurt']);
      final dairy = await db.categoriesDao.findById('cat_dairy');
      expect(dairy!.defaultLocationId, 'loc_fridge');
    });

    test('reports the current schema version and no FK violation', () async {
      createV3Database(withFolder: true);
      final db = await openUpgradedV3();
      addTearDown(db.close);

      final row = await db.customSelect('PRAGMA user_version').getSingle();
      expect(row.read<int>('user_version'), kSchemaVersion);
      expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    });

    test('is idempotent across a close and reopen', () async {
      createV3Database(withFolder: true);

      final first = await openUpgradedV3();
      await first.close();

      final second = await openUpgradedV3();
      addTearDown(second.close);

      final settings = await second.appSettingsDao.findSettings();
      expect(settings!.backupDestination, 'saf');
      expect(settings.backupFolderUri, v3FolderUri);
    });

    test('a v1 database reaches v4 with no destination', () async {
      createV1Database();
      final db = await openUpgraded();
      addTearDown(db.close);

      final settings = await db.appSettingsDao.findSettings();
      expect(settings!.backupDestination, isNull);
      expect(settings.driveBackupFolderId, isNull);
    });
  });

  group('upgrade 4 -> 5', () {
    String v4Path() => p.join(dir.path, 'v4.sqlite');

    const v4DeviceId = 'device-from-v4';
    // A real wall clock of the v4 seed: what normalization must replace.
    const seededAt = 1754000000;

    /// Creates a schema-v4 database seeded the way v4 did it (wall clock and
    /// device id on the built-ins), with some built-ins modified by the user
    /// and some user rows, and closes it.
    void createV4Database() {
      final raw = sqlite3.open(v4Path());
      try {
        raw.execute('PRAGMA user_version = 4;');
        raw.execute(_kV4Schema);
        void insert(String table, Map<String, Object?> row) {
          final columns = row.keys.join(', ');
          final marks = List.filled(row.length, '?').join(', ');
          raw.execute(
            'INSERT INTO $table ($columns) VALUES ($marks)',
            row.values.toList(),
          );
        }

        Map<String, Object?> meta(int updatedAt, int version, [String? by]) => {
          'updated_at': updatedAt,
          'sync_version': version,
          'source_device_id': by ?? v4DeviceId,
        };

        // Untouched built-in location and category.
        insert('locations', {
          'id': 'loc_fridge',
          'name': 'Fridge',
          'is_built_in': 1,
          'sort_order': 0,
          ...meta(seededAt, 1),
        });
        insert('categories', {
          'id': 'cat_dairy',
          'name': 'Dairy',
          'is_built_in': 1,
          'sort_order': 0,
          'default_location_id': 'loc_fridge',
          ...meta(seededAt, 1),
        });
        // A built-in renamed by the user: a real revision, kept.
        insert('locations', {
          'id': 'loc_cellar',
          'name': 'Garage',
          'is_built_in': 1,
          'sort_order': 3,
          ...meta(seededAt + 100, 2),
        });
        // A user location with sync_version 1: not a built-in, untouched.
        insert('locations', {
          'id': 'loc_user',
          'name': 'Shelf',
          'is_built_in': 0,
          'sort_order': 9,
          ...meta(seededAt + 5, 1),
        });
        // Status rules: one untouched, one whose threshold only was changed
        // (stamped by v4), one renamed.
        insert('status_rules', {
          'id': BuiltInStatusRuleIds.fresh,
          'status_key': 'fresh',
          'name': 'Fresh',
          'threshold_days': 0,
          'is_built_in': 1,
          'sort_order': 0,
          ...meta(seededAt, 1),
        });
        insert('status_rules', {
          'id': BuiltInStatusRuleIds.expiring,
          'status_key': 'expiring',
          'name': 'Expiring',
          'threshold_days': 7,
          'is_built_in': 1,
          'sort_order': 1,
          ...meta(seededAt + 200, 3),
        });
        insert('status_rules', {
          'id': BuiltInStatusRuleIds.expired,
          'status_key': 'expired',
          'name': 'Scaduto',
          'threshold_days': 0,
          'is_built_in': 1,
          'sort_order': 2,
          ...meta(seededAt + 300, 2),
        });
        insert('product_items', {
          'id': 'p1',
          'name': 'Yogurt',
          'category_id': 'cat_dairy',
          'location_id': 'loc_fridge',
          'quantity': 2.0,
          'unit': 'pcs',
          'added_at': seededAt,
          ...meta(seededAt + 10, 1),
        });
        insert('app_settings', {
          'id': 1,
          'expiring_threshold_days': 11,
          'device_id': v4DeviceId,
          'backup_destination': 'drive',
          'drive_backup_folder_id': 'folder-1',
          'google_account_email': 'me@example.com',
        });
      } finally {
        raw.close();
      }
    }

    Future<AppDatabase> openUpgradedV4() async {
      final db = openFileDatabase(v4Path());
      await db.appSettingsDao.findSettings();
      return db;
    }

    Future<Map<String, Object?>> metaOf(
      AppDatabase db,
      String table,
      String id,
    ) async {
      final row = await db
          .customSelect(
            'SELECT updated_at, sync_version, source_device_id '
            'FROM $table WHERE id = ?',
            variables: [Variable<String>(id)],
          )
          .getSingle();
      return row.data;
    }

    Map<String, Object?> builtInMeta() => {
      'updated_at': kBuiltInRevision,
      'sync_version': 1,
      'source_device_id': kBuiltInSourceDeviceId,
    };

    Future<List<Map<String, Object?>>> schemaOf(AppDatabase db) async {
      final rows = await db
          .customSelect(
            'SELECT type, name, tbl_name, sql FROM sqlite_master '
            "WHERE name NOT LIKE 'sqlite_%' ORDER BY type, name",
          )
          .get();
      return [for (final row in rows) row.data];
    }

    test('the fixture really is at schema version 4', () {
      createV4Database();

      final raw = sqlite3.open(v4Path());
      addTearDown(raw.close);

      expect(raw.select('PRAGMA user_version').single['user_version'], 4);
      expect(
        raw
            .select(
              "SELECT name FROM sqlite_master WHERE name = 'sync_state' "
              "OR type = 'trigger'",
            )
            .length,
        0,
      );
    });

    test('creates sync_state as never synced and not a member', () async {
      createV4Database();
      final db = await openUpgradedV4();
      addTearDown(db.close);

      final state = await db.syncStateDao.read();
      expect(state.localChangeSeq, 0);
      expect(state.lastSyncedSeq, SyncState.neverSynced);
      expect(state.lastSeenVersion, isNull);
      expect(state.pantryFileId, isNull);
      expect(state.pantryId, isNull);
      expect(state.lastSyncAt, isNull);
      expect(state.lastFullSyncAt, isNull);
    });

    test(
      'normalizes the untouched built-ins and keeps modified ones',
      () async {
        createV4Database();
        final db = await openUpgradedV4();
        addTearDown(db.close);

        expect(await metaOf(db, 'locations', 'loc_fridge'), builtInMeta());
        expect(await metaOf(db, 'categories', 'cat_dairy'), builtInMeta());
        expect(await metaOf(db, 'locations', 'loc_cellar'), {
          'updated_at': seededAt + 100,
          'sync_version': 2,
          'source_device_id': v4DeviceId,
        });
        expect((await db.locationsDao.findById('loc_cellar'))!.name, 'Garage');
        expect(
          (await db.categoriesDao.findById('cat_dairy'))!.defaultLocationId,
          'loc_fridge',
        );
        // User rows are never normalized, whatever their sync_version.
        expect(await metaOf(db, 'locations', 'loc_user'), {
          'updated_at': seededAt + 5,
          'sync_version': 1,
          'source_device_id': v4DeviceId,
        });
        expect(await metaOf(db, 'product_items', 'p1'), {
          'updated_at': seededAt + 10,
          'sync_version': 1,
          'source_device_id': v4DeviceId,
        });
        // Built-ins v4 never had are seeded on open, already normalized.
        expect(await metaOf(db, 'locations', 'loc_freezer'), builtInMeta());
      },
    );

    test('normalizes status rules by content, keeping the threshold', () async {
      createV4Database();
      final db = await openUpgradedV4();
      addTearDown(db.close);

      expect(
        await metaOf(db, 'status_rules', BuiltInStatusRuleIds.fresh),
        builtInMeta(),
      );
      expect(
        await metaOf(db, 'status_rules', BuiltInStatusRuleIds.expiring),
        builtInMeta(),
        reason: 'only the per-device threshold had changed',
      );
      expect(
        (await db.statusRulesDao.findByStatusKey('expiring'))!.thresholdDays,
        7,
      );
      expect(await metaOf(db, 'status_rules', BuiltInStatusRuleIds.expired), {
        'updated_at': seededAt + 300,
        'sync_version': 2,
        'source_device_id': v4DeviceId,
      }, reason: 'a renamed rule is a real revision');
    });

    test(
      'creates the capture triggers, and the upgrade counts nothing',
      () async {
        createV4Database();
        final db = await openUpgradedV4();
        addTearDown(db.close);

        expect((await db.syncStateDao.read()).localChangeSeq, 0);
        await db.productItemsDao.insertItem(
          ProductItemsCompanion.insert(
            id: 'p2',
            name: 'Milk',
            categoryId: 'cat_dairy',
            locationId: 'loc_fridge',
            addedAt: DateTime(2026, 12, 13),
            updatedAt: DateTime(2026, 12, 13),
            sourceDeviceId: 'ignored',
          ),
          deviceId: v4DeviceId,
        );
        expect((await db.syncStateDao.read()).localChangeSeq, 1);
      },
    );

    test('leaves the schema identical to a fresh install', () async {
      createV4Database();
      final upgraded = await openUpgradedV4();
      addTearDown(upgraded.close);
      final fresh = openFileDatabase(p.join(dir.path, 'fresh.sqlite'));
      addTearDown(fresh.close);
      await fresh.appSettingsDao.ensureSettings();

      expect(await schemaOf(upgraded), await schemaOf(fresh));
    });

    test('keeps the settings and reports no FK violation', () async {
      createV4Database();
      final db = await openUpgradedV4();
      addTearDown(db.close);

      final settings = await db.appSettingsDao.findSettings();
      expect(settings!.deviceId, v4DeviceId);
      expect(settings.backupDestination, 'drive');
      expect(settings.driveBackupFolderId, 'folder-1');
      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.read<int>('user_version'), kSchemaVersion);
      expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    });

    test('is idempotent across a close and reopen', () async {
      createV4Database();
      final first = await openUpgradedV4();
      final schema = await schemaOf(first);
      await first.close();

      final second = await openUpgradedV4();
      addTearDown(second.close);

      expect(await schemaOf(second), schema);
      expect((await second.syncStateDao.read()).localChangeSeq, 0);
      expect(await metaOf(second, 'locations', 'loc_fridge'), builtInMeta());
    });

    test(
      'a v1 database reaches v5 with triggers and normalized built-ins',
      () async {
        createV1Database();
        final db = await openUpgraded();
        addTearDown(db.close);

        final triggers = await db
            .customSelect(
              "SELECT name FROM sqlite_master WHERE type = 'trigger'",
            )
            .get();
        expect(triggers, hasLength(syncCapturedTables.length * 2));
        expect(await metaOf(db, 'locations', 'loc_fridge'), builtInMeta());
        expect(
          (await db.syncStateDao.read()).lastSyncedSeq,
          SyncState.neverSynced,
        );
      },
    );
  });
}
