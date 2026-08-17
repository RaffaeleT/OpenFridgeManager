import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/app.dart';
import 'package:open_fridge_manager/data/db/database_providers.dart';
import 'package:open_fridge_manager/features/scan/scan_session_state.dart';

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
  group('ScanIntent.parse', () {
    test('parses known values', () {
      expect(ScanIntent.parse('add'), ScanIntent.add);
      expect(ScanIntent.parse('remove'), ScanIntent.remove);
    });

    test('falls back to add for null', () {
      expect(ScanIntent.parse(null), ScanIntent.fallback);
      expect(ScanIntent.fallback, ScanIntent.add);
    });

    test('falls back to add for an unrecognized value instead of crashing', () {
      expect(ScanIntent.parse('not-a-real-intent'), ScanIntent.fallback);
      expect(ScanIntent.parse(''), ScanIntent.fallback);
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

    testWidgets(
      'the FAB stack (2 FABs) is present on every branch except Settings, '
      'which hides it entirely (scanning has no meaning there)',
      (tester) async {
        await _pumpApp(tester);

        Future<void> expectTwoFabs() async {
          expect(find.byType(FloatingActionButton), findsNWidgets(2));
        }

        await expectTwoFabs();

        for (final label in ['Overview', 'Inventory']) {
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();
          await expectTwoFabs();
        }

        // Settings is the one branch `AppShell` never gives a FAB to at all
        // (see its class doc comment), not a branch with a different FAB
        // count: `floatingActionButton` is `null` there.
        await tester.tap(find.text('Settings'));
        await tester.pumpAndSettle();
        expect(find.byType(FloatingActionButton), findsNothing);

        await tester.tap(find.text('Home'));
        await tester.pumpAndSettle();
        await expectTwoFabs();

        await _disposeApp(tester);
      },
    );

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
