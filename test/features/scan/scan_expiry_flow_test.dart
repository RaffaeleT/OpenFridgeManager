import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/core/result.dart';
import 'package:open_fridge_manager/core/router/scan_mode.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/db/database_providers.dart';
import 'package:open_fridge_manager/data/ocr/fake_text_recognition_service.dart';
import 'package:open_fridge_manager/features/scan/camera/fake_barcode_scanner.dart';
import 'package:open_fridge_manager/features/scan/scan_expiry_providers.dart';
import 'package:open_fridge_manager/features/scan/scan_page.dart';
import 'package:open_fridge_manager/features/scan/scan_providers.dart';
import 'package:open_fridge_manager/features/scan/widgets/scan_expiry_body.dart';
import 'package:open_fridge_manager/l10n/generated/app_localizations.dart';

import '../test_database_helper.dart';

/// Pumps the full [ScanPage] shell in [ScanMode.expiry], used by tests that
/// only exercise barcode -> product resolution (no OCR capture): the shell's
/// [ScanExpiryBody] instance always uses [ScanExpiryBody.defaultCapturePhoto]
/// (see that class's doc comment for why a real still-image capture is a
/// pending, escalated seam), so these tests never reach the OCR step.
Future<FakeBarcodeScanner> _pumpScanPage(
  WidgetTester tester, {
  required AppDatabase db,
  required FakeTextRecognitionService textRecognition,
}) async {
  final scanner = FakeBarcodeScanner();
  final navigatorKey = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWith((ref) => db),
        barcodeScannerProvider.overrideWith((ref) => scanner),
        textRecognitionServiceProvider.overrideWith((ref) => textRecognition),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: Center(child: Text('home'))),
      ),
    ),
  );
  navigatorKey.currentState!.push(
    MaterialPageRoute(
      builder: (context) => const ScanPage(mode: ScanMode.expiry),
    ),
  );
  await tester.pumpAndSettle();
  return scanner;
}

/// Pumps [ScanExpiryBody] directly with [capturePhoto] injected, so tests can
/// exercise the OCR -> parse -> prefill path without a real camera capture
/// (see [ScanExpiryBody]'s doc comment: this is exactly the seam it exposes
/// for that purpose).
Future<FakeBarcodeScanner> _pumpScanExpiryBody(
  WidgetTester tester, {
  required AppDatabase db,
  required FakeTextRecognitionService textRecognition,
  required Future<String?> Function() capturePhoto,
}) async {
  final scanner = FakeBarcodeScanner();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWith((ref) => db),
        textRecognitionServiceProvider.overrideWith((ref) => textRecognition),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ScanExpiryBody(scanner: scanner, capturePhoto: capturePhoto),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return scanner;
}

Future<void> _insertProduct(
  AppDatabase db, {
  required String id,
  required String barcode,
  String name = 'Yogurt',
  String locationId = 'loc_fridge',
}) async {
  final now = DateTime(2026, 8, 13, 12);
  await db
      .into(db.productItems)
      .insert(
        ProductItemsCompanion.insert(
          id: id,
          name: name,
          categoryId: 'cat_dairy',
          locationId: locationId,
          barcode: drift.Value(barcode),
          addedAt: now,
          updatedAt: now,
          sourceDeviceId: 'test-device',
        ),
      );
}

void main() {
  group('ScanPage expiry flow (barcode resolution)', () {
    testWidgets('0 matches shows a product-not-found notice', (tester) async {
      final db = openTestDatabase();
      addTearDown(db.close);
      final textRecognition = FakeTextRecognitionService();
      final scanner = await _pumpScanPage(
        tester,
        db: db,
        textRecognition: textRecognition,
      );

      scanner.emit('0000000000001');
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('scan_expiry_product_notice')),
        findsOneWidget,
      );
      expect(find.textContaining('not in your inventory'), findsOneWidget);
    });

    testWidgets('more than one match shows an ambiguous-product notice', (
      tester,
    ) async {
      final db = openTestDatabase();
      addTearDown(db.close);
      const barcode = '1111111111111';
      await _insertProduct(db, id: 'p1', barcode: barcode, name: 'Milk A');
      await _insertProduct(db, id: 'p2', barcode: barcode, name: 'Milk B');
      final textRecognition = FakeTextRecognitionService();
      final scanner = await _pumpScanPage(
        tester,
        db: db,
        textRecognition: textRecognition,
      );

      scanner.emit(barcode);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('scan_expiry_product_notice')),
        findsOneWidget,
      );
      expect(find.textContaining('More than one product'), findsOneWidget);
    });

    testWidgets(
      'a single match resolves to the product and shows the capture button',
      (tester) async {
        final db = openTestDatabase();
        addTearDown(db.close);
        const barcode = '2222222222222';
        await _insertProduct(
          db,
          id: 'p1',
          barcode: barcode,
          name: 'Whole milk',
        );
        final textRecognition = FakeTextRecognitionService();
        final scanner = await _pumpScanPage(
          tester,
          db: db,
          textRecognition: textRecognition,
        );

        scanner.emit(barcode);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('scan_expiry_product_name')),
          findsOneWidget,
        );
        expect(find.text('Whole milk'), findsOneWidget);
        expect(
          find.byKey(const Key('scan_expiry_capture_button')),
          findsOneWidget,
        );
      },
    );

    testWidgets('the default capture placeholder never crashes and leaves the '
        'datepicker empty, without ever calling OCR', (tester) async {
      final db = openTestDatabase();
      addTearDown(db.close);
      const barcode = '3333333333333';
      await _insertProduct(db, id: 'p1', barcode: barcode, name: 'Yogurt');
      final textRecognition = FakeTextRecognitionService();
      final scanner = await _pumpScanPage(
        tester,
        db: db,
        textRecognition: textRecognition,
      );

      scanner.emit(barcode);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('scan_expiry_capture_button')));
      await tester.pumpAndSettle();

      expect(textRecognition.recognizedPaths, isEmpty);
      expect(find.byKey(const Key('scan_expiry_no_date_notice')), findsNothing);
      expect(
        find.byKey(const Key('scan_expiry_capture_failed_notice')),
        findsNothing,
      );
      final dateText = tester
          .widget<Text>(find.byKey(const Key('scan_expiry_date_text')))
          .data;
      expect(dateText, contains('Not set'));
    });
  });

  group('ScanExpiryBody OCR capture', () {
    testWidgets(
      'a recognizable date prefills the datepicker with the recognized date',
      (tester) async {
        final db = openTestDatabase();
        addTearDown(db.close);
        const barcode = '4444444444444';
        await _insertProduct(
          db,
          id: 'p1',
          barcode: barcode,
          name: 'Cheddar cheese',
        );
        final textRecognition = FakeTextRecognitionService()
          ..textToReturn = 'EXP 25/03/2026';
        final scanner = await _pumpScanExpiryBody(
          tester,
          db: db,
          textRecognition: textRecognition,
          capturePhoto: () async => '/tmp/expiry.jpg',
        );

        scanner.emit(barcode);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('scan_expiry_capture_button')));
        await tester.pumpAndSettle();

        expect(textRecognition.recognizedPaths, ['/tmp/expiry.jpg']);
        expect(
          find.byKey(const Key('scan_expiry_no_date_notice')),
          findsNothing,
        );
        final dateText = tester
            .widget<Text>(find.byKey(const Key('scan_expiry_date_text')))
            .data;
        expect(dateText, contains('Mar 25, 2026'));
      },
    );

    testWidgets(
      'OCR text with no recognizable date leaves the datepicker empty and '
      'shows a localized message, without crashing',
      (tester) async {
        final db = openTestDatabase();
        addTearDown(db.close);
        const barcode = '5555555555555';
        await _insertProduct(db, id: 'p1', barcode: barcode, name: 'Butter');
        final textRecognition = FakeTextRecognitionService()
          ..textToReturn = 'Ingredients: milk, salt.';
        final scanner = await _pumpScanExpiryBody(
          tester,
          db: db,
          textRecognition: textRecognition,
          capturePhoto: () async => '/tmp/expiry.jpg',
        );

        scanner.emit(barcode);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('scan_expiry_capture_button')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('scan_expiry_no_date_notice')),
          findsOneWidget,
        );
        final dateText = tester
            .widget<Text>(find.byKey(const Key('scan_expiry_date_text')))
            .data;
        expect(dateText, contains('Not set'));
      },
    );

    testWidgets(
      'a capture failure shows a localized message without crashing',
      (tester) async {
        final db = openTestDatabase();
        addTearDown(db.close);
        const barcode = '6666666666666';
        await _insertProduct(db, id: 'p1', barcode: barcode, name: 'Eggs');
        final textRecognition = FakeTextRecognitionService()
          ..failureToReturn = const Failure('recognizer error');
        final scanner = await _pumpScanExpiryBody(
          tester,
          db: db,
          textRecognition: textRecognition,
          capturePhoto: () async => '/tmp/expiry.jpg',
        );

        scanner.emit(barcode);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('scan_expiry_capture_button')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('scan_expiry_capture_failed_notice')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'the user can correct/confirm a recognized date via the datepicker '
      'and save it via InventoryActions.setExpiry',
      (tester) async {
        final db = openTestDatabase();
        addTearDown(db.close);
        const barcode = '7777777777777';
        await _insertProduct(
          db,
          id: 'p1',
          barcode: barcode,
          name: 'Cheddar cheese',
        );
        final textRecognition = FakeTextRecognitionService()
          ..textToReturn = 'EXP 25/03/2026';
        final scanner = await _pumpScanExpiryBody(
          tester,
          db: db,
          textRecognition: textRecognition,
          capturePhoto: () async => '/tmp/expiry.jpg',
        );

        scanner.emit(barcode);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('scan_expiry_capture_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('scan_expiry_save_button')));
        await tester.pumpAndSettle();

        final row = await (db.select(
          db.productItems,
        )..where((t) => t.id.equals('p1'))).getSingle();
        expect(row.expiryDate, DateTime(2026, 3, 25));
      },
    );
  });

  group('ScanPage expiry flow (manual digit-only date entry)', () {
    testWidgets(
      'typing 8 digits in the type-date dialog sets and saves the date',
      (tester) async {
        final db = openTestDatabase();
        addTearDown(db.close);
        const barcode = '8888888888888';
        await _insertProduct(db, id: 'p1', barcode: barcode, name: 'Butter');
        final scanner = await _pumpScanExpiryBody(
          tester,
          db: db,
          textRecognition: FakeTextRecognitionService(),
          capturePhoto: () async => null,
        );

        scanner.emit(barcode);
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('scan_expiry_type_date_button')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('manual_date_field')),
          '17012028',
        );
        await tester.tap(find.byKey(const Key('manual_date_confirm')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('scan_expiry_save_button')));
        await tester.pumpAndSettle();

        final row = await (db.select(
          db.productItems,
        )..where((t) => t.id.equals('p1'))).getSingle();
        expect(row.expiryDate, DateTime(2028, 1, 17));
      },
    );

    // One test per ordering: each needs its own pumped widget tree and
    // database, so looping inside a single testWidgets would pump a second
    // tree over the first.
    for (final entry in const {
      'US (MMDDYYYY)': '01172028',
      'ISO (YYYYMMDD)': '20280117',
    }.entries) {
      testWidgets(
        'the ${entry.key} ordering resolves to the same date as the EU one',
        (tester) async {
          final db = openTestDatabase();
          addTearDown(db.close);
          const barcode = '9999999999999';
          await _insertProduct(db, id: 'p1', barcode: barcode, name: 'Butter');
          final scanner = await _pumpScanExpiryBody(
            tester,
            db: db,
            textRecognition: FakeTextRecognitionService(),
            capturePhoto: () async => null,
          );

          scanner.emit(barcode);
          await tester.pumpAndSettle();

          await tester.tap(
            find.byKey(const Key('scan_expiry_type_date_button')),
          );
          await tester.pumpAndSettle();
          await tester.enterText(
            find.byKey(const Key('manual_date_field')),
            entry.value,
          );
          await tester.tap(find.byKey(const Key('manual_date_confirm')));
          await tester.pumpAndSettle();

          await tester.tap(find.byKey(const Key('scan_expiry_save_button')));
          await tester.pumpAndSettle();

          final row = await (db.select(
            db.productItems,
          )..where((t) => t.id.equals('p1'))).getSingle();
          expect(row.expiryDate, DateTime(2028, 1, 17));
        },
      );
    }

    testWidgets(
      'the calendar picker button is still present next to the type-date one',
      (tester) async {
        final db = openTestDatabase();
        addTearDown(db.close);
        const barcode = '1212121212121';
        await _insertProduct(db, id: 'p1', barcode: barcode, name: 'Butter');
        final scanner = await _pumpScanExpiryBody(
          tester,
          db: db,
          textRecognition: FakeTextRecognitionService(),
          capturePhoto: () async => null,
        );

        scanner.emit(barcode);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('scan_expiry_pick_date_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('scan_expiry_type_date_button')),
          findsOneWidget,
        );
        // The OCR capture affordance is unchanged by this addition.
        expect(
          find.byKey(const Key('scan_expiry_capture_button')),
          findsOneWidget,
        );
      },
    );
  });
}
