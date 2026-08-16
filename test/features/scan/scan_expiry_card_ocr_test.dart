import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/ocr/fake_text_recognition_service.dart';
import 'package:open_fridge_manager/data/off/off_lookup_service.dart';
import 'package:open_fridge_manager/data/repositories/off_product_cache_repository_impl.dart';
import 'package:open_fridge_manager/data/repositories/product_items_repository_impl.dart';
import 'package:open_fridge_manager/domain/services/inventory_actions.dart';
import 'package:open_fridge_manager/features/scan/scan_add_controller.dart';
import 'package:open_fridge_manager/features/scan/widgets/scan_expiry_card.dart';
import 'package:open_fridge_manager/l10n/generated/app_localizations.dart';

import '../../db/test_database.dart';
import '../../off/fake_off_client.dart';

/// Pumps a bare [ScanExpiryCard] (no [ScanPage]/product-card scaffolding
/// around it) driven by [controller], with [capturePhoto] injected directly
/// — the seam this widget already exposes for exactly this purpose. Mirrors
/// `scan_expiry_flow_test.dart`'s `_pumpScanExpiryBody` pattern for the
/// calendar flow's equivalent widget.
Future<void> _pumpCard(
  WidgetTester tester, {
  required ScanAddController controller,
  required Future<String?> Function() capturePhoto,
}) async {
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
            capturePhoto: capturePhoto,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  late AppDatabase db;
  late ScanAddController controller;

  setUp(() {
    db = openTestDatabase();
    final lookupService = OffLookupService(
      FakeOffClient(),
      OffProductCacheRepositoryImpl(db.offProductCacheDao),
    );
    final inventoryActions = InventoryActions(
      ProductItemsRepositoryImpl(db.productItemsDao, deviceId: 'test-device'),
    );
    controller = ScanAddController(
      lookupService: lookupService,
      inventoryActions: inventoryActions,
      textRecognitionService: FakeTextRecognitionService(),
    );
  });
  tearDown(() => db.close());

  testWidgets(
    'tapping the capture button calls capturePhoto then recognizeExpiryDate '
    'and prefills the date text',
    (tester) async {
      final textRecognition = FakeTextRecognitionService()
        ..textToReturn = 'EXP 25/03/2026';
      controller = ScanAddController(
        lookupService: OffLookupService(
          FakeOffClient(),
          OffProductCacheRepositoryImpl(db.offProductCacheDao),
        ),
        inventoryActions: InventoryActions(
          ProductItemsRepositoryImpl(
            db.productItemsDao,
            deviceId: 'test-device',
          ),
        ),
        textRecognitionService: textRecognition,
      );
      var capturePhotoCallCount = 0;
      await _pumpCard(
        tester,
        controller: controller,
        capturePhoto: () async {
          capturePhotoCallCount++;
          return '/tmp/expiry.jpg';
        },
      );

      await tester.tap(find.byKey(const Key('scan_expiry_capture_button')));
      await tester.pumpAndSettle();

      expect(capturePhotoCallCount, 1);
      expect(textRecognition.recognizedPaths, ['/tmp/expiry.jpg']);
      final dateText = tester
          .widget<Text>(find.byKey(const Key('scan_expiry_date_text')))
          .data;
      expect(dateText, contains('Mar 25, 2026'));
    },
  );

  testWidgets(
    'a capturePhoto that returns null does not call recognizeExpiryDate',
    (tester) async {
      final textRecognition = FakeTextRecognitionService();
      controller = ScanAddController(
        lookupService: OffLookupService(
          FakeOffClient(),
          OffProductCacheRepositoryImpl(db.offProductCacheDao),
        ),
        inventoryActions: InventoryActions(
          ProductItemsRepositoryImpl(
            db.productItemsDao,
            deviceId: 'test-device',
          ),
        ),
        textRecognitionService: textRecognition,
      );
      await _pumpCard(
        tester,
        controller: controller,
        capturePhoto: () async => null,
      );

      await tester.tap(find.byKey(const Key('scan_expiry_capture_button')));
      await tester.pumpAndSettle();

      expect(textRecognition.recognizedPaths, isEmpty);
      expect(
        find.byKey(const Key('scan_expiry_no_date_notice')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('scan_expiry_capture_failed_notice')),
        findsNothing,
      );
    },
  );
}
