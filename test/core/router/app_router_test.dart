import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/app.dart';
import 'package:open_fridge_manager/core/router/scan_mode.dart';
import 'package:open_fridge_manager/data/db/database_providers.dart';

import '../../features/test_database_helper.dart';

/// Pumps the full app (router + shell) with an isolated in-memory database,
/// so these widget tests never touch a real database file.
Future<void> _pumpApp(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [databaseProvider.overrideWith((ref) => openTestDatabase())],
      child: const OpenFridgeManagerApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// Tears down the pumped widget tree explicitly, from within the test body.
///
/// The Settings page's DB-backed `StreamBuilder`s (T10) schedule a
/// zero-duration timer when they unsubscribe (drift's `StreamQueryStore`
/// close). If that unmount only happens as part of the *framework's own*
/// teardown after the test body returns, the timer fires too late for
/// `flutter_test`'s "no pending timers" invariant. Replacing the tree with an
/// empty one here, before the test ends, unmounts everything (and lets that
/// timer fire) while still inside the test's own pumped scope.
Future<void> _disposeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(Duration.zero);
}

void main() {
  group('ScanMode.parse', () {
    test('parses known values', () {
      expect(ScanMode.parse('add'), ScanMode.add);
      expect(ScanMode.parse('expiry'), ScanMode.expiry);
      expect(ScanMode.parse('remove'), ScanMode.remove);
    });

    test('falls back to add for null', () {
      expect(ScanMode.parse(null), ScanMode.fallback);
      expect(ScanMode.fallback, ScanMode.add);
    });

    test('falls back to add for an unrecognized value instead of crashing', () {
      expect(ScanMode.parse('not-a-real-mode'), ScanMode.fallback);
      expect(ScanMode.parse(''), ScanMode.fallback);
    });
  });

  group('AppShell navigation', () {
    testWidgets('shows the Home branch by default', (tester) async {
      await _pumpApp(tester);

      expect(find.text('Home'), findsWidgets);
      expect(find.byType(NavigationRail), findsOneWidget);
    });

    testWidgets('switches to the Overview branch', (tester) async {
      await _pumpApp(tester);

      await tester.tap(find.text('Overview'));
      await tester.pumpAndSettle();

      expect(find.text('Overview'), findsWidgets);
    });

    testWidgets('switches to the Inventory branch', (tester) async {
      await _pumpApp(tester);

      await tester.tap(find.text('Inventory'));
      await tester.pumpAndSettle();

      expect(find.text('Inventory'), findsWidgets);
    });

    testWidgets('switches to the Settings branch', (tester) async {
      await _pumpApp(tester);

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();

      expect(find.text('Settings'), findsWidgets);

      await _disposeApp(tester);
    });

    testWidgets('the FAB stack (3 FABs) is present on every branch', (
      tester,
    ) async {
      await _pumpApp(tester);

      Future<void> expectThreeFabs() async {
        expect(find.byType(FloatingActionButton), findsNWidgets(3));
      }

      await expectThreeFabs();

      for (final label in ['Overview', 'Inventory', 'Settings', 'Home']) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        await expectThreeFabs();
      }

      await _disposeApp(tester);
    });

    testWidgets(
      'branch navigation state is preserved when switching away and back',
      (tester) async {
        await _pumpApp(tester);

        // Home is the initial branch; switch to Inventory then back to Home.
        await tester.tap(find.text('Inventory'));
        await tester.pumpAndSettle();
        expect(find.text('Inventory'), findsWidgets);

        await tester.tap(find.text('Home'));
        await tester.pumpAndSettle();
        expect(find.text('Home'), findsWidgets);
      },
    );
  });
}
