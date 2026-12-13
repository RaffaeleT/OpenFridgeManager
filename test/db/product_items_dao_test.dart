import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/db/seed/builtin_ids.dart';

import 'test_database.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = openTestDatabase());
  tearDown(() => db.close());

  group('CRUD', () {
    test('inserts and reads back a product', () async {
      await db.productItemsDao.insertItem(
        productFixture(id: 'p1', name: 'Milk'),
        deviceId: 'device-a',
        now: testNow,
      );

      final item = await db.productItemsDao.findById('p1');
      expect(item, isNotNull);
      expect(item!.name, 'Milk');
      expect(item.locationId, BuiltInLocationIds.fridge);
      expect(item.quantity, 1);
      expect(item.unit, 'pcs');
    });

    test(
      'stamps sync metadata on insert without the caller doing it',
      () async {
        await db.productItemsDao.insertItem(
          productFixture(id: 'p1'),
          deviceId: 'device-a',
          now: testNow,
        );

        final item = await db.productItemsDao.findById('p1');
        expect(item!.syncVersion, 1);
        expect(item.sourceDeviceId, 'device-a');
        expect(item.updatedAt, testNow);
        expect(item.deletedAt, isNull);
      },
    );

    test('updates a product', () async {
      await db.productItemsDao.insertItem(
        productFixture(id: 'p1', name: 'Milk'),
        deviceId: 'device-a',
        now: testNow,
      );

      final updated = await db.productItemsDao.updateItem(
        'p1',
        const ProductItemsCompanion(name: Value('Whole milk')),
        deviceId: 'device-b',
        now: testNow.add(const Duration(minutes: 5)),
      );

      expect(updated, isTrue);
      final item = await db.productItemsDao.findById('p1');
      expect(item!.name, 'Whole milk');
    });

    test('updating a missing product reports failure', () async {
      final updated = await db.productItemsDao.updateItem(
        'nope',
        const ProductItemsCompanion(name: Value('x')),
        deviceId: 'device-a',
        now: testNow,
      );
      expect(updated, isFalse);
    });

    test('finds products by barcode, location and category', () async {
      await db.productItemsDao.insertItem(
        productFixture(id: 'p1').copyWith(barcode: const Value('123')),
        deviceId: 'device-a',
        now: testNow,
      );

      expect(await db.productItemsDao.findByBarcode('123'), hasLength(1));
      expect(
        await db.productItemsDao.findByLocation(BuiltInLocationIds.fridge),
        hasLength(1),
      );
      expect(
        await db.productItemsDao.findByCategory(BuiltInCategoryIds.dairy),
        hasLength(1),
      );
    });
  });

  group('sync metadata', () {
    test('increments syncVersion on every update', () async {
      await db.productItemsDao.insertItem(
        productFixture(id: 'p1'),
        deviceId: 'device-a',
        now: testNow,
      );

      for (var expected = 2; expected <= 4; expected++) {
        await db.productItemsDao.updateItem(
          'p1',
          ProductItemsCompanion(name: Value('name-$expected')),
          deviceId: 'device-a',
          now: testNow,
        );
        final item = await db.productItemsDao.findById('p1');
        expect(item!.syncVersion, expected);
      }
    });

    test('records the mutating device and refreshes updatedAt', () async {
      await db.productItemsDao.insertItem(
        productFixture(id: 'p1'),
        deviceId: 'device-a',
        now: testNow,
      );

      final later = testNow.add(const Duration(hours: 2));
      await db.productItemsDao.updateItem(
        'p1',
        const ProductItemsCompanion(notes: Value('hello')),
        deviceId: 'device-b',
        now: later,
      );

      final item = await db.productItemsDao.findById('p1');
      expect(item!.sourceDeviceId, 'device-b');
      expect(item.updatedAt, later);
    });

    test('ignores caller-supplied sync metadata', () async {
      await db.productItemsDao.insertItem(
        productFixture(id: 'p1'),
        deviceId: 'device-a',
        now: testNow,
      );

      // A caller tries to forge a version and a foreign device id.
      await db.productItemsDao.updateItem(
        'p1',
        ProductItemsCompanion(
          name: const Value('forged'),
          syncVersion: const Value(999),
          sourceDeviceId: const Value('attacker'),
          updatedAt: Value(DateTime.utc(1990)),
        ),
        deviceId: 'device-a',
        now: testNow,
      );

      final item = await db.productItemsDao.findById('p1');
      expect(item!.syncVersion, 2);
      expect(item.sourceDeviceId, 'device-a');
      // Inserted and updated at the same `testNow`: the monotonic stamp
      // (ADR-11, D3) moves the update one second past the insert, and in any
      // case nowhere near the forged 1990 value.
      expect(item.updatedAt, testNow.add(const Duration(seconds: 1)));
      expect(item.name, 'forged');
    });
  });

  group('soft delete', () {
    test('soft deleted products disappear from the normal reads', () async {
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

      expect(await db.productItemsDao.getAll(), isEmpty);
      expect(await db.productItemsDao.findById('p1'), isNull);
      expect(
        await db.productItemsDao.findByLocation(BuiltInLocationIds.fridge),
        isEmpty,
      );
      expect(
        await db.productItemsDao.findByCategory(BuiltInCategoryIds.dairy),
        isEmpty,
      );
    });

    test('keeps the row so the deletion can be synced', () async {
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

      final all = await db.productItemsDao.getAllIncludingDeleted();
      expect(all, hasLength(1));
      expect(all.single.deletedAt, testNow);
      expect(all.single.syncVersion, 2);
    });

    test('is idempotent under a repeated delete', () async {
      await db.productItemsDao.insertItem(
        productFixture(id: 'p1'),
        deviceId: 'device-a',
        now: testNow,
      );

      final first = await db.productItemsDao.softDelete(
        'p1',
        deviceId: 'device-a',
        now: testNow,
      );
      final second = await db.productItemsDao.softDelete(
        'p1',
        deviceId: 'device-a',
        now: testNow.add(const Duration(days: 1)),
      );

      expect(first, isTrue);
      expect(second, isFalse, reason: 'the second delete must be a no-op');

      final row = (await db.productItemsDao.getAllIncludingDeleted()).single;
      expect(
        row.deletedAt,
        testNow,
        reason: 'the original tombstone must not be refreshed',
      );
      expect(
        row.syncVersion,
        2,
        reason: 'a no-op must not produce a new revision to sync',
      );
    });

    test('restores a soft deleted product', () async {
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

      final restored = await db.productItemsDao.restore(
        'p1',
        deviceId: 'device-a',
        now: testNow,
      );

      expect(restored, isTrue);
      final item = await db.productItemsDao.findById('p1');
      expect(item, isNotNull);
      expect(item!.deletedAt, isNull);
      expect(item.syncVersion, 3);
    });

    test('restoring a live product is a no-op', () async {
      await db.productItemsDao.insertItem(
        productFixture(id: 'p1'),
        deviceId: 'device-a',
        now: testNow,
      );

      final restored = await db.productItemsDao.restore(
        'p1',
        deviceId: 'device-a',
        now: testNow,
      );
      expect(restored, isFalse);
    });

    test('purges only tombstones older than the cutoff', () async {
      await db.productItemsDao.insertItem(
        productFixture(id: 'old'),
        deviceId: 'device-a',
        now: testNow,
      );
      await db.productItemsDao.insertItem(
        productFixture(id: 'recent'),
        deviceId: 'device-a',
        now: testNow,
      );
      await db.productItemsDao.insertItem(
        productFixture(id: 'live'),
        deviceId: 'device-a',
        now: testNow,
      );

      await db.productItemsDao.softDelete(
        'old',
        deviceId: 'device-a',
        now: DateTime.utc(2026),
      );
      await db.productItemsDao.softDelete(
        'recent',
        deviceId: 'device-a',
        now: testNow,
      );

      final purged = await db.productItemsDao.purgeDeletedBefore(
        DateTime.utc(2026, 6),
      );

      expect(purged, 1);
      final remaining = await db.productItemsDao.getAllIncludingDeleted();
      expect(remaining.map((r) => r.id), unorderedEquals(['recent', 'live']));
    });
  });

  group('streams', () {
    test('watchAll emits the inventory without tombstones', () async {
      await db.productItemsDao.insertItem(
        productFixture(id: 'p1'),
        deviceId: 'device-a',
        now: testNow,
      );

      final first = await db.productItemsDao.watchAll().first;
      expect(first, hasLength(1));

      await db.productItemsDao.softDelete(
        'p1',
        deviceId: 'device-a',
        now: testNow,
      );

      final afterDelete = await db.productItemsDao.watchAll().first;
      expect(afterDelete, isEmpty);
    });
  });
}
