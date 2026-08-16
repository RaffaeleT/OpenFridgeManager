import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/core/result.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/ocr/expiry_date_parser.dart';
import 'package:open_fridge_manager/data/ocr/fake_text_recognition_service.dart';
import 'package:open_fridge_manager/data/off/off_failure_reason.dart';
import 'package:open_fridge_manager/data/off/off_lookup_service.dart';
import 'package:open_fridge_manager/data/off/off_product.dart';
import 'package:open_fridge_manager/data/repositories/off_product_cache_repository_impl.dart';
import 'package:open_fridge_manager/data/repositories/product_items_repository_impl.dart';
import 'package:open_fridge_manager/domain/services/inventory_actions.dart';
import 'package:open_fridge_manager/features/scan/scan_add_controller.dart';
import 'package:open_fridge_manager/features/scan/scan_add_state.dart';
import 'package:open_fridge_manager/features/scan/scan_expiry_state.dart'
    show ScanExpiryOcrNotice;

import '../../db/test_database.dart';
import '../../off/fake_off_client.dart';

void main() {
  late AppDatabase db;
  late FakeOffClient offClient;
  late OffLookupService lookupService;
  late InventoryActions inventoryActions;
  late FakeTextRecognitionService textRecognition;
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
    textRecognition = FakeTextRecognitionService();
    controller = ScanAddController(
      lookupService: lookupService,
      inventoryActions: inventoryActions,
      textRecognitionService: textRecognition,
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

    test("preselects the resolved category's default location when none is "
        'set yet', () async {
      offClient.productToReturn = const OffProduct(
        barcode: barcode,
        name: 'Whole milk',
        categoriesTags: ['en:dairies'],
      );
      controller.categoryIdForOffTag = (tag) =>
          tag == 'en:dairies' ? 'cat_dairy' : null;
      controller.defaultLocationIdForCategory = (categoryId) =>
          categoryId == 'cat_dairy' ? 'loc_fridge' : null;

      await controller.onBarcodeDetected(barcode);

      expect(controller.state.categoryId, 'cat_dairy');
      expect(controller.state.locationId, 'loc_fridge');
    });

    test(
      'never overwrites a location the user already picked before scanning',
      () async {
        controller.selectLocation('loc_pantry');
        offClient.productToReturn = const OffProduct(
          barcode: barcode,
          name: 'Whole milk',
          categoriesTags: ['en:dairies'],
        );
        controller.categoryIdForOffTag = (tag) =>
            tag == 'en:dairies' ? 'cat_dairy' : null;
        controller.defaultLocationIdForCategory = (_) => 'loc_fridge';

        await controller.onBarcodeDetected(barcode);

        expect(controller.state.locationId, 'loc_pantry');
      },
    );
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

  group('selectCategory', () {
    test('preselects the default location when none is set yet', () {
      controller.defaultLocationIdForCategory = (categoryId) =>
          categoryId == 'cat_dairy' ? 'loc_fridge' : null;

      controller.selectCategory('cat_dairy');

      expect(controller.state.categoryId, 'cat_dairy');
      expect(controller.state.locationId, 'loc_fridge');
    });

    test('never overwrites a location already chosen manually', () {
      controller.selectLocation('loc_pantry');
      controller.defaultLocationIdForCategory = (_) => 'loc_fridge';

      controller.selectCategory('cat_dairy');

      expect(controller.state.locationId, 'loc_pantry');
    });

    test(
      'never overwrites the location preselected by a previous category',
      () {
        controller.defaultLocationIdForCategory = (categoryId) => {
          'cat_dairy': 'loc_fridge',
          'cat_frozen': 'loc_freezer',
        }[categoryId];

        controller.selectCategory('cat_dairy');
        expect(controller.state.locationId, 'loc_fridge');

        controller.selectCategory('cat_frozen');
        expect(
          controller.state.locationId,
          'loc_fridge',
          reason:
              'switching category must not override a location the '
              'first selection already preselected',
        );
      },
    );

    test('leaves the location unset when the category has no default', () {
      controller.defaultLocationIdForCategory = (_) => null;

      controller.selectCategory('cat_other');

      expect(controller.state.locationId, isNull);
    });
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

  group('recognizeExpiryDate', () {
    test('a recognizable date prefills expiryDate/recognizedDate', () async {
      textRecognition.textToReturn = 'EXP 25/03/2026';

      final future = controller.recognizeExpiryDate('/tmp/expiry.jpg');
      expect(controller.state.isRecognizingText, isTrue);
      await future;

      expect(textRecognition.recognizedPaths, ['/tmp/expiry.jpg']);
      expect(controller.state.isRecognizingText, isFalse);
      expect(controller.state.expiryDate, DateTime(2026, 3, 25));
      expect(controller.state.recognizedDate, DateTime(2026, 3, 25));
      expect(controller.state.recognizedGranularity, ExpiryDateGranularity.day);
      expect(controller.state.ocrNotice, isNull);
    });

    test('text with no recognizable date sets ocrNotice.noDateRecognized and '
        'leaves expiryDate unset', () async {
      textRecognition.textToReturn = 'Ingredients: milk, salt.';

      await controller.recognizeExpiryDate('/tmp/expiry.jpg');

      expect(controller.state.isRecognizingText, isFalse);
      expect(controller.state.expiryDate, isNull);
      expect(controller.state.recognizedDate, isNull);
      expect(controller.state.ocrNotice, ScanExpiryOcrNotice.noDateRecognized);
    });

    test(
      'a recognition failure sets ocrNotice.captureFailed without throwing',
      () async {
        textRecognition.failureToReturn = const Failure('recognizer error');

        await expectLater(
          controller.recognizeExpiryDate('/tmp/expiry.jpg'),
          completes,
        );

        expect(controller.state.isRecognizingText, isFalse);
        expect(controller.state.expiryDate, isNull);
        expect(controller.state.ocrNotice, ScanExpiryOcrNotice.captureFailed);
      },
    );
  });
}
