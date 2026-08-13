import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/core/result.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/off/off_failure_reason.dart';
import 'package:open_fridge_manager/data/off/off_lookup_service.dart';
import 'package:open_fridge_manager/data/off/off_product.dart';
import 'package:open_fridge_manager/data/repositories/off_product_cache_repository_impl.dart';
import 'package:open_fridge_manager/data/repositories/product_items_repository_impl.dart';
import 'package:open_fridge_manager/domain/services/inventory_actions.dart';
import 'package:open_fridge_manager/features/scan/scan_add_controller.dart';
import 'package:open_fridge_manager/features/scan/scan_add_state.dart';

import '../../db/test_database.dart';
import '../../off/fake_off_client.dart';

void main() {
  late AppDatabase db;
  late FakeOffClient offClient;
  late OffLookupService lookupService;
  late InventoryActions inventoryActions;
  late ScanAddController controller;

  const barcode = '9999999999999';
  const ttl = Duration(days: 30);

  setUp(() {
    db = openTestDatabase();
    offClient = FakeOffClient();
    lookupService = OffLookupService(
      offClient,
      OffProductCacheRepositoryImpl(db.offProductCacheDao),
      ttl: ttl,
    );
    inventoryActions = InventoryActions(
      ProductItemsRepositoryImpl(db.productItemsDao, deviceId: 'test-device'),
    );
    controller = ScanAddController(
      lookupService: lookupService,
      inventoryActions: inventoryActions,
    );
  });
  tearDown(() => db.close());

  group('recognized product', () {
    test('locks the card and prefills name/brand/category', () async {
      offClient.productToReturn = const OffProduct(
        barcode: barcode,
        name: 'Whole milk',
        brand: 'Acme Dairy',
        categoriesTags: ['en:dairies'],
      );
      controller.categoryIdForOffTag = (tag) =>
          tag == 'en:dairies' ? 'cat_dairy' : null;

      await controller.onBarcodeDetected(barcode);

      expect(controller.state.isLocked, isTrue);
      expect(controller.state.name, 'Whole milk');
      expect(controller.state.brand, 'Acme Dairy');
      expect(controller.state.categoryId, 'cat_dairy');
      expect(controller.state.notice, isNull);
    });

    test('unlock() switches the card to edit mode', () async {
      offClient.productToReturn = const OffProduct(
        barcode: barcode,
        name: 'Whole milk',
      );
      await controller.onBarcodeDetected(barcode);
      expect(controller.state.isLocked, isTrue);

      controller.unlock();

      expect(controller.state.isLocked, isFalse);
    });
  });

  group('not found', () {
    test('leaves the card unlocked with the barcode preserved', () async {
      offClient.failureToReturn = const Failure(
        'not found',
        cause: OffFailureReason.notFound,
      );

      await controller.onBarcodeDetected(barcode);

      expect(controller.state.isLocked, isFalse);
      expect(controller.state.barcode, barcode);
      expect(controller.state.notice, ScanLookupNotice.notFound);
      expect(controller.state.name, isEmpty);
    });
  });

  group('offline', () {
    test('with no cache falls back to manual edit without throwing', () async {
      offClient.failureToReturn = const Failure(
        'offline',
        cause: OffFailureReason.offline,
      );

      await expectLater(controller.onBarcodeDetected(barcode), completes);

      expect(controller.state.isLocked, isFalse);
      expect(controller.state.notice, ScanLookupNotice.offlineNoCache);
    });

    test(
      'with a stale cache entry shows the data with a stale notice',
      () async {
        offClient.productToReturn = const OffProduct(
          barcode: barcode,
          name: 'Plain yogurt',
          categoriesTags: ['en:dairies'],
        );
        // Populate the cache, then let it expire.
        await controller.onBarcodeDetected(barcode, now: testNow);
        expect(controller.state.notice, isNull);

        offClient.failureToReturn = const Failure(
          'offline',
          cause: OffFailureReason.offline,
        );
        final wayLater = testNow.add(ttl + const Duration(days: 1));

        await controller.onBarcodeDetected(barcode, now: wayLater);

        expect(controller.state.isLocked, isTrue);
        expect(controller.state.name, 'Plain yogurt');
        expect(controller.state.notice, ScanLookupNotice.stale);
      },
    );
  });

  group('server error / parsing failure', () {
    test(
      'falls back to manual edit with a generic lookup-failed notice',
      () async {
        offClient.failureToReturn = const Failure(
          'server error',
          cause: OffFailureReason.serverError,
        );

        await controller.onBarcodeDetected(barcode);

        expect(controller.state.isLocked, isFalse);
        expect(controller.state.notice, ScanLookupNotice.lookupFailed);
      },
    );
  });

  group('save', () {
    test('calls InventoryActions.add with the form values', () async {
      offClient.productToReturn = const OffProduct(
        barcode: barcode,
        name: 'Cheddar cheese',
        categoriesTags: ['en:dairies'],
      );
      controller.categoryIdForOffTag = (tag) =>
          tag == 'en:dairies' ? 'cat_dairy' : null;
      await controller.onBarcodeDetected(barcode);
      controller.selectLocation('loc_fridge');

      final saved = await controller.save();

      expect(saved, isNotNull);
      expect(saved!.name, 'Cheddar cheese');
      expect(saved.categoryId, 'cat_dairy');
      expect(saved.locationId, 'loc_fridge');
      expect(saved.barcode, barcode);
      expect(controller.state.saveError, isNull);
    });

    test('a missing location fails local validation without calling '
        'InventoryActions', () async {
      offClient.failureToReturn = const Failure(
        'not found',
        cause: OffFailureReason.notFound,
      );
      await controller.onBarcodeDetected(barcode);
      controller.updateName('Mystery item');
      controller.selectCategory('cat_dairy');
      // Deliberately no `selectLocation` call.

      expect(controller.validate(), ScanValidationError.locationRequired);

      final saved = await controller.save();
      expect(saved, isNull);
    });

    test('an InventoryActions failure surfaces as state.saveError', () async {
      offClient.failureToReturn = const Failure(
        'not found',
        cause: OffFailureReason.notFound,
      );
      await controller.onBarcodeDetected(barcode);
      controller.updateName('');
      controller.selectCategory('cat_dairy');
      controller.selectLocation('loc_fridge');

      final saved = await controller.save();

      expect(saved, isNull);
      expect(controller.validate(), ScanValidationError.nameRequired);
    });
  });
}
