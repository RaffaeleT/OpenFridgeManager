import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/db/seed/builtin_ids.dart';
import 'package:open_fridge_manager/data/db/seed/builtin_taxonomies.dart';
import 'package:open_fridge_manager/data/repositories/categories_repository_impl.dart';
import 'package:open_fridge_manager/data/repositories/locations_repository_impl.dart';
import 'package:open_fridge_manager/data/repositories/product_items_repository_impl.dart';
import 'package:open_fridge_manager/domain/repositories/product_items_repository.dart';

import 'test_database.dart';

/// Tests for the local write path of `sync_write.dart` (ADR-11, task R1):
/// the monotonic `updated_at` stamp and the centralized insert metadata.
///
/// Timestamps are compared as the raw unix seconds stored in SQLite, so that
/// "strictly greater by one second" is asserted on the value the merge will
/// actually compare, not on a round-tripped local `DateTime`.
void main() {
  late AppDatabase db;

  setUp(() => db = openTestDatabase());
  tearDown(() => db.close());

  int seconds(DateTime value) => value.millisecondsSinceEpoch ~/ 1000;

  Future<({int updatedAt, int? deletedAt, int syncVersion, String device})>
  rawMeta(String table, String id) async {
    final row = await db
        .customSelect(
          'SELECT updated_at, deleted_at, sync_version, source_device_id '
          'FROM $table WHERE id = ?',
          variables: [Variable<String>(id)],
        )
        .getSingle();
    return (
      updatedAt: row.read<int>('updated_at'),
      deletedAt: row.read<int?>('deleted_at'),
      syncVersion: row.read<int>('sync_version'),
      device: row.read<String>('source_device_id'),
    );
  }

  /// Simulates a row applied verbatim from a peer whose clock runs ahead: the
  /// metadata are written raw, as ADR-11's sync applier will do, bypassing the
  /// local helpers on purpose.
  Future<void> receiveFromFuture(
    String table,
    String id,
    DateTime futureUpdatedAt,
  ) async {
    await db.customUpdate(
      'UPDATE $table SET updated_at = ?, source_device_id = ? WHERE id = ?',
      variables: [
        Variable<DateTime>(futureUpdatedAt),
        const Variable<String>('peer-with-fast-clock'),
        Variable<String>(id),
      ],
    );
  }

  final future = testNow.add(const Duration(days: 30));

  group('monotonic stamp on a row received "from the future"', () {
    test('a local product update dominates the future version', () async {
      await db.productItemsDao.insertItem(
        productFixture(id: 'p1'),
        deviceId: 'device-a',
        now: testNow,
      );
      await receiveFromFuture('product_items', 'p1', future);
      final before = await rawMeta('product_items', 'p1');

      await db.productItemsDao.updateItem(
        'p1',
        const ProductItemsCompanion(name: Value('edited here')),
        deviceId: 'device-a',
        now: testNow.add(const Duration(minutes: 1)),
      );

      final after = await rawMeta('product_items', 'p1');
      expect(after.updatedAt, greaterThan(before.updatedAt));
      expect(after.updatedAt, seconds(future) + 1);
      expect(after.device, 'device-a');
    });

    test('a metadata-only update (no user columns) also dominates', () async {
      await db.productItemsDao.insertItem(
        productFixture(id: 'p1'),
        deviceId: 'device-a',
        now: testNow,
      );
      await receiveFromFuture('product_items', 'p1', future);

      await db.productItemsDao.updateItem(
        'p1',
        const ProductItemsCompanion(),
        deviceId: 'device-a',
        now: testNow,
      );

      expect(
        (await rawMeta('product_items', 'p1')).updatedAt,
        seconds(future) + 1,
      );
    });

    test('a consumption (partial and final) dominates', () async {
      await db.productItemsDao.insertItem(
        productFixture(id: 'p1').copyWith(quantity: const Value(2)),
        deviceId: 'device-a',
        now: testNow,
      );
      await receiveFromFuture('product_items', 'p1', future);

      await db.productItemsDao.consume(
        'p1',
        1,
        deviceId: 'device-a',
        residualEpsilon: 1e-9,
        now: testNow,
      );
      final partial = await rawMeta('product_items', 'p1');
      expect(partial.updatedAt, seconds(future) + 1);

      await db.productItemsDao.consume(
        'p1',
        1,
        deviceId: 'device-a',
        residualEpsilon: 1e-9,
        now: testNow,
      );
      final consumed = await rawMeta('product_items', 'p1');
      expect(consumed.deletedAt, isNotNull);
      expect(consumed.updatedAt, seconds(future) + 2);
    });

    test('a soft delete dominates; deleted_at keeps the wall clock', () async {
      await db.productItemsDao.insertItem(
        productFixture(id: 'p1'),
        deviceId: 'device-a',
        now: testNow,
      );
      await receiveFromFuture('product_items', 'p1', future);
      final before = await rawMeta('product_items', 'p1');

      final deleteAt = testNow.add(const Duration(hours: 1));
      await db.productItemsDao.softDelete(
        'p1',
        deviceId: 'device-a',
        now: deleteAt,
      );

      final after = await rawMeta('product_items', 'p1');
      expect(after.updatedAt, greaterThan(before.updatedAt));
      expect(after.deletedAt, seconds(deleteAt));
      expect(
        after.deletedAt!,
        lessThanOrEqualTo(after.updatedAt),
        reason: 'the tombstone is never newer than the version carrying it',
      );
    });

    test('a restore dominates', () async {
      await db.productItemsDao.insertItem(
        productFixture(id: 'p1'),
        deviceId: 'device-a',
        now: testNow,
      );
      await db.productItemsDao.softDelete(
        'p1',
        deviceId: 'device-a',
        now: testNow,
      );
      await receiveFromFuture('product_items', 'p1', future);

      await db.productItemsDao.restore(
        'p1',
        deviceId: 'device-a',
        now: testNow,
      );

      final after = await rawMeta('product_items', 'p1');
      expect(after.deletedAt, isNull);
      expect(after.updatedAt, seconds(future) + 1);
    });

    test('taxonomy updates and soft deletes dominate', () async {
      await db.locationsDao.insertLocation(
        const LocationsCompanion(id: Value('loc_garage'), name: Value('G')),
        deviceId: 'device-a',
        now: testNow,
      );
      await db.categoriesDao.insertCategory(
        const CategoriesCompanion(id: Value('cat_mine'), name: Value('Mine')),
        deviceId: 'device-a',
        now: testNow,
      );
      for (final (table, id) in [
        ('locations', BuiltInLocationIds.pantry),
        ('locations', 'loc_garage'),
        ('categories', BuiltInCategoryIds.dairy),
        ('categories', 'cat_mine'),
        ('status_rules', BuiltInStatusRuleIds.expiring),
      ]) {
        await receiveFromFuture(table, id, future);
      }

      await db.locationsDao.updateLocation(
        BuiltInLocationIds.pantry,
        const LocationsCompanion(name: Value('Larder')),
        deviceId: 'device-a',
        now: testNow,
      );
      await db.locationsDao.softDelete(
        'loc_garage',
        deviceId: 'device-a',
        now: testNow,
      );
      await db.categoriesDao.updateCategory(
        BuiltInCategoryIds.dairy,
        const CategoriesCompanion(name: Value('Latticini')),
        deviceId: 'device-a',
        now: testNow,
      );
      await db.categoriesDao.softDelete(
        'cat_mine',
        deviceId: 'device-a',
        now: testNow,
      );
      // Through the generic, synced update path: the threshold alone is per
      // device and deliberately unstamped (see the test below).
      await db.statusRulesDao.updateRule(
        BuiltInStatusRuleIds.expiring,
        const StatusRulesCompanion(name: Value('Soon')),
        deviceId: 'device-a',
        now: testNow,
      );

      for (final (table, id) in [
        ('locations', BuiltInLocationIds.pantry),
        ('locations', 'loc_garage'),
        ('categories', BuiltInCategoryIds.dairy),
        ('categories', 'cat_mine'),
        ('status_rules', BuiltInStatusRuleIds.expiring),
      ]) {
        final meta = await rawMeta(table, id);
        expect(meta.updatedAt, seconds(future) + 1, reason: '$table/$id');
        expect(meta.device, 'device-a', reason: '$table/$id');
      }
    });
  });

  test('the per-device threshold does not stamp the shared row', () async {
    await receiveFromFuture(
      'status_rules',
      BuiltInStatusRuleIds.expiring,
      future,
    );
    final before = await rawMeta('status_rules', BuiltInStatusRuleIds.expiring);

    await db.statusRulesDao.updateExpiringThreshold(5);

    expect(
      await rawMeta('status_rules', BuiltInStatusRuleIds.expiring),
      before,
    );
  });

  group('monotonic stamp with a normal clock', () {
    test('a later local edit takes the wall clock, not old + 1', () async {
      await db.productItemsDao.insertItem(
        productFixture(id: 'p1'),
        deviceId: 'device-a',
        now: testNow,
      );
      final later = testNow.add(const Duration(hours: 2));

      await db.productItemsDao.updateItem(
        'p1',
        const ProductItemsCompanion(notes: Value('x')),
        deviceId: 'device-a',
        now: later,
      );

      expect((await rawMeta('product_items', 'p1')).updatedAt, seconds(later));
    });

    test(
      'repeated edits at the same instant stay strictly increasing',
      () async {
        // Sub-second `now`: drift stores whole seconds, so these all collapse
        // onto the same stored instant — the worst case for collisions.
        final instant = testNow.add(const Duration(milliseconds: 250));
        await db.productItemsDao.insertItem(
          productFixture(id: 'p1'),
          deviceId: 'device-a',
          now: instant,
        );

        final stamps = <int>[(await rawMeta('product_items', 'p1')).updatedAt];
        for (var i = 0; i < 5; i++) {
          await db.productItemsDao.updateItem(
            'p1',
            ProductItemsCompanion(name: Value('n$i')),
            deviceId: 'device-a',
            now: instant,
          );
          stamps.add((await rawMeta('product_items', 'p1')).updatedAt);
        }
        await db.productItemsDao.softDelete(
          'p1',
          deviceId: 'device-a',
          now: instant,
        );
        stamps.add((await rawMeta('product_items', 'p1')).updatedAt);
        await db.productItemsDao.restore(
          'p1',
          deviceId: 'device-a',
          now: instant,
        );
        stamps.add((await rawMeta('product_items', 'p1')).updatedAt);

        for (var i = 1; i < stamps.length; i++) {
          expect(stamps[i], stamps[i - 1] + 1, reason: 'stamps: $stamps');
        }
      },
    );

    test('concurrent edits of one row do not lose a stamp', () async {
      await db.productItemsDao.insertItem(
        productFixture(id: 'p1'),
        deviceId: 'device-a',
        now: testNow,
      );

      await Future.wait([
        for (var i = 0; i < 4; i++)
          db.productItemsDao.updateItem(
            'p1',
            ProductItemsCompanion(notes: Value('c$i')),
            deviceId: 'device-a',
            now: testNow,
          ),
      ]);

      final meta = await rawMeta('product_items', 'p1');
      expect(meta.updatedAt, seconds(testNow) + 4);
      expect(meta.syncVersion, 5);
    });

    test('a no-op soft delete does not move the stamp', () async {
      await db.productItemsDao.insertItem(
        productFixture(id: 'p1'),
        deviceId: 'device-a',
        now: testNow,
      );
      await db.productItemsDao.softDelete(
        'p1',
        deviceId: 'device-a',
        now: testNow,
      );
      final first = await rawMeta('product_items', 'p1');

      final repeated = await db.productItemsDao.softDelete(
        'p1',
        deviceId: 'device-b',
        now: testNow.add(const Duration(days: 1)),
      );

      expect(repeated, isFalse);
      expect(await rawMeta('product_items', 'p1'), first);
    });
  });

  group('every insert path stamps the sync metadata', () {
    void expectFreshInsert(
      ({int updatedAt, int? deletedAt, int syncVersion, String device}) meta, {
      required int updatedAt,
      required String device,
    }) {
      expect(meta.updatedAt, updatedAt);
      expect(meta.device, device);
      expect(meta.syncVersion, 1);
      expect(meta.deletedAt, isNull);
    }

    final forgedAt = DateTime(1990);

    test('DAO inserts ignore caller-supplied metadata', () async {
      await db.productItemsDao.insertItem(
        productFixture(id: 'p1').copyWith(
          updatedAt: Value(forgedAt),
          sourceDeviceId: const Value('attacker'),
          syncVersion: const Value(999),
          deletedAt: Value(forgedAt),
        ),
        deviceId: 'device-a',
        now: testNow,
      );
      await db.locationsDao.insertLocation(
        LocationsCompanion(
          id: const Value('loc_garage'),
          name: const Value('Garage'),
          updatedAt: Value(forgedAt),
          sourceDeviceId: const Value('attacker'),
          syncVersion: const Value(999),
          deletedAt: Value(forgedAt),
        ),
        deviceId: 'device-a',
        now: testNow,
      );
      await db.categoriesDao.insertCategory(
        CategoriesCompanion(
          id: const Value('cat_mine'),
          name: const Value('Mine'),
          updatedAt: Value(forgedAt),
          sourceDeviceId: const Value('attacker'),
          syncVersion: const Value(999),
          deletedAt: Value(forgedAt),
        ),
        deviceId: 'device-a',
        now: testNow,
      );

      for (final (table, id) in [
        ('product_items', 'p1'),
        ('locations', 'loc_garage'),
        ('categories', 'cat_mine'),
      ]) {
        expectFreshInsert(
          await rawMeta(table, id),
          updatedAt: seconds(testNow),
          device: 'device-a',
        );
      }
    });

    test('DAO inserts without metadata in the companion are stamped', () async {
      await db.productItemsDao.insertItem(
        const ProductItemsCompanion(
          id: Value('p1'),
          name: Value('Milk'),
          categoryId: Value(BuiltInCategoryIds.dairy),
          locationId: Value(BuiltInLocationIds.fridge),
        ),
        deviceId: 'device-a',
        now: testNow,
      );

      expectFreshInsert(
        await rawMeta('product_items', 'p1'),
        updatedAt: seconds(testNow),
        device: 'device-a',
      );
      final item = await db.productItemsDao.findById('p1');
      expect(item!.addedAt, testNow, reason: 'addedAt defaults to the insert');
    });

    test('repository inserts are stamped by the DAO', () async {
      final products = ProductItemsRepositoryImpl(
        db.productItemsDao,
        deviceId: 'device-r',
      );
      final created = await products.insert(
        'p1',
        const NewProductItem(
          name: 'Milk',
          categoryId: BuiltInCategoryIds.dairy,
          locationId: BuiltInLocationIds.fridge,
        ),
        now: testNow,
      );
      expect(created.addedAt, testNow);
      expectFreshInsert(
        await rawMeta('product_items', 'p1'),
        updatedAt: seconds(testNow),
        device: 'device-r',
      );

      // These two have no injectable clock: bound the stamp by wall time.
      final lower = seconds(DateTime.now());
      final locationId = await LocationsRepositoryImpl(
        db.locationsDao,
        deviceId: 'device-r',
      ).add(name: 'Garage');
      final categoryId = await CategoriesRepositoryImpl(
        db.categoriesDao,
        deviceId: 'device-r',
      ).add(name: 'Mine', defaultLocationId: locationId);
      final upper = seconds(DateTime.now());

      for (final (table, id) in [
        ('locations', locationId),
        ('categories', categoryId),
      ]) {
        final meta = await rawMeta(table, id);
        expect(meta.updatedAt, inInclusiveRange(lower, upper));
        expectFreshInsert(meta, updatedAt: meta.updatedAt, device: 'device-r');
      }
    });

    test('the seed stamps every built-in row with the revision', () async {
      // ADR-11, D5: not the seed's wall clock and device, but the built-in
      // revision `R` (unix seconds) and the `builtin` sentinel, so two
      // untouched seeds are identical whatever the install date.
      for (final table in ['locations', 'categories', 'status_rules']) {
        final rows = await db
            .customSelect(
              'SELECT updated_at, deleted_at, sync_version, source_device_id '
              'FROM $table',
            )
            .get();
        expect(rows, isNotEmpty, reason: table);
        for (final row in rows) {
          expect(row.read<int>('sync_version'), 1, reason: table);
          expect(row.read<int?>('deleted_at'), isNull, reason: table);
          expect(row.read<String>('source_device_id'), kBuiltInSourceDeviceId);
          expect(row.read<int>('updated_at'), kBuiltInRevision, reason: table);
        }
      }
    });

    test('a local insert never overwrites an existing row', () async {
      await db.productItemsDao.insertItem(
        productFixture(id: 'p1', name: 'Original'),
        deviceId: 'device-a',
        now: testNow,
      );

      await expectLater(
        db.productItemsDao.insertItem(
          productFixture(id: 'p1', name: 'Duplicate'),
          deviceId: 'device-b',
          now: testNow.add(const Duration(days: 1)),
        ),
        throwsA(isA<SqliteException>()),
      );
      final item = await db.productItemsDao.findById('p1');
      expect(item!.name, 'Original');
      expect(item.sourceDeviceId, 'device-a');
    });
  });

  test('DAO updates refuse a deleted_at in the companion (ADR-11, C6): '
      'the tombstone changes only through soft delete and restore', () async {
    await db.productItemsDao.insertItem(
      productFixture(id: 'p1'),
      deviceId: 'device-a',
      now: testNow,
    );
    await db.categoriesDao.insertCategory(
      const CategoriesCompanion(id: Value('cat_x'), name: Value('X')),
      deviceId: 'device-a',
      now: testNow,
    );
    await db.locationsDao.insertLocation(
      const LocationsCompanion(id: Value('loc_x'), name: Value('X')),
      deviceId: 'device-a',
      now: testNow,
    );
    final before = {
      for (final (table, id) in const [
        ('product_items', 'p1'),
        ('categories', 'cat_x'),
        ('locations', 'loc_x'),
        ('status_rules', BuiltInStatusRuleIds.expiring),
      ])
        '$table/$id': await rawMeta(table, id),
    };
    final later = testNow.add(const Duration(hours: 1));

    await expectLater(
      db.productItemsDao.updateItem(
        'p1',
        ProductItemsCompanion(name: const Value('y'), deletedAt: Value(later)),
        deviceId: 'device-a',
        now: later,
      ),
      throwsArgumentError,
    );
    await expectLater(
      db.categoriesDao.updateCategory(
        'cat_x',
        CategoriesCompanion(deletedAt: Value(later)),
        deviceId: 'device-a',
        now: later,
      ),
      throwsArgumentError,
    );
    await expectLater(
      db.locationsDao.updateLocation(
        'loc_x',
        const LocationsCompanion(deletedAt: Value(null)),
        deviceId: 'device-a',
        now: later,
      ),
      throwsArgumentError,
    );
    await expectLater(
      db.statusRulesDao.updateRule(
        BuiltInStatusRuleIds.expiring,
        StatusRulesCompanion(deletedAt: Value(later)),
        deviceId: 'device-a',
        now: later,
      ),
      throwsArgumentError,
    );

    // Nothing was written: no tombstone, no stamp, no new revision.
    for (final entry in before.entries) {
      final [table, id] = entry.key.split('/');
      expect(await rawMeta(table, id), entry.value, reason: entry.key);
    }
    expect((await db.productItemsDao.findById('p1'))!.name, isNot('y'));
  });

  test('update helpers refuse a text DateTime encoding', () async {
    final textDb = _TextDateTimesDatabase();
    addTearDown(textDb.close);
    await textDb.productItemsDao.insertItem(
      productFixture(id: 'p1'),
      deviceId: 'device-a',
      now: testNow,
    );

    await expectLater(
      textDb.productItemsDao.updateItem(
        'p1',
        const ProductItemsCompanion(name: Value('x')),
        deviceId: 'device-a',
        now: testNow,
      ),
      throwsStateError,
    );
    await expectLater(
      textDb.productItemsDao.softDelete('p1', deviceId: 'device-a'),
      throwsStateError,
    );
  });
}

/// An [AppDatabase] configured with drift's ISO-8601 text `DateTime` encoding,
/// on which the `updated_at + 1` arithmetic would be meaningless.
class _TextDateTimesDatabase extends AppDatabase {
  _TextDateTimesDatabase() : super.forTesting(NativeDatabase.memory());

  @override
  DriftDatabaseOptions get options =>
      const DriftDatabaseOptions(storeDateTimeAsText: true);
}
