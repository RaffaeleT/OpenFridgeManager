import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/ocr/fake_text_recognition_service.dart';
import 'package:open_fridge_manager/data/off/off_lookup_service.dart';
import 'package:open_fridge_manager/data/off/off_product.dart';
import 'package:open_fridge_manager/data/repositories/off_product_cache_repository_impl.dart';
import 'package:open_fridge_manager/data/repositories/product_items_repository_impl.dart';
import 'package:open_fridge_manager/domain/services/inventory_actions.dart';
import 'package:open_fridge_manager/features/scan/scan_add_controller.dart';
import 'package:open_fridge_manager/features/scan/widgets/scan_expiry_card.dart';
import 'package:open_fridge_manager/l10n/generated/app_localizations.dart';

import '../../db/test_database.dart';
import '../../off/fake_off_client.dart';

/// Covers the "type date" affordance added next to the existing calendar
/// picker at the expiry-date call sites.
///
/// `ScanExpiryCard` is pumped bare (the seam it already exposes, mirroring
/// `scan_expiry_card_ocr_test.dart`); the calendar-FAB flow's equivalent
/// button lives in `_ExpiryDatePicker`, a private widget of
/// `scan_expiry_body.dart`, and is covered through the flow test there.
void main() {
  late AppDatabase db;
  late ScanAddController controller;

  setUp(() {
    db = openTestDatabase();
    controller = ScanAddController(
      lookupService: OffLookupService(
        FakeOffClient(),
        OffProductCacheRepositoryImpl(db.offProductCacheDao),
      ),
      inventoryActions: InventoryActions(
        ProductItemsRepositoryImpl(db.productItemsDao, deviceId: 'test-device'),
      ),
      textRecognitionService: FakeTextRecognitionService(),
    );
  });
  tearDown(() => db.close());

  Future<void> pumpCard(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: AnimatedBuilder(
            animation: controller,
            builder: (context, _) => ScanExpiryCard(
              controller: controller,
              state: controller.state,
              capturePhoto: () async => null,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('ScanExpiryCard: typing 8 digits sets the expiry date', (
    tester,
  ) async {
    await pumpCard(tester);

    await tester.tap(find.byKey(const Key('scan_type_date_button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('manual_date_field')),
      '17012028',
    );
    await tester.tap(find.byKey(const Key('manual_date_confirm')));
    await tester.pumpAndSettle();

    expect(controller.state.expiryDate, DateTime(2028, 1, 17));
    final dateText = tester
        .widget<Text>(find.byKey(const Key('scan_expiry_date_text')))
        .data;
    expect(dateText, contains('Jan 17, 2028'));
  });

  testWidgets('ScanExpiryCard: the US ordering resolves to the same date', (
    tester,
  ) async {
    await pumpCard(tester);

    await tester.tap(find.byKey(const Key('scan_type_date_button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('manual_date_field')),
      '01172028',
    );
    await tester.tap(find.byKey(const Key('manual_date_confirm')));
    await tester.pumpAndSettle();

    expect(controller.state.expiryDate, DateTime(2028, 1, 17));
  });

  testWidgets('ScanExpiryCard: the ISO ordering resolves to the same date', (
    tester,
  ) async {
    await pumpCard(tester);

    await tester.tap(find.byKey(const Key('scan_type_date_button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('manual_date_field')),
      '20280117',
    );
    await tester.tap(find.byKey(const Key('manual_date_confirm')));
    await tester.pumpAndSettle();

    expect(controller.state.expiryDate, DateTime(2028, 1, 17));
  });

  testWidgets('ScanExpiryCard: cancelling leaves the expiry date untouched', (
    tester,
  ) async {
    controller.setExpiryDate(DateTime(2027, 5, 4));
    await pumpCard(tester);

    await tester.tap(find.byKey(const Key('scan_type_date_button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('manual_date_field')),
      '17012028',
    );
    await tester.tap(find.byKey(const Key('manual_date_cancel')));
    await tester.pumpAndSettle();

    expect(controller.state.expiryDate, DateTime(2027, 5, 4));
  });

  testWidgets('ScanExpiryCard: the type-date button is disabled while the '
      'card is locked, like the other date actions', (tester) async {
    // A successful lookup locks the card; the type-date action must follow the
    // same locked/edit contract as "Pick date" rather than bypassing it.
    final offClient = FakeOffClient()
      ..productToReturn = const OffProduct(
        barcode: '8001505005707',
        name: 'Test product',
      );
    controller = ScanAddController(
      lookupService: OffLookupService(
        offClient,
        OffProductCacheRepositoryImpl(db.offProductCacheDao),
      ),
      inventoryActions: InventoryActions(
        ProductItemsRepositoryImpl(db.productItemsDao, deviceId: 'test-device'),
      ),
      textRecognitionService: FakeTextRecognitionService(),
    );
    await controller.onBarcodeDetected('8001505005707');
    await pumpCard(tester);
    expect(controller.state.isLocked, isTrue);

    final typeButton = tester.widget<TextButton>(
      find.byKey(const Key('scan_type_date_button')),
    );
    final pickButton = tester.widget<TextButton>(
      find.byKey(const Key('scan_pick_date_button')),
    );
    expect(typeButton.onPressed, isNull);
    // Same contract as the pre-existing calendar action.
    expect(pickButton.onPressed, isNull);
  });

  testWidgets('ScanExpiryCard: the capture button still works alongside the '
      'new type-date button', (tester) async {
    // Guards against the new button displacing or shadowing the OCR capture
    // affordance when the row was restructured into a Wrap.
    await pumpCard(tester);

    expect(find.byKey(const Key('scan_expiry_capture_button')), findsOneWidget);
    expect(find.byKey(const Key('scan_pick_date_button')), findsOneWidget);
    expect(find.byKey(const Key('scan_type_date_button')), findsOneWidget);
  });
}
