import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:open_fridge_manager/app.dart';
import 'package:open_fridge_manager/core/router/scan_mode.dart';
import 'package:open_fridge_manager/data/db/database_providers.dart';
import 'package:open_fridge_manager/data/off/off_providers.dart';
import 'package:open_fridge_manager/features/scan/camera/fake_barcode_scanner.dart';
import 'package:open_fridge_manager/features/scan/scan_page.dart';
import 'package:open_fridge_manager/features/scan/scan_providers.dart';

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
  // These tests exercise the `/scan` route itself (mode parsing/fallback via
  // the router), not the ScanPage UI for each mode — that belongs to
  // `test/features/scan/scan_add_flow_test.dart` (add) and is otherwise a
  // T8/T9 placeholder (expiry/remove; see `ScanPage`'s class doc comment).

  testWidgets('/scan?mode=add resolves ScanMode.add', (tester) async {
    final router = await _pumpAppAndGetRouter(tester);

    router.push('/scan?mode=add');
    await tester.pumpAndSettle();

    final page = tester.widget<ScanPage>(find.byType(ScanPage));
    expect(page.mode, ScanMode.add);
    expect(tester.takeException(), isNull);
  });

  testWidgets('/scan?mode=expiry resolves ScanMode.expiry', (tester) async {
    final router = await _pumpAppAndGetRouter(tester);

    router.push('/scan?mode=expiry');
    await tester.pumpAndSettle();

    final page = tester.widget<ScanPage>(find.byType(ScanPage));
    expect(page.mode, ScanMode.expiry);
    expect(tester.takeException(), isNull);
  });

  testWidgets('/scan?mode=remove resolves ScanMode.remove', (tester) async {
    final router = await _pumpAppAndGetRouter(tester);

    router.push('/scan?mode=remove');
    await tester.pumpAndSettle();

    final page = tester.widget<ScanPage>(find.byType(ScanPage));
    expect(page.mode, ScanMode.remove);
    expect(tester.takeException(), isNull);
  });

  testWidgets('/scan with an invalid mode falls back instead of crashing', (
    tester,
  ) async {
    final router = await _pumpAppAndGetRouter(tester);

    router.push('/scan?mode=not-a-real-mode');
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final page = tester.widget<ScanPage>(find.byType(ScanPage));
    expect(page.mode, ScanMode.add);
  });

  testWidgets('/scan without a mode falls back instead of crashing', (
    tester,
  ) async {
    final router = await _pumpAppAndGetRouter(tester);

    router.push('/scan');
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final page = tester.widget<ScanPage>(find.byType(ScanPage));
    expect(page.mode, ScanMode.add);
  });
}
