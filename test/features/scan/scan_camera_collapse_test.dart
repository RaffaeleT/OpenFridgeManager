import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/db/database_providers.dart';
import 'package:open_fridge_manager/data/off/off_product.dart';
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

void main() {
  group(
    'ScanCameraSection collapse/expand (mode-less scan screen, ADR-10)',
    () {
      testWidgets(
        'before any scan, the camera fills half the body and the toggle is '
        'absent',
        (tester) async {
          final offClient = FakeOffClient();
          await _pumpScanPage(tester, offClient: offClient);

          final bodyHeight = tester.getSize(find.byType(Scaffold)).height;
          final previewHeight = tester
              .getSize(find.byType(ScanCameraPreview))
              .height;

          // Reproduces today's 50/50 split: well above the collapsed strip
          // height, and roughly half of the whole screen (the body sits below
          // the AppBar, so it is somewhat less than exactly half of the
          // Scaffold's own height).
          expect(previewHeight, greaterThan(ScanCameraSection.collapsedHeight));
          expect(previewHeight, greaterThan(bodyHeight / 4));
          expect(
            find.byKey(const Key('scan_camera_toggle_button')),
            findsNothing,
          );
          expect(find.byKey(const Key('scan_focus_rectangle')), findsOneWidget);
        },
      );

      testWidgets(
        'after a barcode is read, the camera collapses to the strip height '
        'with no overflow, the toggle appears and the focus rectangle is '
        'gone',
        (tester) async {
          final offClient = FakeOffClient()
            ..productToReturn = const OffProduct(
              barcode: '8001505005707',
              name: 'Whole milk',
            );
          final scanner = await _pumpScanPage(tester, offClient: offClient);

          scanner.emit('8001505005707');
          await tester.pumpAndSettle();

          expect(
            tester.getSize(find.byType(ScanCameraPreview)).height,
            ScanCameraSection.collapsedHeight,
          );
          expect(
            find.byKey(const Key('scan_camera_toggle_button')),
            findsOneWidget,
          );
          expect(find.byKey(const Key('scan_focus_rectangle')), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'tapping the toggle button flips between collapsed and expanded '
        '(interruttore behaviour)',
        (tester) async {
          final offClient = FakeOffClient()
            ..productToReturn = const OffProduct(
              barcode: '8001505005707',
              name: 'Whole milk',
            );
          final scanner = await _pumpScanPage(tester, offClient: offClient);

          scanner.emit('8001505005707');
          await tester.pumpAndSettle();
          expect(
            tester.getSize(find.byType(ScanCameraPreview)).height,
            ScanCameraSection.collapsedHeight,
          );

          await tester.tap(find.byKey(const Key('scan_camera_toggle_button')));
          await tester.pumpAndSettle();
          expect(
            tester.getSize(find.byType(ScanCameraPreview)).height,
            greaterThan(ScanCameraSection.collapsedHeight),
          );

          await tester.tap(find.byKey(const Key('scan_camera_toggle_button')));
          await tester.pumpAndSettle();
          expect(
            tester.getSize(find.byType(ScanCameraPreview)).height,
            ScanCameraSection.collapsedHeight,
          );
        },
      );

      testWidgets(
        'tapping the camera strip itself (not the icon) toggles it just like '
        'tapping the icon',
        (tester) async {
          final offClient = FakeOffClient()
            ..productToReturn = const OffProduct(
              barcode: '8001505005707',
              name: 'Whole milk',
            );
          final scanner = await _pumpScanPage(tester, offClient: offClient);

          scanner.emit('8001505005707');
          await tester.pumpAndSettle();
          expect(
            tester.getSize(find.byType(ScanCameraPreview)).height,
            ScanCameraSection.collapsedHeight,
          );

          // Tap the preview itself, away from the toggle icon (which sits
          // pinned to the right edge): the `GestureDetector` wrapping the
          // whole strip is an ancestor of the `Stack`, not overlapped by it,
          // so this must reach the same `onTap` as the icon.
          await tester.tap(find.byType(ScanCameraPreview));
          await tester.pumpAndSettle();
          expect(
            tester.getSize(find.byType(ScanCameraPreview)).height,
            greaterThan(ScanCameraSection.collapsedHeight),
          );
        },
      );
    },
  );
}
