import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/db/migrations/schema_migrations.dart';
import 'package:open_fridge_manager/data/db/seed/builtin_ids.dart';
import 'package:open_fridge_manager/data/db/seed/seed_data.dart';
import 'package:open_fridge_manager/data/db/tables/app_settings.dart';
import 'package:sqlite3/sqlite3.dart' show SqliteException;

import 'test_database.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = openTestDatabase());
  tearDown(() => db.close());

  group('schema and migration', () {
    test(
      'opens at the declared schema version and creates every table',
      () async {
        expect(db.schemaVersion, kSchemaVersion);

        // Force the database to actually open and run onCreate.
        await db.locationsDao.getAll();

        final tables = await db
            .customSelect(
              "SELECT name FROM sqlite_master WHERE type = 'table' "
              "AND name NOT LIKE 'sqlite_%'",
            )
            .get();
        final names = tables.map((r) => r.read<String>('name')).toSet();

        expect(
          names,
          containsAll(<String>[
            'product_items',
            'locations',
            'categories',
            'status_rules',
            'off_product_cache',
            'app_settings',
          ]),
        );
      },
    );

    test('records the schema version in user_version', () async {
      await db.locationsDao.getAll();
      final row = await db.customSelect('PRAGMA user_version').getSingle();
      expect(row.read<int>('user_version'), kSchemaVersion);
    });

    test('creates the declared indexes', () async {
      await db.productItemsDao.getAll();
      final rows = await db
          .customSelect("SELECT name FROM sqlite_master WHERE type = 'index'")
          .get();
      final names = rows.map((r) => r.read<String>('name')).toSet();

      expect(
        names,
        containsAll(<String>[
          'idx_product_items_expiry',
          'idx_product_items_location',
          'idx_product_items_category',
          'idx_product_items_barcode',
          'idx_product_items_deleted_at',
        ]),
      );
    });

    test('enables foreign key enforcement on the connection', () async {
      await db.locationsDao.getAll();
      final row = await db.customSelect('PRAGMA foreign_keys').getSingle();
      expect(row.read<int>('foreign_keys'), 1);
    });

    test('rejects an unknown upgrade path instead of half-migrating', () async {
      // An upgrade to a version beyond the last registered step must fail
      // loudly rather than silently leaving the database at an intermediate
      // version. Uses `kSchemaVersion` as the starting point so this test keeps
      // testing the missing-step branch after every future schema bump, instead
      // of quietly turning into a test of the newest real migration.
      expect(
        () => SchemaMigrations.runUpgrade(
          Migrator(db),
          kSchemaVersion,
          kSchemaVersion + 1,
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('registers exactly one step per version transition', () async {
      // A duplicate or missing `from` would make `runUpgrade` either replay the
      // wrong step or throw on a path that is supposed to work; both are only
      // discovered on a user's device, during the upgrade itself.
      final froms = SchemaMigrations.steps.map((s) => s.from).toList();

      expect(froms, hasLength(froms.toSet().length));
      expect(
        froms.toSet(),
        List<int>.generate(kSchemaVersion - 1, (i) => i + 1).toSet(),
      );
    });

    test('refuses downgrades', () async {
      expect(
        () => SchemaMigrations.runUpgrade(Migrator(db), 3, 1),
        throwsA(isA<StateError>()),
      );
    });
  });

  group('foreign keys', () {
    test('rejects a product referencing a missing location', () async {
      await expectLater(
        db.productItemsDao.insertItem(
          productFixture(id: 'p1', locationId: 'loc_does_not_exist'),
          deviceId: 'test-device',
          now: testNow,
        ),
        throwsA(isA<SqliteException>()),
      );
    });

    test('rejects a product referencing a missing category', () async {
      await expectLater(
        db.productItemsDao.insertItem(
          productFixture(id: 'p1', categoryId: 'cat_does_not_exist'),
          deviceId: 'test-device',
          now: testNow,
        ),
        throwsA(isA<SqliteException>()),
      );
    });

    test('restrict prevents hard-deleting a referenced location', () async {
      await db.productItemsDao.insertItem(
        productFixture(id: 'p1'),
        deviceId: 'test-device',
        now: testNow,
      );

      await expectLater(
        db.customStatement(
          "DELETE FROM locations WHERE id = '${BuiltInLocationIds.fridge}'",
        ),
        throwsA(isA<SqliteException>()),
      );
    });
  });

  group('seed', () {
    test(
      'creates the four built-in locations with deterministic ids',
      () async {
        final locations = await db.locationsDao.getAll();

        expect(locations, hasLength(4));
        expect(
          locations.map((l) => l.id),
          containsAll(<String>[
            BuiltInLocationIds.fridge,
            BuiltInLocationIds.freezer,
            BuiltInLocationIds.pantry,
            BuiltInLocationIds.cellar,
          ]),
        );
        expect(locations.every((l) => l.isBuiltIn), isTrue);
      },
    );

    test('creates the three built-in status rules', () async {
      final rules = await db.statusRulesDao.getAll();

      expect(rules, hasLength(3));
      expect(
        rules.map((r) => r.statusKey),
        containsAll(<String>['fresh', 'expiring', 'expired']),
      );

      final expiring = await db.statusRulesDao.findByStatusKey('expiring');
      expect(expiring!.thresholdDays, 3);
    });

    test('creates the OFF categories including the "other" fallback', () async {
      final categories = await db.categoriesDao.getAll();

      expect(categories.length, greaterThanOrEqualTo(10));
      expect(categories.every((c) => c.isBuiltIn), isTrue);

      final dairy = await db.categoriesDao.findById(BuiltInCategoryIds.dairy);
      expect(dairy!.offTag, 'en:dairies');

      final other = await db.categoriesDao.findById(BuiltInCategoryIds.other);
      expect(other!.offTag, isNull);
    });

    test('seeds the built-in categories with their default location', () async {
      final dairy = await db.categoriesDao.findById(BuiltInCategoryIds.dairy);
      expect(dairy!.defaultLocationId, BuiltInLocationIds.fridge);

      final frozen = await db.categoriesDao.findById(BuiltInCategoryIds.frozen);
      expect(frozen!.defaultLocationId, BuiltInLocationIds.freezer);

      final pantryStaples = await db.categoriesDao.findById(
        BuiltInCategoryIds.pantryStaples,
      );
      expect(pantryStaples!.defaultLocationId, BuiltInLocationIds.pantry);

      final other = await db.categoriesDao.findById(BuiltInCategoryIds.other);
      expect(
        other!.defaultLocationId,
        isNull,
        reason: 'the fallback category has no obvious default location',
      );
    });

    test('creates the settings singleton with a device id', () async {
      final settings = await db.appSettingsDao.findSettings();

      expect(settings, isNotNull);
      expect(settings!.id, AppSettings.singletonId);
      expect(settings.deviceId, isNotEmpty);
      expect(settings.contributeToOff, isFalse);
      expect(settings.expiringThresholdDays, 3);
    });

    test('is idempotent: re-running it does not duplicate rows', () async {
      final before = await db.locationsDao.getAll();

      await seedBuiltInData(db, deviceId: 'another-device', now: testNow);
      await seedBuiltInData(db, deviceId: 'another-device', now: testNow);

      final after = await db.locationsDao.getAll();
      expect(after.length, before.length);
      expect(
        await db.categoriesDao.getAll(),
        hasLength(before.isEmpty ? 0 : 10),
      );
      expect(await db.statusRulesDao.getAll(), hasLength(3));
    });

    test('re-running the seed preserves user edits to built-in rows', () async {
      // A user renames a built-in location from Settings.
      await db.locationsDao.updateLocation(
        BuiltInLocationIds.cellar,
        const LocationsCompanion(name: Value('Garage')),
        deviceId: 'test-device',
        now: testNow,
      );

      // The seed runs again (e.g. on the next app launch).
      await seedBuiltInData(db, deviceId: 'test-device', now: testNow);

      final cellar = await db.locationsDao.findById(BuiltInLocationIds.cellar);
      expect(
        cellar!.name,
        'Garage',
        reason: 'the seed must never overwrite a user-edited built-in row',
      );
    });

    test('does not create a second settings row', () async {
      await seedBuiltInData(db, deviceId: 'another-device', now: testNow);

      final rows = await db
          .customSelect('SELECT COUNT(*) AS c FROM app_settings')
          .getSingle();
      expect(rows.read<int>('c'), 1);
    });

    test('the settings check constraint rejects a second row', () async {
      await expectLater(
        db.customStatement(
          "INSERT INTO app_settings (id, device_id) VALUES (2, 'x')",
        ),
        throwsA(isA<SqliteException>()),
      );
    });
  });
}
