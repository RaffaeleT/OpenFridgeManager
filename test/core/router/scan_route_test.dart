import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:open_fridge_manager/app.dart';
import 'package:open_fridge_manager/data/db/database_providers.dart';
import 'package:open_fridge_manager/data/off/off_providers.dart';
import 'package:open_fridge_manager/features/scan/camera/fake_barcode_scanner.dart';
import 'package:open_fridge_manager/features/scan/scan_page.dart';
import 'package:open_fridge_manager/features/scan/scan_providers.dart';
import 'package:open_fridge_manager/features/scan/scan_session_state.dart';

import '../../features/test_database_helper.dart';
import '../../off/fake_off_client.dart';

Future<GoRouter> _pumpAppAndGetRouter(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWith((ref) => openTestDatabase()),
        offClientProvider.overrideWith((ref) => FakeOffClient()),
        barcodeScannerProvider.overrideWith((ref) => FakeBarcodeScanner()),
      ],
      child: const OpenFridgeManagerApp(),
    ),
  );
  await tester.pumpAndSettle();
  return GoRouter.of(tester.element(find.byType(Scaffold).first));
}

void main() {
  // These tests exercise the `/scan` route itself (intent parsing/fallback
  // via the router), not the ScanPage UI for each intent — that belongs to
  // `test/features/scan/scan_session_controller_test.dart` and the widget
  // tests for the mode-less panel.

  testWidgets('/scan?intent=add resolves ScanIntent.add', (tester) async {
    final router = await _pumpAppAndGetRouter(tester);

    router.push('/scan?intent=add');
    await tester.pumpAndSettle();

    final page = tester.widget<ScanPage>(find.byType(ScanPage));
    expect(page.intent, ScanIntent.add);
    expect(tester.takeException(), isNull);
  });

  testWidgets('/scan?intent=remove resolves ScanIntent.remove', (
    tester,
  ) async {
    final router = await _pumpAppAndGetRouter(tester);

    router.push('/scan?intent=remove');
    await tester.pumpAndSettle();

    final page = tester.widget<ScanPage>(find.byType(ScanPage));
    expect(page.intent, ScanIntent.remove);
    expect(tester.takeException(), isNull);
  });

  testWidgets('/scan with an invalid intent falls back instead of crashing', (
    tester,
  ) async {
    final router = await _pumpAppAndGetRouter(tester);

    router.push('/scan?intent=not-a-real-intent');
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final page = tester.widget<ScanPage>(find.byType(ScanPage));
    expect(page.intent, ScanIntent.add);
  });

  testWidgets('/scan without an intent falls back instead of crashing', (
    tester,
  ) async {
    final router = await _pumpAppAndGetRouter(tester);

    router.push('/scan');
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final page = tester.widget<ScanPage>(find.byType(ScanPage));
    expect(page.intent, ScanIntent.add);
  });
}
