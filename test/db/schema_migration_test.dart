import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/db/migrations/schema_migrations.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../backup/backup_test_support.dart';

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
    test('reports the new schema version', () async {
      createV1Database();
      final db = await openUpgraded();
      addTearDown(db.close);

      final row = await db.customSelect('PRAGMA user_version').getSingle();
      expect(row.read<int>('user_version'), 2);
      expect(kSchemaVersion, 2);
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
}
