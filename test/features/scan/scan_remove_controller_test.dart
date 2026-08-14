import 'package:drift/drift.dart' as drift;
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/repositories/product_items_repository_impl.dart';
import 'package:open_fridge_manager/data/repositories/status_rules_repository_impl.dart';
import 'package:open_fridge_manager/domain/services/inventory_actions.dart';
import 'package:open_fridge_manager/features/scan/scan_remove_controller.dart';
import 'package:open_fridge_manager/features/scan/scan_remove_state.dart';

import '../../db/test_database.dart';

void main() {
  late AppDatabase db;
  late ProductItemsRepositoryImpl productItems;
  late StatusRulesRepositoryImpl statusRules;
  late InventoryActions inventoryActions;
  late ScanRemoveController controller;

  const barcode = '5555555555555';

  setUp(() {
    db = openTestDatabase();
    productItems = ProductItemsRepositoryImpl(
      db.productItemsDao,
      deviceId: 'test-device',
    );
    statusRules = StatusRulesRepositoryImpl(
      db.statusRulesDao,
      deviceId: 'test-device',
    );
    inventoryActions = InventoryActions(productItems);
    controller = ScanRemoveController(
      productItems: productItems,
      statusRules: statusRules,
      inventoryActions: inventoryActions,
    );
  });
  tearDown(() => db.close());

  Future<void> insertProduct({
    required String id,
    String name = 'Yogurt',
    DateTime? expiryDate,
  }) async {
    await db
        .into(db.productItems)
        .insert(
          productFixture(
            id: id,
            name: name,
            expiryDate: expiryDate,
          ).copyWith(barcode: const drift.Value(barcode)),
        );
  }

  group('0 matches', () {
    test('no product in the inventory carries this barcode', () async {
      await controller.onBarcodeDetected(barcode);

      expect(controller.state.step, ScanRemoveStep.noMatch);
      expect(controller.state.candidates, isEmpty);
    });

    test('reset() returns to idle so scanning again is possible', () async {
      await controller.onBarcodeDetected(barcode);
      expect(controller.state.step, ScanRemoveStep.noMatch);

      controller.reset();

      expect(controller.state.step, ScanRemoveStep.idle);
    });
  });

  group('1 match', () {
    test(
      'moves straight to confirming, carrying that single candidate',
      () async {
        await insertProduct(id: 'p1', name: 'Whole milk');

        await controller.onBarcodeDetected(barcode);

        expect(controller.state.step, ScanRemoveStep.confirming);
        expect(controller.state.candidates, hasLength(1));
        expect(controller.state.selected?.item.id, 'p1');
        expect(controller.state.selected?.item.name, 'Whole milk');
      },
    );

    test('confirmRemove() soft-deletes via InventoryActions', () async {
      await insertProduct(id: 'p1', name: 'Whole milk');
      await controller.onBarcodeDetected(barcode);

      final removed = await controller.confirmRemove();

      expect(removed, isNotNull);
      expect(removed!.id, 'p1');
      expect(controller.state.step, ScanRemoveStep.removed);

      // Verify against the DB, not just the controller/UI state: the item
      // must actually be soft deleted (excluded from `findById`), and its
      // deletedAt tombstone must be set.
      expect(await productItems.findById('p1'), isNull);
      final allIncludingDeleted = await db.productItemsDao
          .getAllIncludingDeleted();
      final raw = allIncludingDeleted.firstWhere((row) => row.id == 'p1');
      expect(raw.deletedAt, isNotNull);
    });

    test('undoRemove() restores the item, verified against the DB', () async {
      await insertProduct(id: 'p1', name: 'Whole milk');
      await controller.onBarcodeDetected(barcode);
      final removed = await controller.confirmRemove();
      expect(removed, isNotNull);
      expect(await productItems.findById('p1'), isNull);

      final succeeded = await controller.undoRemove(removed!.id);

      expect(succeeded, isTrue);
      final restored = await productItems.findById('p1');
      expect(restored, isNotNull);
      expect(restored!.deletedAt, isNull);
      expect(restored.name, 'Whole milk');
    });

    test('confirmRemove() surfaces an error if the item was already removed by '
        'another flow in the meantime', () async {
      await insertProduct(id: 'p1', name: 'Whole milk');
      await controller.onBarcodeDetected(barcode);
      expect(controller.state.step, ScanRemoveStep.confirming);

      // Simulate a concurrent removal (e.g. from the Detail screen) that
      // happens after the match but before this confirmation completes.
      await inventoryActions.remove('p1');

      final removed = await controller.confirmRemove();

      expect(removed, isNull);
      expect(controller.state.errorMessage, isNotNull);
      // The step is left as `confirming` rather than silently resetting,
      // so the failure is visible instead of disappearing.
      expect(controller.state.step, ScanRemoveStep.confirming);
    });
  });

  group('N matches', () {
    test('moves to disambiguating with candidates sorted by nearest expiry '
        'first, items without an expiry date last', () async {
      final now = DateTime(2026, 8, 13);
      await insertProduct(id: 'no_expiry', name: 'No expiry item');
      await insertProduct(
        id: 'far',
        name: 'Far expiry',
        expiryDate: now.add(const Duration(days: 30)),
      );
      await insertProduct(
        id: 'soon',
        name: 'Soon expiry',
        expiryDate: now.add(const Duration(days: 2)),
      );
      await insertProduct(
        id: 'already_expired',
        name: 'Already expired',
        expiryDate: now.subtract(const Duration(days: 5)),
      );

      await controller.onBarcodeDetected(barcode, now: now);

      expect(controller.state.step, ScanRemoveStep.disambiguating);
      expect(controller.state.selected, isNull);
      final ids = controller.state.candidates.map((e) => e.item.id).toList();
      expect(ids, ['already_expired', 'soon', 'far', 'no_expiry']);
    });

    test('selectCandidate() moves to confirming for that candidate', () async {
      final now = DateTime(2026, 8, 13);
      await insertProduct(id: 'a', name: 'Product A');
      await insertProduct(id: 'b', name: 'Product B');

      await controller.onBarcodeDetected(barcode, now: now);
      expect(controller.state.step, ScanRemoveStep.disambiguating);

      final candidateB = controller.state.candidates.firstWhere(
        (e) => e.item.id == 'b',
      );
      controller.selectCandidate(candidateB);

      expect(controller.state.step, ScanRemoveStep.confirming);
      expect(controller.state.selected?.item.id, 'b');
    });
  });

  group('debounce', () {
    test('a second onBarcodeDetected call while a lookup is already resolved '
        'and confirming is up does not clear the pending confirmation before '
        'the caller decides', () async {
      await insertProduct(id: 'p1', name: 'Whole milk');
      await controller.onBarcodeDetected(barcode);
      expect(controller.state.step, ScanRemoveStep.confirming);

      // The controller itself does not debounce repeated detections once
      // idle again (that policy lives in the barcode listener widget), but
      // it must never leave two lookups in flight concurrently corrupting
      // state. Re-triggering the same barcode simply redoes the lookup.
      await controller.onBarcodeDetected(barcode);
      expect(controller.state.step, ScanRemoveStep.confirming);
    });
  });
}
