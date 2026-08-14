import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/core/router/scan_mode.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/db/database_providers.dart';
import 'package:open_fridge_manager/features/scan/camera/fake_barcode_scanner.dart';
import 'package:open_fridge_manager/features/scan/scan_page.dart';
import 'package:open_fridge_manager/features/scan/scan_providers.dart';
import 'package:open_fridge_manager/l10n/generated/app_localizations.dart';

import '../test_database_helper.dart';

Future<FakeBarcodeScanner> _pumpScanPage(
  WidgetTester tester, {
  required AppDatabase db,
}) async {
  final scanner = FakeBarcodeScanner();
  final navigatorKey = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWith((ref) => db),
        barcodeScannerProvider.overrideWith((ref) => scanner),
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
      builder: (context) => const ScanPage(mode: ScanMode.remove),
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
  DateTime? expiryDate,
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
          expiryDate: drift.Value(expiryDate),
          addedAt: now,
          updatedAt: now,
          sourceDeviceId: 'test-device',
        ),
      );
}

void main() {
  group('ScanPage remove flow', () {
    testWidgets('0 matches shows a clear no-match message and lets the user '
        'scan again without leaving the page', (tester) async {
      final db = openTestDatabase();
      addTearDown(db.close);
      final scanner = await _pumpScanPage(tester, db: db);

      scanner.emit('0000000000001');
      await tester.pumpAndSettle();

      expect(
        find.text(
          'No product with this barcode was found in your '
          'inventory.',
        ),
        findsOneWidget,
      );
      expect(find.byType(ScanPage), findsOneWidget);

      // The user can scan again without leaving the page.
      await tester.tap(find.byKey(const Key('scan_remove_scan_another')));
      await tester.pumpAndSettle();
      await _insertProduct(db, id: 'p1', barcode: '0000000000001');
      scanner.emit('0000000000001');
      await tester.pumpAndSettle();

      expect(find.text('Remove this product?'), findsOneWidget);
    });

    testWidgets(
      '1 match asks for confirmation showing name/location/expiry before '
      'removing',
      (tester) async {
        final db = openTestDatabase();
        addTearDown(db.close);
        await _insertProduct(
          db,
          id: 'p1',
          barcode: '1111111111111',
          name: 'Whole milk',
          locationId: 'loc_fridge',
          expiryDate: DateTime.now().add(const Duration(days: 3)),
        );
        final scanner = await _pumpScanPage(tester, db: db);

        scanner.emit('1111111111111');
        await tester.pumpAndSettle();

        expect(find.text('Remove this product?'), findsOneWidget);
        expect(find.textContaining('Whole milk'), findsOneWidget);
        expect(find.textContaining('Fridge'), findsOneWidget);
      },
    );

    testWidgets(
      'confirming the removal soft-deletes and shows an Undo snackbar; Undo '
      'restores the item',
      (tester) async {
        final db = openTestDatabase();
        addTearDown(db.close);
        await _insertProduct(
          db,
          id: 'p1',
          barcode: '2222222222222',
          name: 'Cheddar cheese',
        );
        final scanner = await _pumpScanPage(tester, db: db);

        scanner.emit('2222222222222');
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('scan_remove_confirm_button')));
        await tester.pumpAndSettle();

        expect(
          find.text('"Cheddar cheese" was removed from the inventory.'),
          findsOneWidget,
        );
        final removedRow = await (db.select(
          db.productItems,
        )..where((t) => t.id.equals('p1'))).getSingle();
        expect(removedRow.deletedAt, isNotNull);

        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();

        final restoredRow = await (db.select(
          db.productItems,
        )..where((t) => t.id.equals('p1'))).getSingle();
        expect(restoredRow.deletedAt, isNull);
      },
    );

    testWidgets(
      'N matches shows a disambiguation list ordered by nearest expiry '
      'first, no-expiry items last; picking one asks for confirmation',
      (tester) async {
        final db = openTestDatabase();
        addTearDown(db.close);
        const barcode = '3333333333333';
        await _insertProduct(
          db,
          id: 'no_expiry',
          barcode: barcode,
          name: 'No expiry item',
        );
        await _insertProduct(
          db,
          id: 'soon',
          barcode: barcode,
          name: 'Soon to expire',
          expiryDate: DateTime.now().add(const Duration(days: 1)),
        );
        await _insertProduct(
          db,
          id: 'far',
          barcode: barcode,
          name: 'Far from expiring',
          expiryDate: DateTime.now().add(const Duration(days: 60)),
        );
        final scanner = await _pumpScanPage(tester, db: db);

        scanner.emit(barcode);
        await tester.pumpAndSettle();

        expect(find.text('Multiple matches'), findsOneWidget);
        final titleFinder = find.descendant(
          of: find.byKey(const Key('scan_remove_disambiguation_list')),
          matching: find.byType(Text),
        );
        final texts = tester
            .widgetList<Text>(titleFinder)
            .map((t) => t.data)
            .whereType<String>()
            .toList();
        final soonIndex = texts.indexOf('Soon to expire');
        final farIndex = texts.indexOf('Far from expiring');
        final noExpiryIndex = texts.indexOf('No expiry item');
        expect(soonIndex, greaterThanOrEqualTo(0));
        expect(farIndex, greaterThan(soonIndex));
        expect(noExpiryIndex, greaterThan(farIndex));

        await tester.tap(find.text('Soon to expire'));
        await tester.pumpAndSettle();

        expect(find.text('Remove this product?'), findsOneWidget);
        expect(find.textContaining('Soon to expire'), findsOneWidget);
      },
    );

    testWidgets(
      'a barcode read repeatedly in a row while confirming does not open a '
      'second dialog',
      (tester) async {
        final db = openTestDatabase();
        addTearDown(db.close);
        await _insertProduct(
          db,
          id: 'p1',
          barcode: '4444444444444',
          name: 'Whole milk',
        );
        final scanner = await _pumpScanPage(tester, db: db);

        scanner.emit('4444444444444');
        await tester.pumpAndSettle();
        expect(find.text('Remove this product?'), findsOneWidget);

        // Simulate the camera decoding the same barcode again while the
        // confirmation is still on screen.
        scanner.emit('4444444444444');
        await tester.pumpAndSettle();

        expect(find.text('Remove this product?'), findsOneWidget);
        expect(find.byType(AlertDialog), findsNothing);
      },
    );
  });
}
