import 'dart:async';

import 'package:drift/drift.dart' as drift;
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/core/result.dart';
import 'package:open_fridge_manager/data/db/app_database.dart' hide ProductItem;
import 'package:open_fridge_manager/data/db/seed/builtin_ids.dart';
import 'package:open_fridge_manager/data/ocr/expiry_date_parser.dart';
import 'package:open_fridge_manager/data/ocr/fake_text_recognition_service.dart';
import 'package:open_fridge_manager/data/off/off_failure_reason.dart';
import 'package:open_fridge_manager/data/off/off_lookup_service.dart';
import 'package:open_fridge_manager/data/off/off_product.dart';
import 'package:open_fridge_manager/data/repositories/off_product_cache_repository_impl.dart';
import 'package:open_fridge_manager/data/repositories/product_items_repository_impl.dart';
import 'package:open_fridge_manager/domain/entities/entities.dart';
import 'package:open_fridge_manager/domain/services/inventory_actions.dart';
import 'package:open_fridge_manager/features/scan/camera/fake_barcode_scanner.dart';
import 'package:open_fridge_manager/features/scan/scan_notices.dart';
import 'package:open_fridge_manager/features/scan/scan_session_controller.dart';
import 'package:open_fridge_manager/features/scan/scan_session_state.dart';

import '../../db/test_database.dart';
import '../../off/fake_off_client.dart';

void main() {
  late AppDatabase db;
  late ProductItemsRepositoryImpl productItems;
  late InventoryActions inventoryActions;
  late FakeOffClient offClient;
  late OffLookupService lookupService;
  late FakeTextRecognitionService textRecognition;
  late DateTime clockNow;
  late ScanSessionController controller;

  const barcode = '8001234567890';
  const otherBarcode = '8009876543210';

  ScanSessionController buildController({FakeBarcodeScanner? scanner}) {
    return ScanSessionController(
      inventoryActions: inventoryActions,
      productItems: productItems,
      lookupService: lookupService,
      textRecognitionService: textRecognition,
      scanner: scanner,
      clock: () => clockNow,
    );
  }

  setUp(() {
    db = openTestDatabase();
    productItems = ProductItemsRepositoryImpl(
      db.productItemsDao,
      deviceId: 'test-device',
    );
    inventoryActions = InventoryActions(productItems);
    offClient = FakeOffClient();
    lookupService = OffLookupService(
      offClient,
      OffProductCacheRepositoryImpl(db.offProductCacheDao),
    );
    textRecognition = FakeTextRecognitionService();
    clockNow = DateTime(2026, 8, 16, 10);
    controller = buildController();
  });
  tearDown(() {
    controller.dispose();
    return db.close();
  });

  Future<void> insertLot({
    required String id,
    String name = 'Yogurt',
    String barcodeValue = barcode,
    String categoryId = 'cat_dairy',
    String locationId = 'loc_fridge',
    double quantity = 1,
    DateTime? expiryDate,
  }) async {
    await db
        .into(db.productItems)
        .insert(
          productFixture(
            id: id,
            name: name,
            categoryId: categoryId,
            locationId: locationId,
            expiryDate: expiryDate,
          ).copyWith(
            barcode: drift.Value(barcodeValue),
            quantity: drift.Value(quantity),
          ),
        );
  }

  group('routing: barcode vs date', () {
    test('a barcode establishes the focus; a date lands on it, not on a new '
        'lookup', () async {
      await insertLot(id: 'p1', name: 'Whole milk');

      await controller.onBarcodeDetected(barcode);
      expect(controller.state.step, ScanStep.choosing);
      expect(controller.state.barcode, barcode);

      await controller.focusOnExisting(controller.state.candidates.single);
      expect(controller.state.step, ScanStep.focused);

      await controller.onDateRecognized(DateTime(2026, 12, 1));

      // The date went to the focused lot, and the barcode did not change: a
      // date is never mistaken for a code to look up.
      expect(controller.state.barcode, barcode);
      expect(controller.state.focus?.item.expiryDate, DateTime(2026, 12, 1));
      expect(await productItems.findById('p1'), isNotNull);
      expect(
        (await productItems.findById('p1'))!.expiryDate,
        DateTime(2026, 12, 1),
      );
      expect(controller.state.pendingDate, isNull);
    });

    test('recognizeExpiryDate routes through ExpiryDateParser and writes the '
        'date onto the focused lot', () async {
      await insertLot(id: 'p1');
      await controller.onBarcodeDetected(barcode);
      await controller.focusOnExisting(controller.state.candidates.single);

      textRecognition.textToReturn = 'SCAD 25/03/2027';
      await controller.recognizeExpiryDate('/tmp/expiry.jpg', now: clockNow);

      expect(textRecognition.recognizedPaths, ['/tmp/expiry.jpg']);
      expect(controller.state.isRecognizingText, isFalse);
      expect(controller.state.ocrNotice, isNull);
      expect(
        (await productItems.findById('p1'))!.expiryDate,
        DateTime(2027, 3, 25),
      );
    });

    test(
      'text with no plausible date changes nothing but the notice',
      () async {
        await insertLot(id: 'p1');
        await controller.onBarcodeDetected(barcode);
        await controller.focusOnExisting(controller.state.candidates.single);

        textRecognition.textToReturn = 'Ingredients: milk, salt. L2450123456';
        await controller.recognizeExpiryDate('/tmp/expiry.jpg', now: clockNow);

        expect(
          controller.state.ocrNotice,
          ScanExpiryOcrNotice.noDateRecognized,
        );
        expect(controller.state.pendingDate, isNull);
        expect((await productItems.findById('p1'))!.expiryDate, isNull);
      },
    );

    test('an OCR failure reports captureFailed without throwing', () async {
      textRecognition.failureToReturn = const Failure('recognizer exploded');

      await expectLater(
        controller.recognizeExpiryDate('/tmp/expiry.jpg'),
        completes,
      );

      expect(controller.state.ocrNotice, ScanExpiryOcrNotice.captureFailed);
      expect(controller.state.isRecognizingText, isFalse);
    });
  });

  group('a date read with no focus', () {
    test('is held pending and applied to the very next focus', () async {
      await controller.onDateRecognized(DateTime(2027, 1, 31));

      expect(controller.state.pendingDate, DateTime(2027, 1, 31));
      expect(controller.state.hasFocus, isFalse);

      await insertLot(id: 'p1');
      await controller.onBarcodeDetected(barcode);

      expect(controller.state.focus?.item.id, 'p1');
      expect(controller.state.pendingDate, isNull);
      expect(
        (await productItems.findById('p1'))!.expiryDate,
        DateTime(2027, 1, 31),
      );
    });

    test('scanning an unknown barcode after a date auto-adds the lot already '
        'carrying that date (requirement 2: barcode then date)', () async {
      offClient.productToReturn = const OffProduct(
        barcode: barcode,
        name: 'Greek yogurt',
        categoriesTags: ['en:dairies'],
      );
      controller.categoryIdForOffTag = (tag) =>
          tag == 'en:dairies' ? 'cat_dairy' : null;
      controller.defaultLocationIdForCategory = (_) => 'loc_fridge';

      await controller.onDateRecognized(DateTime(2026, 11, 5));
      await controller.onBarcodeDetected(barcode);

      final created = controller.state.focus!.item;
      expect(created.name, 'Greek yogurt');
      expect(created.expiryDate, DateTime(2026, 11, 5));
      expect(controller.state.pendingDate, isNull);
      // Written in a single insert, not an insert followed by an update: the
      // lot is never briefly visible without the date the user gave.
      expect(created.syncVersion, 1);
    });

    test('discardPendingDate stops it attaching to the next product', () async {
      await controller.onDateRecognized(DateTime(2027, 1, 31));
      controller.discardPendingDate();

      await insertLot(id: 'p1');
      await controller.onBarcodeDetected(barcode);

      expect(controller.state.pendingDate, isNull);
      expect((await productItems.findById('p1'))!.expiryDate, isNull);
    });
  });

  group('debounce', () {
    test('the same barcode within 3 s is ignored', () async {
      await insertLot(id: 'p1');

      await controller.onBarcodeDetected(barcode);
      expect(controller.state.candidates, hasLength(1));

      await insertLot(id: 'p2', name: 'A second lot');
      clockNow = clockNow.add(const Duration(milliseconds: 2999));
      await controller.onBarcodeDetected(barcode);

      // The repeat read never ran: the candidate list is the stale one from
      // the first read, not the two-lot list the database now holds.
      expect(controller.state.candidates, hasLength(1));
    });

    test('the same barcode after 3 s is accepted again — the window resets, '
        'unlike the legacy "last handled barcode" flag', () async {
      await insertLot(id: 'p1');
      await controller.onBarcodeDetected(barcode);
      expect(controller.state.candidates, hasLength(1));

      await insertLot(id: 'p2', name: 'A second lot');
      clockNow = clockNow.add(const Duration(seconds: 3, milliseconds: 1));
      await controller.onBarcodeDetected(barcode);

      expect(controller.state.candidates, hasLength(2));
    });

    test('a repeat read does not extend the window: three reads in a row are '
        'measured from the last accepted one, not the last seen one', () async {
      await insertLot(id: 'p1');
      await controller.onBarcodeDetected(barcode);

      // A code held in frame keeps emitting. None of these must move the
      // window forward, or the debounce would never expire.
      clockNow = clockNow.add(const Duration(seconds: 1));
      await controller.onBarcodeDetected(barcode);
      clockNow = clockNow.add(const Duration(seconds: 1));
      await controller.onBarcodeDetected(barcode);

      await insertLot(id: 'p2', name: 'A second lot');
      clockNow = clockNow.add(const Duration(seconds: 1, milliseconds: 1));
      await controller.onBarcodeDetected(barcode);

      expect(controller.state.candidates, hasLength(2));
    });

    test('a different barcode is never debounced', () async {
      await insertLot(id: 'p1');
      await insertLot(id: 'p2', name: 'Other', barcodeValue: otherBarcode);

      await controller.onBarcodeDetected(barcode);
      expect(controller.state.candidates.single.id, 'p1');

      await controller.onBarcodeDetected(otherBarcode);
      expect(controller.state.candidates.single.id, 'p2');
    });
  });

  group('FEFO', () {
    test('candidates are ordered soonest expiry first, undated last', () async {
      await insertLot(id: 'undated', name: 'Undated');
      await insertLot(
        id: 'far',
        name: 'Far',
        expiryDate: DateTime(2026, 12, 31),
      );
      await insertLot(
        id: 'soon',
        name: 'Soon',
        expiryDate: DateTime(2026, 8, 20),
      );
      await insertLot(
        id: 'expired',
        name: 'Expired',
        expiryDate: DateTime(2026, 8, 1),
      );

      await controller.onBarcodeDetected(barcode);

      expect(controller.state.candidates.map((i) => i.id).toList(), [
        'expired',
        'soon',
        'far',
        'undated',
      ]);
      expect(controller.state.fefoLot?.id, 'expired');
    });

    test('TOGLI consumes the FEFO lot, not the undated one', () async {
      await insertLot(id: 'undated', name: 'Undated', quantity: 5);
      await insertLot(
        id: 'soon',
        name: 'Soon',
        quantity: 5,
        expiryDate: DateTime(2026, 8, 20),
      );

      await controller.onBarcodeDetected(barcode);
      await controller.removeOne();

      expect((await productItems.findById('soon'))!.quantity, 4);
      expect((await productItems.findById('undated'))!.quantity, 5);
    });

    test('with only undated lots, TOGLI still picks one (the first)', () async {
      await insertLot(id: 'a', name: 'A', quantity: 2);
      await insertLot(id: 'b', name: 'B', quantity: 2);

      await controller.onBarcodeDetected(barcode);
      final fefoId = controller.state.fefoLot!.id;
      await controller.removeOne();

      expect((await productItems.findById(fefoId))!.quantity, 1);
    });
  });

  group('choosing: an already-known barcode', () {
    test(
      'the header count is the total across lots, not the lot count',
      () async {
        await insertLot(id: 'a', name: 'Yogurt', quantity: 3);
        await insertLot(id: 'b', name: 'Yogurt', quantity: 2);

        await controller.onBarcodeDetected(barcode);

        expect(controller.state.step, ScanStep.choosing);
        expect(controller.state.totalQuantity, 5);
        expect(controller.state.candidates, hasLength(2));
      },
    );

    test('AGGIUNGI creates a new lot, cloning name/category/location/unit '
        'from the existing one but not its expiry date', () async {
      await insertLot(
        id: 'a',
        name: 'Whole milk',
        categoryId: 'cat_dairy',
        locationId: 'loc_pantry',
        expiryDate: DateTime(2026, 9, 1),
      );

      await controller.onBarcodeDetected(barcode);
      final created = await controller.addOne();

      expect(created, isNotNull);
      expect(created!.id, isNot('a'));
      expect(created.name, 'Whole milk');
      expect(created.categoryId, 'cat_dairy');
      expect(created.locationId, 'loc_pantry');
      expect(created.unit, 'pcs');
      expect(created.barcode, barcode);
      // A new purchase has an expiry date of its own, still unknown.
      expect(created.expiryDate, isNull);
      expect(await productItems.findByBarcode(barcode), hasLength(2));
    });

    test('AGGIUNGI pressed again while the focus is the same increments that '
        'lot instead of creating another', () async {
      await insertLot(id: 'a', name: 'Whole milk');

      await controller.onBarcodeDetected(barcode);
      final first = await controller.addOne();
      final second = await controller.addOne();
      final third = await controller.addOne();

      expect(second!.id, first!.id);
      expect(third!.id, first.id);
      expect(third.quantity, 3);
      // Still exactly two lots: the original plus the one this session made.
      expect(await productItems.findByBarcode(barcode), hasLength(2));
    });

    test('re-scanning the same barcode after the window drops the focus, so '
        'the next AGGIUNGI is a new purchase again', () async {
      await insertLot(id: 'a', name: 'Whole milk');

      await controller.onBarcodeDetected(barcode);
      final first = await controller.addOne();

      clockNow = clockNow.add(const Duration(seconds: 4));
      await controller.onBarcodeDetected(barcode);
      expect(controller.state.hasFocus, isFalse);

      final second = await controller.addOne();

      expect(second!.id, isNot(first!.id));
      expect(await productItems.findByBarcode(barcode), hasLength(3));
    });

    test('focusing an existing lot does not make AGGIUNGI increment it: that '
        'lot is a previous purchase with its own date', () async {
      await insertLot(id: 'a', name: 'Whole milk', quantity: 4);

      await controller.onBarcodeDetected(barcode);
      await controller.focusOnExisting(controller.state.candidates.single);
      final created = await controller.addOne();

      expect(created!.id, isNot('a'));
      expect((await productItems.findById('a'))!.quantity, 4);
    });

    test('AGGIUNGI uses the stepper amount', () async {
      await insertLot(id: 'a', name: 'Whole milk');
      await controller.onBarcodeDetected(barcode);
      controller.setQuantity(4);

      final created = await controller.addOne();

      expect(created!.quantity, 4);
    });
  });

  group('TOGLI', () {
    test('is clamped to the FEFO lot\'s own quantity, so one press touches '
        'exactly one lot', () async {
      await insertLot(
        id: 'soon',
        name: 'Yogurt',
        quantity: 2,
        expiryDate: DateTime(2026, 8, 20),
      );
      await insertLot(
        id: 'later',
        name: 'Yogurt',
        quantity: 5,
        expiryDate: DateTime(2026, 9, 20),
      );

      await controller.onBarcodeDetected(barcode);
      controller.setQuantity(10);
      expect(controller.state.consumableQuantity, 2);

      final outcome = await controller.removeOne();

      expect(outcome, isNotNull);
      expect(outcome!.wasRemoved, isTrue);
      expect(await productItems.findById('soon'), isNull);
      // The second lot is untouched: no press ever spans two lots.
      expect((await productItems.findById('later'))!.quantity, 5);
    });

    test(
      'a partial consumption keeps the lot and records the pre-quantity',
      () async {
        await insertLot(id: 'a', name: 'Yogurt', quantity: 5);
        await controller.onBarcodeDetected(barcode);
        controller.setQuantity(2);

        final outcome = await controller.removeOne();

        expect(outcome!.wasRemoved, isFalse);
        expect(outcome.after!.quantity, 3);
        expect(
          controller.state.lastCommit!.kind,
          ScanCommitKind.consumedPartially,
        );
        expect(controller.state.lastCommit!.previousQuantity, 5);
      },
    );

    test(
      'with nothing to consume it is a no-op, never a "consume everything"',
      () async {
        await controller.onBarcodeDetected(otherBarcode);
        // Unknown barcode with no OFF match: nothing in `candidates`.
        expect(controller.state.fefoLot, isNull);
        expect(controller.state.consumableQuantity, 0);

        expect(await controller.removeOne(), isNull);
      },
    );
  });

  group('unknown barcode', () {
    test(
      'a complete OFF lookup auto-adds with zero taps and lands in focused',
      () async {
        offClient.productToReturn = const OffProduct(
          barcode: barcode,
          name: 'Greek yogurt',
          brand: 'Acme',
          categoriesTags: ['en:dairies'],
        );
        controller.categoryIdForOffTag = (tag) =>
            tag == 'en:dairies' ? 'cat_dairy' : null;
        controller.defaultLocationIdForCategory = (id) =>
            id == 'cat_dairy' ? 'loc_fridge' : null;

        await controller.onBarcodeDetected(barcode);

        expect(controller.state.step, ScanStep.focused);
        final created = controller.state.focus!.item;
        expect(created.name, 'Greek yogurt');
        expect(created.brand, 'Acme');
        expect(created.categoryId, 'cat_dairy');
        expect(created.locationId, 'loc_fridge');
        expect(await productItems.findByBarcode(barcode), hasLength(1));
        expect(controller.state.lastCommit!.kind, ScanCommitKind.added);
      },
    );

    test('an unmapped OFF category falls back to `other` and to the session '
        'location, which starts at the fridge', () async {
      offClient.productToReturn = const OffProduct(
        barcode: barcode,
        name: 'Mystery paste',
        categoriesTags: ['en:something-we-do-not-map'],
      );
      controller.categoryIdForOffTag = (_) => null;
      controller.defaultLocationIdForCategory = (_) => null;

      await controller.onBarcodeDetected(barcode);

      final created = controller.state.focus!.item;
      expect(created.categoryId, BuiltInCategoryIds.other);
      expect(created.locationId, BuiltInLocationIds.fridge);
    });

    test('the session location follows the last lot filed, so a second '
        '`other` product lands where the previous one did', () async {
      await insertLot(
        id: 'a',
        name: 'Pasta',
        locationId: 'loc_pantry',
        barcodeValue: otherBarcode,
      );
      await controller.onBarcodeDetected(otherBarcode);
      await controller.focusOnExisting(controller.state.candidates.single);
      expect(controller.sessionLocationId, 'loc_pantry');

      offClient.productToReturn = const OffProduct(
        barcode: barcode,
        name: 'Mystery paste',
      );
      controller.defaultLocationIdForCategory = (_) => null;
      await controller.onBarcodeDetected(barcode);

      expect(controller.state.focus!.item.locationId, 'loc_pantry');
    });

    test('an OFF lookup that fails leaves needsInfo, since add() requires a '
        'non-empty name', () async {
      offClient.failureToReturn = const Failure(
        'not found',
        cause: OffFailureReason.notFound,
      );

      await controller.onBarcodeDetected(barcode);

      expect(controller.state.step, ScanStep.needsInfo);
      expect(controller.state.lookupNotice, ScanLookupNotice.notFound);
      expect(controller.state.draftCategoryId, BuiltInCategoryIds.other);
      expect(controller.state.draftLocationId, BuiltInLocationIds.fridge);
      expect(await productItems.findByBarcode(barcode), isEmpty);
    });

    test('an OFF hit with a blank name also stops at needsInfo rather than '
        'inserting an unnamed lot', () async {
      offClient.productToReturn = const OffProduct(
        barcode: barcode,
        name: '  ',
      );

      await controller.onBarcodeDetected(barcode);

      expect(controller.state.step, ScanStep.needsInfo);
      expect(await productItems.findByBarcode(barcode), isEmpty);
    });

    test(
      'commitDraft creates the lot once the one missing field is filled',
      () async {
        offClient.failureToReturn = const Failure(
          'not found',
          cause: OffFailureReason.notFound,
        );
        await controller.onBarcodeDetected(barcode);

        controller.updateDraftName('Home-made jam');
        final created = await controller.commitDraft();

        expect(created, isNotNull);
        expect(created!.name, 'Home-made jam');
        expect(created.barcode, barcode);
        expect(controller.state.step, ScanStep.focused);
        expect(controller.state.focus!.createdInSession, isTrue);
      },
    );

    test('commitDraft with a still-empty name surfaces the validation error '
        'instead of inserting', () async {
      offClient.failureToReturn = const Failure(
        'not found',
        cause: OffFailureReason.notFound,
      );
      await controller.onBarcodeDetected(barcode);

      final created = await controller.commitDraft();

      expect(created, isNull);
      expect(controller.state.errorMessage, isNotNull);
      expect(await productItems.findByBarcode(barcode), isEmpty);
    });

    test('a pending date is carried into the drafted lot', () async {
      offClient.failureToReturn = const Failure(
        'not found',
        cause: OffFailureReason.notFound,
      );
      await controller.onBarcodeDetected(barcode);
      await controller.onDateRecognized(DateTime(2027, 2, 28));

      controller.updateDraftName('Home-made jam');
      final created = await controller.commitDraft();

      expect(created!.expiryDate, DateTime(2027, 2, 28));
      expect(controller.state.pendingDate, isNull);
    });
  });

  group('undo', () {
    test('undoes an auto-add by removing the lot it created', () async {
      offClient.productToReturn = const OffProduct(
        barcode: barcode,
        name: 'Greek yogurt',
      );
      await controller.onBarcodeDetected(barcode);
      final createdId = controller.state.focus!.item.id;

      expect(await controller.undoLastCommit(), isTrue);

      expect(await productItems.findById(createdId), isNull);
      expect(controller.state.lastCommit, isNull);
    });

    test('a run of AGGIUNGI presses coalesces into one commit reading the '
        'whole amount', () async {
      await insertLot(id: 'a', name: 'Whole milk');
      await controller.onBarcodeDetected(barcode);

      final created = await controller.addOne();
      await controller.addOne();
      await controller.addOne();

      expect((await productItems.findById(created!.id))!.quantity, 3);
      expect(controller.state.lastCommit!.amount, 3);
      expect(controller.state.lastCommit!.item.id, created.id);
    });

    test(
      'undoing a run that began by creating the lot removes the lot, '
      'rather than leaving a one-unit remnant from its first press',
      () async {
        await insertLot(id: 'a', name: 'Whole milk');
        await controller.onBarcodeDetected(barcode);

        final created = await controller.addOne();
        await controller.addOne();
        await controller.addOne();
        expect(controller.state.lastCommit!.kind, ScanCommitKind.added);

        expect(await controller.undoLastCommit(), isTrue);

        // The whole run is undone: the lot the first press created is gone, not
        // parked at the quantity that press left it with.
        expect(await productItems.findById(created!.id), isNull);
        expect((await productItems.findById('a'))!.quantity, 1);
      },
    );

    test('AGGIUNGI never increments a lot this session did not create, so an '
        'increment run always has a creation at its head', () async {
      await insertLot(id: 'a', name: 'Whole milk', quantity: 2);
      await controller.onBarcodeDetected(barcode);
      await controller.focusOnExisting(controller.state.candidates.single);

      // The focus is a previous purchase: the press creates a separate lot
      // rather than growing it. This is what guarantees that every
      // `increased` commit is preceded by an `added` one on the same lot —
      // the invariant `_coalesce` relies on to know a run's undo must remove
      // the lot rather than resize it.
      await controller.addOne();
      expect(controller.state.lastCommit!.kind, ScanCommitKind.added);
      expect((await productItems.findById('a'))!.quantity, 2);

      await controller.addOne();
      expect(
        controller.state.lastCommit!.kind,
        ScanCommitKind.added,
        reason: 'the run still undoes by removing the lot it created',
      );
      expect(controller.state.lastCommit!.amount, 2);
    });

    test('undoes a partial consumption by restoring the quantity (ADR-09 '
        'branch: after != null)', () async {
      await insertLot(id: 'a', name: 'Yogurt', quantity: 5);
      await controller.onBarcodeDetected(barcode);
      controller.setQuantity(2);
      await controller.removeOne();
      expect((await productItems.findById('a'))!.quantity, 3);

      expect(await controller.undoLastCommit(), isTrue);

      expect((await productItems.findById('a'))!.quantity, 5);
    });

    test('undoes a full consumption by restoring the tombstone (ADR-09 '
        'branch: after == null)', () async {
      await insertLot(id: 'a', name: 'Yogurt', quantity: 2);
      await controller.onBarcodeDetected(barcode);
      controller.setQuantity(2);
      final outcome = await controller.removeOne();
      expect(outcome!.wasRemoved, isTrue);
      expect(await productItems.findById('a'), isNull);
      expect(controller.state.lastCommit!.kind, ScanCommitKind.consumedFully);

      expect(await controller.undoLastCommit(), isTrue);

      final restored = await productItems.findById('a');
      expect(restored, isNotNull);
      expect(restored!.quantity, 2);
      expect(restored.deletedAt, isNull);
    });

    test('is not applicable twice: the commit is cleared either way', () async {
      await insertLot(id: 'a', name: 'Yogurt', quantity: 2);
      await controller.onBarcodeDetected(barcode);
      final created = await controller.addOne();
      await controller.undoLastCommit();

      expect(controller.state.lastCommit, isNull);
      expect(await controller.undoLastCommit(), isFalse);
      // The lot the first undo removed stays removed; a second undo cannot
      // reach past it to delete something else.
      expect(await productItems.findById(created!.id), isNull);
      expect((await productItems.findById('a'))!.quantity, 2);
    });

    test('refreshes the candidate list from the database afterwards', () async {
      await insertLot(id: 'a', name: 'Yogurt', quantity: 2);
      await controller.onBarcodeDetected(barcode);
      await controller.addOne();
      expect(controller.state.candidates, hasLength(2));

      await controller.undoLastCommit();

      expect(controller.state.candidates, hasLength(1));
      expect(controller.state.candidates.single.id, 'a');
      expect(controller.state.hasFocus, isFalse);
    });
  });

  group('lifecycle', () {
    test('subscribes to the scanner and routes detections through the '
        'debounce', () async {
      final scanner = FakeBarcodeScanner();
      final scanned = buildController(scanner: scanner);
      addTearDown(scanned.dispose);
      await insertLot(id: 'p1');

      scanner.emit(barcode);
      await pumpEventQueue();

      expect(scanned.state.barcode, barcode);
      expect(scanned.state.candidates, hasLength(1));
    });

    test('dispose cancels the subscription, so a later detection cannot call '
        'into a disposed controller', () async {
      final scanner = FakeBarcodeScanner();
      final scanned = buildController(scanner: scanner);
      await insertLot(id: 'p1');

      scanned.dispose();
      scanner.emit(barcode);
      await pumpEventQueue();

      // Reaching a disposed ChangeNotifier would throw from `notifyListeners`;
      // the state also stays untouched, proving the handler never ran.
      expect(scanned.state.barcode, isNull);
      expect(scanned.state.step, ScanStep.hunting);
    });
  });

  group('concurrency', () {
    test('a slow lookup for an abandoned barcode cannot overwrite the newer '
        'one', () async {
      await insertLot(id: 'p1', name: 'First');
      await insertLot(id: 'p2', name: 'Second', barcodeValue: otherBarcode);

      final first = controller.onBarcodeDetected(barcode);
      final second = controller.onBarcodeDetected(otherBarcode);
      await Future.wait([first, second]);

      expect(controller.state.barcode, otherBarcode);
      expect(controller.state.candidates.single.id, 'p2');
    });

    test('a second AGGIUNGI while the first is still in flight is dropped, '
        'so a double tap commits once', () async {
      await insertLot(id: 'a', name: 'Whole milk');
      await controller.onBarcodeDetected(barcode);

      final first = controller.addOne();
      final second = controller.addOne();
      final results = await Future.wait([first, second]);

      expect(results.where((r) => r != null), hasLength(1));
      expect(await productItems.findByBarcode(barcode), hasLength(2));
    });
  });

  group('stepper', () {
    test('never goes below 1: a verb that moves zero units is no action', () {
      controller.setQuantity(5);
      controller.decrementQuantity();
      expect(controller.state.quantity, 4);

      controller.setQuantity(1);
      controller.decrementQuantity();
      expect(controller.state.quantity, 1);

      controller.setQuantity(0);
      expect(controller.state.quantity, 1);
    });

    test('resets to 1 on a new barcode', () async {
      await insertLot(id: 'p1');
      await controller.onBarcodeDetected(barcode);
      controller.setQuantity(7);

      await insertLot(id: 'p2', barcodeValue: otherBarcode);
      await controller.onBarcodeDetected(otherBarcode);

      expect(controller.state.quantity, 1);
    });
  });

  group('date confirmation', () {
    Future<void> focusOnP1() async {
      await insertLot(id: 'p1');
      await controller.onBarcodeDetected(barcode);
      await controller.focusOnExisting(controller.state.candidates.single);
    }

    test('is set on a successful write, for that lot and date', () async {
      await focusOnP1();
      expect(controller.state.lastDateConfirmation, isNull);

      await controller.onDateRecognized(DateTime(2026, 12, 1));

      final confirmation = controller.state.lastDateConfirmation;
      expect(confirmation, isNotNull);
      expect(confirmation!.itemId, 'p1');
      expect(confirmation.date, DateTime(2026, 12, 1));
    });

    test('the serial increases even when the same date is set twice', () async {
      await focusOnP1();

      await controller.onDateRecognized(DateTime(2026, 12, 1));
      final first = controller.state.lastDateConfirmation!.serial;
      await controller.onDateRecognized(DateTime(2026, 12, 1));

      expect(controller.state.lastDateConfirmation!.serial, greaterThan(first));
    });

    test('is not set when the write fails', () async {
      await focusOnP1();
      await inventoryActions.remove('p1', now: clockNow);

      await controller.onDateRecognized(DateTime(2026, 12, 1));

      expect(controller.state.errorMessage, isNotNull);
      expect(controller.state.lastDateConfirmation, isNull);
    });

    test('is not set when a newer barcode made the write stale', () async {
      await focusOnP1();
      // An unknown barcode that stops at needsInfo, so nothing re-drains the
      // date left pending by the stale write.
      offClient.failureToReturn = const Failure(
        'not found',
        cause: OffFailureReason.notFound,
      );

      final pending = controller.onDateRecognized(DateTime(2026, 12, 1));
      await controller.onBarcodeDetected(otherBarcode);
      await pending;

      expect(controller.state.lastDateConfirmation, isNull);
      expect(controller.state.isSaving, isFalse);
    });

    test('is cleared when the focus moves to another lot', () async {
      await focusOnP1();
      await insertLot(id: 'p2', barcodeValue: barcode);
      await controller.onDateRecognized(DateTime(2026, 12, 1));
      expect(controller.state.lastDateConfirmation, isNotNull);

      final other = (await productItems.findById('p2'))!;
      await controller.focusOnExisting(other);

      expect(controller.state.lastDateConfirmation, isNull);
    });

    test('is cleared on a new barcode and on reset', () async {
      await focusOnP1();
      await controller.onDateRecognized(DateTime(2026, 12, 1));
      await controller.onBarcodeDetected(otherBarcode);
      expect(controller.state.lastDateConfirmation, isNull);

      await controller.focusOnExisting((await productItems.findById('p1'))!);
      await controller.onDateRecognized(DateTime(2026, 12, 2));
      expect(controller.state.lastDateConfirmation, isNotNull);
      controller.reset();
      expect(controller.state.lastDateConfirmation, isNull);
    });
  });

  group('parser reuse', () {
    test('the granularity of a month-only date reaches the state', () async {
      textRecognition.textToReturn = 'TMC 05/2027';

      await controller.recognizeExpiryDate('/tmp/e.jpg', now: clockNow);

      expect(controller.state.pendingDate, DateTime(2027, 5, 31));
      expect(
        controller.state.pendingDateGranularity,
        ExpiryDateGranularity.month,
      );
    });
  });

  // A date entered *for* a focused lot belongs to that lot: it may be written
  // there, retried there, or dropped, but never land on another lot. Only a
  // date entered with no focus at all floats to the first focus that follows
  // (ADR-10). These tests hold a write open with a gate so the next event
  // (a new barcode, another lot picked) lands exactly inside the window in
  // which it is in flight — the window the misattribution lived in.
  group('pending date binding', () {
    late _GatedInventoryActions gatedActions;
    late _GatedProductItems gatedItems;
    final date = DateTime(2026, 12, 1);

    setUp(() {
      controller.dispose();
      gatedItems = _GatedProductItems(db);
      productItems = gatedItems;
      gatedActions = _GatedInventoryActions(gatedItems);
      inventoryActions = gatedActions;
      controller = buildController();
    });

    Future<void> focusOn(String id) async {
      await controller.onBarcodeDetected(barcode);
      await controller.focusOnExisting(
        controller.state.candidates.singleWhere((item) => item.id == id),
      );
    }

    test('a write made stale by a new barcode does not leave its date behind '
        'for the new barcode\'s lots', () async {
      await insertLot(id: 'p1');
      await insertLot(id: 'p2', barcodeValue: otherBarcode);
      await focusOn('p1');

      final writeGate = gatedActions.holdSetExpiryFor('p1');
      final write = controller.onDateRecognized(date);
      final findGate = gatedItems.holdFindByBarcodeFor(otherBarcode);
      final scan = controller.onBarcodeDetected(otherBarcode);

      // The write on p1 completes first, already stale...
      writeGate.complete();
      await write;
      // ...and only then do the new barcode's lots resolve.
      findGate.complete();
      await scan;

      expect((await productItems.findById('p1'))!.expiryDate, date);
      expect((await productItems.findById('p2'))!.expiryDate, isNull);
      expect(controller.state.step, ScanStep.choosing);
      expect(controller.state.focus, isNull);
      expect(controller.state.pendingDate, isNull);
      expect(controller.state.isSaving, isFalse);
    });

    test('a new barcode resolving while the write is still in flight does not '
        'pick the date up either', () async {
      await insertLot(id: 'p1');
      await insertLot(id: 'p2', barcodeValue: otherBarcode);
      await focusOn('p1');

      final writeGate = gatedActions.holdSetExpiryFor('p1');
      final write = controller.onDateRecognized(date);
      await controller.onBarcodeDetected(otherBarcode);
      writeGate.complete();
      await write;

      expect((await productItems.findById('p1'))!.expiryDate, date);
      expect((await productItems.findById('p2'))!.expiryDate, isNull);
      expect(controller.state.focus, isNull);
      expect(controller.state.pendingDate, isNull);
    });

    test('nor does the lot an unknown barcode auto-adds meanwhile', () async {
      await insertLot(id: 'p1');
      await focusOn('p1');
      offClient.productToReturn = const OffProduct(
        barcode: otherBarcode,
        name: 'Greek yogurt',
      );

      final writeGate = gatedActions.holdSetExpiryFor('p1');
      final write = controller.onDateRecognized(date);
      await controller.onBarcodeDetected(otherBarcode);
      writeGate.complete();
      await write;

      final created = controller.state.focus!.item;
      expect(created.barcode, otherBarcode);
      expect(created.expiryDate, isNull);
      expect((await productItems.findById('p1'))!.expiryDate, date);
    });

    test(
      'picking another lot of the same product while the write is in '
      'flight neither moves the date there nor drags the focus back',
      () async {
        await insertLot(id: 'p1');
        await insertLot(id: 'p2');
        await focusOn('p1');

        final writeGate = gatedActions.holdSetExpiryFor('p1');
        final write = controller.onDateRecognized(date);
        final p2 = (await productItems.findById('p2'))!;
        await controller.focusOnExisting(p2);
        writeGate.complete();
        await write;

        expect((await productItems.findById('p1'))!.expiryDate, date);
        expect((await productItems.findById('p2'))!.expiryDate, isNull);
        expect(controller.state.focus?.item.id, 'p2');
        expect(controller.state.pendingDate, isNull);
      },
    );

    test('a failed write keeps the date for a retry on the same lot only: a '
        'different lot picked next does not receive it', () async {
      await insertLot(id: 'p1');
      await insertLot(id: 'p2');
      await focusOn('p1');

      gatedActions.failSetExpiryFor('p1');
      await controller.onDateRecognized(date);
      expect(controller.state.errorMessage, isNotNull);
      expect(controller.state.pendingDate, date);

      await controller.focusOnExisting((await productItems.findById('p2'))!);

      expect((await productItems.findById('p2'))!.expiryDate, isNull);
      expect(controller.state.pendingDate, isNull);
    });

    test('a failed write is retried by picking the same lot again', () async {
      await insertLot(id: 'p1');
      await focusOn('p1');

      gatedActions.failSetExpiryFor('p1');
      await controller.onDateRecognized(date);
      gatedActions.failSetExpiryFor(null);

      await controller.focusOnExisting((await productItems.findById('p1'))!);

      expect((await productItems.findById('p1'))!.expiryDate, date);
      expect(controller.state.pendingDate, isNull);
      expect(controller.state.lastDateConfirmation?.itemId, 'p1');
    });

    test('a failed write is not carried to the next barcode\'s lot', () async {
      await insertLot(id: 'p1');
      await insertLot(id: 'p2', barcodeValue: otherBarcode);
      await focusOn('p1');

      gatedActions.failSetExpiryFor('p1');
      await controller.onDateRecognized(date);
      await controller.onBarcodeDetected(otherBarcode);

      expect(controller.state.focus, isNull);
      expect(controller.state.pendingDate, isNull);
      expect((await productItems.findById('p2'))!.expiryDate, isNull);
    });

    test('a failed write is not copied into the new lot AGGIUNGI creates: the '
        'new purchase has a date of its own', () async {
      await insertLot(id: 'p1');
      await focusOn('p1');

      gatedActions.failSetExpiryFor('p1');
      await controller.onDateRecognized(date);
      final created = await controller.addOne();

      expect(created, isNotNull);
      expect(created!.expiryDate, isNull);
    });

    test('a focus-less date whose write on the first focus fails stays with '
        'that lot: it does not float on to the next product', () async {
      await insertLot(id: 'p1');
      await insertLot(id: 'p2', barcodeValue: otherBarcode);
      gatedActions.failSetExpiryFor('p1');

      await controller.onDateRecognized(date);
      await controller.onBarcodeDetected(barcode);
      expect(controller.state.focus?.item.id, 'p1');
      expect(controller.state.errorMessage, isNotNull);

      await controller.onBarcodeDetected(otherBarcode);

      expect((await productItems.findById('p2'))!.expiryDate, isNull);
      expect(controller.state.pendingDate, isNull);
    });

    test('ADR-10 regression: a focus-less date entered while an older write is '
        'still in flight is applied to the first focus that follows, and '
        'the stale write does not clear it', () async {
      await insertLot(id: 'p1');
      await insertLot(id: 'p2', barcodeValue: otherBarcode);
      await focusOn('p1');
      final later = DateTime(2027, 2, 14);

      final writeGate = gatedActions.holdSetExpiryFor('p1');
      final write = controller.onDateRecognized(date);
      final findGate = gatedItems.holdFindByBarcodeFor(otherBarcode);
      final scan = controller.onBarcodeDetected(otherBarcode);

      // No focus while the new barcode resolves: this date floats.
      await controller.onDateRecognized(later);
      expect(controller.state.pendingDate, later);

      writeGate.complete();
      await write;
      expect(controller.state.pendingDate, later);

      findGate.complete();
      await scan;

      expect((await productItems.findById('p1'))!.expiryDate, date);
      expect((await productItems.findById('p2'))!.expiryDate, later);
      expect(controller.state.focus?.item.id, 'p2');
      expect(controller.state.pendingDate, isNull);
    });

    test('a date entered for a lot that lost the focus while the user was '
        'typing it is written onto that lot, not left floating for the next '
        'one', () async {
      await insertLot(id: 'p1');
      await insertLot(id: 'p2', barcodeValue: otherBarcode);
      await focusOn('p1');

      // The dialog was opened on p1; another package passed in front of the
      // camera before the user confirmed it.
      await controller.onBarcodeDetected(otherBarcode);
      expect(controller.state.focus, isNull);
      await controller.onDateRecognized(date, forItemId: 'p1');

      expect((await productItems.findById('p1'))!.expiryDate, date);
      expect(controller.state.pendingDate, isNull);
      await controller.focusOnExisting((await productItems.findById('p2'))!);
      expect((await productItems.findById('p2'))!.expiryDate, isNull);
    });

    test('the same package re-accepted after the debounce window while the '
        'date was being typed: the date stays on its lot, and AGGIUNGI '
        'does not copy it into a new one', () async {
      await insertLot(id: 'p1');
      await focusOn('p1');

      clockNow = clockNow.add(const Duration(seconds: 4));
      await controller.onBarcodeDetected(barcode);
      expect(controller.state.focus, isNull);
      await controller.onDateRecognized(date, forItemId: 'p1');
      final created = await controller.addOne();

      expect((await productItems.findById('p1'))!.expiryDate, date);
      expect(created!.expiryDate, isNull);
    });

    test(
      'an OCR result is bound to the lot in focus when the photo was '
      'handed over, even if a barcode moves the focus while recognizing',
      () async {
        await insertLot(id: 'p1');
        await insertLot(id: 'p2', barcodeValue: otherBarcode);
        await focusOn('p1');
        textRecognition.textToReturn = 'SCAD 01/12/2026';

        final ocr = controller.recognizeExpiryDate('/tmp/e.jpg', now: clockNow);
        final scan = controller.onBarcodeDetected(otherBarcode);
        await Future.wait([ocr, scan]);

        expect((await productItems.findById('p1'))!.expiryDate, date);
        expect((await productItems.findById('p2'))!.expiryDate, isNull);
        expect(controller.state.pendingDate, isNull);
      },
    );

    test('ADR-10 regression: a focus-less date still lands on the lot an '
        'unknown barcode auto-adds next', () async {
      offClient.productToReturn = const OffProduct(
        barcode: barcode,
        name: 'Greek yogurt',
      );

      await controller.onDateRecognized(date);
      await controller.onBarcodeDetected(barcode);

      expect(controller.state.focus!.item.expiryDate, date);
      expect(controller.state.pendingDate, isNull);
    });
  });
}

/// [InventoryActions] whose `setExpiry` can be held open or made to fail for
/// a given lot, so a test can place another event inside the window in which
/// a date write is in flight. Every other call goes straight through.
class _GatedInventoryActions extends InventoryActions {
  _GatedInventoryActions(super.repository);

  final Map<String, Completer<void>> _gates = {};
  String? _failingId;

  /// Holds the next `setExpiry` on [id] until the returned completer
  /// completes.
  Completer<void> holdSetExpiryFor(String id) => _gates[id] = Completer<void>();

  /// Makes every `setExpiry` on [id] fail without writing; `null` stops it.
  void failSetExpiryFor(String? id) => _failingId = id;

  @override
  Future<Result<ProductItem>> setExpiry(
    String id,
    DateTime? expiryDate, {
    DateTime? now,
  }) async {
    final gate = _gates.remove(id);
    if (gate != null) {
      await gate.future;
    }
    if (id == _failingId) {
      return Result.failure(Failure('setExpiry on $id failed.'));
    }
    return super.setExpiry(id, expiryDate, now: now);
  }
}

/// A real repository whose `findByBarcode` can be held open for a given
/// barcode, so a test can decide which of two in-flight operations resolves
/// first instead of relying on the database's scheduling.
class _GatedProductItems extends ProductItemsRepositoryImpl {
  _GatedProductItems(AppDatabase db)
    : super(db.productItemsDao, deviceId: 'test-device');

  final Map<String, Completer<void>> _gates = {};

  /// Holds the next `findByBarcode` for [barcode] until the returned
  /// completer completes.
  Completer<void> holdFindByBarcodeFor(String barcode) =>
      _gates[barcode] = Completer<void>();

  @override
  Future<List<ProductItem>> findByBarcode(String barcode) async {
    final gate = _gates.remove(barcode);
    if (gate != null) {
      await gate.future;
    }
    return super.findByBarcode(barcode);
  }
}
