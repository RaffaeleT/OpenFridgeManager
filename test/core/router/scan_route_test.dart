import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:open_fridge_manager/app.dart';
import 'package:open_fridge_manager/data/db/database_providers.dart';

import '../../db/test_database.dart';

Future<GoRouter> _pumpAppAndGetRouter(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [databaseProvider.overrideWith((ref) => openTestDatabase())],
      child: const OpenFridgeManagerApp(),
    ),
  );
  await tester.pumpAndSettle();
  return GoRouter.of(tester.element(find.byType(Scaffold).first));
}

void main() {
  testWidgets('/scan?mode=add shows the add mode', (tester) async {
    final router = await _pumpAppAndGetRouter(tester);

    router.push('/scan?mode=add');
    await tester.pumpAndSettle();

    expect(find.text('Scan: add'), findsOneWidget);
  });

  testWidgets('/scan?mode=expiry shows the expiry mode', (tester) async {
    final router = await _pumpAppAndGetRouter(tester);

    router.push('/scan?mode=expiry');
    await tester.pumpAndSettle();

    expect(find.text('Scan: expiry'), findsOneWidget);
  });

  testWidgets('/scan?mode=remove shows the remove mode', (tester) async {
    final router = await _pumpAppAndGetRouter(tester);

    router.push('/scan?mode=remove');
    await tester.pumpAndSettle();

    expect(find.text('Scan: remove'), findsOneWidget);
  });

  testWidgets('/scan with an invalid mode falls back instead of crashing', (
    tester,
  ) async {
    final router = await _pumpAppAndGetRouter(tester);

    router.push('/scan?mode=not-a-real-mode');
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Scan: add'), findsOneWidget);
  });

  testWidgets('/scan without a mode falls back instead of crashing', (
    tester,
  ) async {
    final router = await _pumpAppAndGetRouter(tester);

    router.push('/scan');
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Scan: add'), findsOneWidget);
  });
}
