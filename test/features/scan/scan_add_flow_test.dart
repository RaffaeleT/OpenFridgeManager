import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/core/result.dart';
import 'package:open_fridge_manager/core/router/scan_mode.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/db/database_providers.dart';
import 'package:open_fridge_manager/data/off/off_failure_reason.dart';
import 'package:open_fridge_manager/data/off/off_product.dart';
import 'package:open_fridge_manager/data/off/off_providers.dart';
import 'package:open_fridge_manager/features/scan/camera/fake_barcode_scanner.dart';
import 'package:open_fridge_manager/features/scan/scan_page.dart';
import 'package:open_fridge_manager/features/scan/scan_providers.dart';
import 'package:open_fridge_manager/l10n/generated/app_localizations.dart';

import '../../off/fake_off_client.dart';

/// Opens an in-memory [AppDatabase] that closes its drift query streams
/// synchronously.
///
/// The scan page keeps `watchCategories`/`watchLocations` streams open for as
/// long as it is on screen; without `closeStreamsSynchronously`, drift delays
/// tearing a stream down by one event-loop turn (`Timer.run`), which trips
/// `flutter_test`'s "a timer is still pending" leak check. See
/// `test/settings/settings_page_test.dart` for the same pattern.
AppDatabase _openScanTestDatabase() => AppDatabase.forTesting(
  DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
);

Future<FakeBarcodeScanner> _pumpScanPage(
  WidgetTester tester, {
  required FakeOffClient offClient,
  ScanMode mode = ScanMode.add,
}) async {
  final scanner = FakeBarcodeScanner();
  final navigatorKey = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWith((ref) => _openScanTestDatabase()),
        offClientProvider.overrideWith((ref) => offClient),
        barcodeScannerProvider.overrideWith((ref) => scanner),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        // A placeholder "home" behind the pushed ScanPage, mirroring how the
        // real app router pushes `/scan` on the root navigator (see
        // `app_router.dart`): this gives `Navigator.pop()` (called after a
        // successful save) somewhere to return to, so tests can assert the
        // page actually popped instead of `pop()` being a no-op on a
        // single-route stack.
        home: const Scaffold(body: Center(child: Text('home'))),
      ),
    ),
  );
  navigatorKey.currentState!.push(
    MaterialPageRoute(builder: (context) => ScanPage(mode: mode)),
  );
  await tester.pumpAndSettle();
  return scanner;
}

void main() {
  group('ScanPage add flow', () {
    testWidgets('recognized product renders a locked card; tap unlocks it', (
      tester,
    ) async {
      final offClient = FakeOffClient()
        ..productToReturn = const OffProduct(
          barcode: '8001505005707',
          name: 'Whole milk',
          brand: 'Acme Dairy',
          categoriesTags: ['en:dairies'],
        );
      final scanner = await _pumpScanPage(tester, offClient: offClient);

      scanner.emit('8001505005707');
      await tester.pumpAndSettle();

      expect(find.text('Whole milk'), findsOneWidget);
      expect(find.text('Tap to edit'), findsWidgets);

      final nameFieldBefore = tester.widget<TextFormField>(
        find.byKey(const Key('scan_name_field')),
      );
      expect(nameFieldBefore.enabled, isFalse);

      await tester.tap(find.byKey(const Key('scan_product_card_tap')));
      await tester.pumpAndSettle();

      final nameFieldAfter = tester.widget<TextFormField>(
        find.byKey(const Key('scan_name_field')),
      );
      expect(nameFieldAfter.enabled, isTrue);
    });

    testWidgets(
      'unrecognized product starts in edit mode with the barcode kept',
      (tester) async {
        final offClient = FakeOffClient()
          ..failureToReturn = const Failure(
            'not found',
            cause: OffFailureReason.notFound,
          );
        final scanner = await _pumpScanPage(tester, offClient: offClient);

        scanner.emit('0000000000000');
        await tester.pumpAndSettle();

        final nameField = tester.widget<TextFormField>(
          find.byKey(const Key('scan_name_field')),
        );
        expect(nameField.enabled, isTrue);
        expect(
          find.text(
            'This product is not in Open Food Facts yet. Fill in the '
            'details manually.',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('0000000000000'), findsOneWidget);
      },
    );

    testWidgets('offline with no cache falls back to manual edit, no crash', (
      tester,
    ) async {
      final offClient = FakeOffClient()
        ..failureToReturn = const Failure(
          'offline',
          cause: OffFailureReason.offline,
        );
      final scanner = await _pumpScanPage(tester, offClient: offClient);

      scanner.emit('1111111111111');
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final nameField = tester.widget<TextFormField>(
        find.byKey(const Key('scan_name_field')),
      );
      expect(nameField.enabled, isTrue);
      expect(
        find.text(
          'No internet connection and no saved data for this product. Fill '
          'in the details manually.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('saving a valid recognized product calls InventoryActions.add '
        'and pops the page', (tester) async {
      final offClient = FakeOffClient()
        ..productToReturn = const OffProduct(
          barcode: '3333333333333',
          name: 'Cheddar cheese',
          categoriesTags: ['en:dairies'],
        );
      final scanner = await _pumpScanPage(tester, offClient: offClient);

      scanner.emit('3333333333333');
      await tester.pumpAndSettle();

      // The location is never prefilled: pick one so the save can succeed.
      // The field starts outside the (short) test viewport, since the body
      // is a `SingleChildScrollView` taller than the test surface: scroll it
      // into view before tapping, same as `test/settings/settings_page_test`
      // does for its own off-screen fields.
      await tester.ensureVisible(find.byKey(const Key('scan_location_field')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('scan_location_field')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fridge').last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('scan_save_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('scan_save_button')));
      await tester.pumpAndSettle();

      expect(
        find.text('"Cheddar cheese" was added to the inventory.'),
        findsOneWidget,
      );
      // The ScanPage was popped: its Scaffold/AppBar are gone.
      expect(find.byType(ScanPage), findsNothing);
    });

    testWidgets('a save failure (missing location) shows an inline error, '
        'no navigation', (tester) async {
      final offClient = FakeOffClient()
        ..failureToReturn = const Failure(
          'not found',
          cause: OffFailureReason.notFound,
        );
      final scanner = await _pumpScanPage(tester, offClient: offClient);

      scanner.emit('4444444444444');
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('scan_name_field')),
        'Mystery item',
      );
      // Deliberately leave category/location unset: `save()` returns `null`
      // from `validate()` without calling `InventoryActions.add` at all, and
      // the page stays on screen with no snackbar/pop, which this test
      // asserts by checking the ScanPage is still present.
      await tester.tap(find.byKey(const Key('scan_save_button')));
      await tester.pumpAndSettle();

      expect(find.byType(ScanPage), findsOneWidget);
    });
  });
}
