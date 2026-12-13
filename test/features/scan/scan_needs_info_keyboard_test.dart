import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/core/result.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/db/database_providers.dart';
import 'package:open_fridge_manager/data/off/off_failure_reason.dart';
import 'package:open_fridge_manager/data/off/off_providers.dart';
import 'package:open_fridge_manager/features/scan/camera/fake_barcode_scanner.dart';
import 'package:open_fridge_manager/features/scan/scan_page.dart';
import 'package:open_fridge_manager/features/scan/scan_providers.dart';
import 'package:open_fridge_manager/features/scan/scan_session_state.dart';
import 'package:open_fridge_manager/features/scan/widgets/scan_camera_preview.dart';
import 'package:open_fridge_manager/features/scan/widgets/scan_camera_section.dart';
import 'package:open_fridge_manager/l10n/generated/app_localizations.dart';

import '../../off/fake_off_client.dart';

/// Opens an in-memory [AppDatabase] that closes its drift query streams
/// synchronously (see `test/settings/settings_page_test.dart` for why this is
/// needed: without it, drift delays tearing a stream down by one event-loop
/// turn, which trips `flutter_test`'s "a timer is still pending" leak check).
AppDatabase _openScanTestDatabase() => AppDatabase.forTesting(
  DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
);

Future<FakeBarcodeScanner> _pumpScanPage(
  WidgetTester tester, {
  required FakeOffClient offClient,
  ScanIntent intent = ScanIntent.add,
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
        home: const Scaffold(body: Center(child: Text('home'))),
      ),
    ),
  );
  navigatorKey.currentState!.push(
    MaterialPageRoute(builder: (context) => ScanPage(intent: intent)),
  );
  await tester.pumpAndSettle();
  return scanner;
}

void _useSmallScreenWithKeyboard(WidgetTester tester, {bool keyboard = true}) {
  const dpr = 2.0;
  tester.view.devicePixelRatio = dpr;
  tester.view.physicalSize = const Size(360 * dpr, 640 * dpr);
  tester.view.viewInsets = FakeViewPadding(bottom: keyboard ? 300 * dpr : 0);
}

Future<void> _openNeedsInfo(WidgetTester tester) async {
  final scanner = await _pumpScanPage(
    tester,
    offClient: FakeOffClient()
      ..failureToReturn = const Failure(
        'not found',
        cause: OffFailureReason.notFound,
      ),
  );
  scanner.emit('0000000000000');
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('scan_needs_info_name')), findsOneWidget);
}

void main() {
  group('needsInfo with the soft keyboard up (small screen)', () {
    for (final expanded in [false, true]) {
      testWidgets('no overflow and AGGIUNGI reachable and tappable '
          '(Dettagli expanded: $expanded)', (tester) async {
        addTearDown(tester.view.reset);
        _useSmallScreenWithKeyboard(tester);
        await _openNeedsInfo(tester);

        await tester.enterText(
          find.byKey(const Key('scan_needs_info_name')),
          'Home-made jam',
        );
        if (expanded) {
          await tester.tap(find.byKey(const Key('scan_details_link')));
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('scan_product_card')), findsOneWidget);
        }
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final commit = find.byKey(const Key('scan_needs_info_commit'));
        await tester.ensureVisible(commit);
        await tester.pumpAndSettle();
        await tester.tap(commit);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final title = tester.widget<Text>(
          find.byKey(const Key('scan_focused_title')),
        );
        expect(title.data, contains('Home-made jam'));
      });
    }

    testWidgets('submitting the name from the keyboard commits it', (
      tester,
    ) async {
      addTearDown(tester.view.reset);
      _useSmallScreenWithKeyboard(tester);
      await _openNeedsInfo(tester);

      await tester.enterText(
        find.byKey(const Key('scan_needs_info_name')),
        'Jam',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('scan_focused_title')), findsOneWidget);
    });

    testWidgets('submitting an empty name does not commit', (tester) async {
      addTearDown(tester.view.reset);
      _useSmallScreenWithKeyboard(tester);
      await _openNeedsInfo(tester);

      await tester.showKeyboard(find.byKey(const Key('scan_needs_info_name')));
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('scan_focused_title')), findsNothing);
      expect(find.byKey(const Key('scan_needs_info_name')), findsOneWidget);
    });
  });

  group('ScanCameraSection and the keyboard', () {
    testWidgets('collapses while the keyboard is up even when expanded by '
        'the user, and follows the user choice again afterwards', (
      tester,
    ) async {
      addTearDown(tester.view.reset);
      _useSmallScreenWithKeyboard(tester, keyboard: false);
      await _openNeedsInfo(tester);
      // The needsInfo autofocus may have requested the keyboard; the fake
      // view insets are what drives the layout here.
      await tester.tap(find.byKey(const Key('scan_camera_toggle_button')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'A');
      expect(
        tester.getSize(find.byType(ScanCameraPreview)).height,
        greaterThan(ScanCameraSection.collapsedHeight),
      );

      tester.view.viewInsets = const FakeViewPadding(bottom: 600);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'B');
      expect(
        tester.getSize(find.byType(ScanCameraPreview)).height,
        ScanCameraSection.collapsedHeight,
      );

      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byType(ScanCameraPreview)).height,
        greaterThan(ScanCameraSection.collapsedHeight),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
