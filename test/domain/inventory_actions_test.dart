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

  group('consume', () {
    test('decrements the quantity on a partial consumption', () async {
      final added = await actions.add(newItem(quantity: 3), now: testNow);
      final id = added.valueOrNull!.id;

      final result = await actions.consume(id, 1, now: testNow);

      expect(result.isSuccess, isTrue);
      final outcome = result.valueOrNull!;
      expect(outcome.before.quantity, 3);
      expect(outcome.after, isNotNull);
      expect(outcome.wasRemoved, isFalse);
      expect(outcome.after!.quantity, 2);

      final stored = await db.productItemsDao.findById(id);
      expect(stored?.quantity, 2);
    });

    test('soft deletes the lot when the consumption empties it', () async {
      final added = await actions.add(newItem(quantity: 2), now: testNow);
      final id = added.valueOrNull!.id;

      final result = await actions.consume(id, 2, now: testNow);

      expect(result.isSuccess, isTrue);
      final outcome = result.valueOrNull!;
      expect(outcome.before.quantity, 2);
      expect(outcome.after, isNull);
      expect(outcome.wasRemoved, isTrue);
      expect(await db.productItemsDao.findById(id), isNull);
    });

    test('soft deletes the lot when the amount exceeds the quantity', () async {
      final added = await actions.add(newItem(quantity: 2), now: testNow);
      final id = added.valueOrNull!.id;

      final result = await actions.consume(id, 5, now: testNow);

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull?.before.quantity, 2);
      expect(result.valueOrNull?.after, isNull);
      expect(await db.productItemsDao.findById(id), isNull);
    });

    test('collapses a floating point residue to a delete, leaving no '
        'phantom lot', () async {
      final added = await actions.add(newItem(quantity: 0.3), now: testNow);
      final id = added.valueOrNull!.id;

      // 0.3 - 0.1 - 0.1 - 0.1 is ~5.6e-17, not 0: a `<= 0` test would keep the
      // row alive with an invisible residue.
      await actions.consume(id, 0.1, now: testNow);
      await actions.consume(id, 0.1, now: testNow);
      final last = await actions.consume(id, 0.1, now: testNow);

      expect(last.isSuccess, isTrue);
      expect(last.valueOrNull?.after, isNull);
      expect(last.valueOrNull!.before.quantity, greaterThan(0));
      expect(last.valueOrNull!.before.quantity, lessThan(0.1000001));
      expect(await db.productItemsDao.findById(id), isNull);
    });

    test('keeps a residue that is above the epsilon', () async {
      final added = await actions.add(newItem(quantity: 1), now: testNow);
      final id = added.valueOrNull!.id;

      final result = await actions.consume(id, 1 - 1e-6, now: testNow);

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull?.after, isNotNull);
      expect(result.valueOrNull?.after?.quantity, closeTo(1e-6, 1e-12));
    });

    test('rejects a zero amount', () async {
      final added = await actions.add(newItem(quantity: 2), now: testNow);
      final id = added.valueOrNull!.id;

      final result = await actions.consume(id, 0, now: testNow);

      expect(result.isFailure, isTrue);
      expect(result.failureOrNull?.message, contains('greater than zero'));
      final stored = await db.productItemsDao.findById(id);
      expect(stored?.quantity, 2, reason: 'the lot must be left untouched');
    });

    test('rejects a negative amount', () async {
      final added = await actions.add(newItem(quantity: 2), now: testNow);
      final id = added.valueOrNull!.id;

      final result = await actions.consume(id, -1, now: testNow);

      expect(result.isFailure, isTrue);
      expect(result.failureOrNull?.message, contains('greater than zero'));
      expect((await db.productItemsDao.findById(id))?.quantity, 2);
    });

    test('fails for a non-existent product', () async {
      final result = await actions.consume('missing', 1, now: testNow);
      expect(result.isFailure, isTrue);
    });

    test('fails for an already removed product', () async {
      final added = await actions.add(newItem(quantity: 3), now: testNow);
      final id = added.valueOrNull!.id;
      await actions.remove(id, now: testNow);

      final result = await actions.consume(id, 1, now: testNow);
      expect(result.isFailure, isTrue);
    });

    test('undoes a partial consumption by restoring before.quantity', () async {
      final added = await actions.add(newItem(quantity: 3), now: testNow);
      final id = added.valueOrNull!.id;
      final outcome = (await actions.consume(id, 1, now: testNow)).valueOrNull!;

      expect(outcome.after, isNotNull);
      final undone = await actions.update(
        outcome.before.id,
        ProductItemChanges(quantity: outcome.before.quantity),
        now: testNow,
      );

      expect(undone.isSuccess, isTrue);
      expect(undone.valueOrNull?.quantity, 3);
      expect((await db.productItemsDao.findById(id))?.quantity, 3);
    });

    test('undoes an emptying consumption via undoRemove', () async {
      final added = await actions.add(newItem(quantity: 2), now: testNow);
      final id = added.valueOrNull!.id;
      final outcome = (await actions.consume(id, 2, now: testNow)).valueOrNull!;

      expect(outcome.after, isNull);
      final undone = await actions.undoRemove(outcome.before.id, now: testNow);

      expect(undone.isSuccess, isTrue);
      expect(undone.valueOrNull?.quantity, 2);
      final stored = await db.productItemsDao.findById(id);
      expect(stored, isNotNull);
      expect(stored?.quantity, 2);
    });

    test('reports the removed branch when the lot disappears before the '
        'read back, instead of failing a committed write', () async {
      final added = await actions.add(newItem(quantity: 3), now: testNow);
      final id = added.valueOrNull!.id;

      // Stands in for a concurrent consumption that empties the lot between
      // the decrement's commit and the read back of the new state.
      final repository = ProductItemsRepositoryImpl(
        db.productItemsDao,
        deviceId: 'device-a',
      );
      final consumption = actions.consume(id, 1, now: testNow);
      await repository.softDelete(id, now: testNow);
      final result = await consumption;

      // The decrement did happen, so the caller must still get `before` and
      // therefore a usable undo, never a failure.
      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull?.before.quantity, 3);
      expect(await db.productItemsDao.findById(id), isNull);
    });

    test(
      'leaves the lot consistent across two sequential consumptions',
      () async {
        final added = await actions.add(newItem(quantity: 3), now: testNow);
        final id = added.valueOrNull!.id;

        final first = await actions.consume(id, 1, now: testNow);
        final second = await actions.consume(id, 1, now: testNow);

        expect(first.valueOrNull?.after?.quantity, 2);
        expect(
          second.valueOrNull?.before.quantity,
          2,
          reason: 'the second consumption must see the first one committed',
        );
        expect(second.valueOrNull?.after?.quantity, 1);
        expect((await db.productItemsDao.findById(id))?.quantity, 1);
      },
    );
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
