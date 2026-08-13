import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/db/seed/builtin_ids.dart';
import 'package:open_fridge_manager/data/repositories/product_items_repository_impl.dart';
import 'package:open_fridge_manager/domain/repositories/product_items_repository.dart';
import 'package:open_fridge_manager/domain/services/inventory_actions.dart';

import '../db/test_database.dart';

void main() {
  late AppDatabase db;
  late InventoryActions actions;

  setUp(() {
    db = openTestDatabase();
    actions = InventoryActions(
      ProductItemsRepositoryImpl(db.productItemsDao, deviceId: 'device-a'),
    );
  });
  tearDown(() => db.close());

  NewProductItem newItem({
    String name = 'Milk',
    String categoryId = BuiltInCategoryIds.dairy,
    String locationId = BuiltInLocationIds.fridge,
    double quantity = 1,
    String unit = 'pcs',
    DateTime? expiryDate,
  }) => NewProductItem(
    name: name,
    categoryId: categoryId,
    locationId: locationId,
    quantity: quantity,
    unit: unit,
    expiryDate: expiryDate,
  );

  group('add', () {
    test('adds a product and returns it', () async {
      final result = await actions.add(newItem(name: 'Yogurt'), now: testNow);

      expect(result.isSuccess, isTrue);
      final item = result.valueOrNull!;
      expect(item.name, 'Yogurt');
      expect(item.categoryId, BuiltInCategoryIds.dairy);
      expect(item.locationId, BuiltInLocationIds.fridge);

      final stored = await db.productItemsDao.findById(item.id);
      expect(stored, isNotNull);
    });

    test('rejects an empty name', () async {
      final result = await actions.add(newItem(name: '   '), now: testNow);
      expect(result.isFailure, isTrue);
      expect(result.failureOrNull?.message, contains('name'));
    });

    test('rejects a non-positive quantity', () async {
      final result = await actions.add(newItem(quantity: 0), now: testNow);
      expect(result.isFailure, isTrue);
      expect(result.failureOrNull?.message, contains('Quantity'));
    });

    test('rejects an empty unit', () async {
      final result = await actions.add(newItem(unit: ''), now: testNow);
      expect(result.isFailure, isTrue);
      expect(result.failureOrNull?.message, contains('Unit'));
    });
  });

  group('remove and undo', () {
    test('soft deletes a product and returns its previous state', () async {
      final added = await actions.add(newItem(name: 'Cheese'), now: testNow);
      final id = added.valueOrNull!.id;

      final removed = await actions.remove(id, now: testNow);

      expect(removed.isSuccess, isTrue);
      expect(removed.valueOrNull?.name, 'Cheese');
      expect(await db.productItemsDao.findById(id), isNull);
    });

    test('fails to remove a non-existent product', () async {
      final result = await actions.remove('missing', now: testNow);
      expect(result.isFailure, isTrue);
    });

    test('undoRemove restores a soft deleted product', () async {
      final added = await actions.add(newItem(name: 'Butter'), now: testNow);
      final id = added.valueOrNull!.id;
      await actions.remove(id, now: testNow);

      final restored = await actions.undoRemove(id, now: testNow);

      expect(restored.isSuccess, isTrue);
      expect(restored.valueOrNull?.name, 'Butter');
      expect(await db.productItemsDao.findById(id), isNotNull);
    });

    test('undoRemove fails for a product that was never removed', () async {
      final added = await actions.add(newItem(), now: testNow);
      final id = added.valueOrNull!.id;

      final result = await actions.undoRemove(id, now: testNow);
      expect(result.isFailure, isTrue);
    });
  });

  group('setExpiry', () {
    test('sets a new expiry date', () async {
      final added = await actions.add(newItem(), now: testNow);
      final id = added.valueOrNull!.id;

      final newExpiry = testNow.add(const Duration(days: 10));
      final result = await actions.setExpiry(id, newExpiry, now: testNow);

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull?.expiryDate, newExpiry);
    });

    test('clears the expiry date with an explicit null', () async {
      final added = await actions.add(
        newItem(expiryDate: testNow.add(const Duration(days: 5))),
        now: testNow,
      );
      final id = added.valueOrNull!.id;

      final result = await actions.setExpiry(id, null, now: testNow);

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull?.expiryDate, isNull);
    });
  });

  group('update', () {
    test('applies a partial change set', () async {
      final added = await actions.add(newItem(name: 'Eggs'), now: testNow);
      final id = added.valueOrNull!.id;

      final result = await actions.update(
        id,
        const ProductItemChanges(name: 'Free-range eggs', quantity: 6),
        now: testNow,
      );

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull?.name, 'Free-range eggs');
      expect(result.valueOrNull?.quantity, 6);
    });

    test('rejects an empty change set', () async {
      final added = await actions.add(newItem(), now: testNow);
      final id = added.valueOrNull!.id;

      final result = await actions.update(
        id,
        const ProductItemChanges(),
        now: testNow,
      );
      expect(result.isFailure, isTrue);
    });

    test('fails for a non-existent product', () async {
      final result = await actions.update(
        'missing',
        const ProductItemChanges(name: 'x'),
        now: testNow,
      );
      expect(result.isFailure, isTrue);
    });

    test('rejects a change set with an invalid new quantity', () async {
      final added = await actions.add(newItem(), now: testNow);
      final id = added.valueOrNull!.id;

      final result = await actions.update(
        id,
        const ProductItemChanges(quantity: -1),
        now: testNow,
      );
      expect(result.isFailure, isTrue);
    });
  });
}
