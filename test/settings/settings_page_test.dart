import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/db/database_providers.dart';
import 'package:open_fridge_manager/data/db/seed/builtin_ids.dart';
import 'package:open_fridge_manager/data/secure/off_credentials_store.dart';
import 'package:open_fridge_manager/features/settings/settings_page.dart';
import 'package:open_fridge_manager/l10n/generated/app_localizations.dart';

import 'fake_off_credentials_store.dart';

/// Opens an in-memory [AppDatabase] that closes its drift query streams
/// synchronously.
///
/// Every Settings section keeps a live `watch()` stream open for as long as
/// it is on screen. By default, drift delays tearing a query stream down by
/// one event-loop turn after its last listener detaches (`Timer.run`, see
/// `StreamQueryStore.markAsClosed`) so that a `StreamBuilder` reconnecting on
/// rebuild does not pay for a duplicate query — but inside `flutter_test`'s
/// fake-async zone that timer is exactly what trips the framework's "a timer
/// is still pending" leak check at the end of the test. `DatabaseConnection`
/// exposes `closeStreamsSynchronously` for precisely this case (see its doc
/// comment in `package:drift`), so widget tests use it instead of the
/// shared `test/db/test_database.dart` helper other (non-widget) tests use.
AppDatabase _openSettingsTestDatabase() => AppDatabase.forTesting(
  DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
);

/// Pumps [SettingsPage] with an isolated in-memory database and a fake secure
/// credentials store, so these widget tests never touch a real database file,
/// the network, or the platform keystore.
Future<void> _pumpSettingsPage(
  WidgetTester tester, {
  FakeOffCredentialsStore? credentialsStore,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWith((ref) => _openSettingsTestDatabase()),
        offCredentialsStoreProvider.overrideWith(
          (ref) => credentialsStore ?? FakeOffCredentialsStore(),
        ),
      ],
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: SettingsPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Scrolls [finder] into the viewport before interacting with it: the page
/// body is a [SingleChildScrollView] taller than the test surface, so widgets
/// in later sections start outside the visible area.
Future<void> _ensureVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('SettingsPage', () {
    testWidgets('renders every section', (tester) async {
      await _pumpSettingsPage(tester);

      expect(find.text('Backup'), findsOneWidget);
      expect(find.text('Status thresholds'), findsOneWidget);
      expect(find.text('Categories'), findsOneWidget);
      expect(find.text('Storage locations'), findsOneWidget);
      expect(find.text('Open Food Facts contribution'), findsOneWidget);
    });

    testWidgets('lists the built-in locations and categories', (tester) async {
      await _pumpSettingsPage(tester);

      expect(find.text('Fridge'), findsOneWidget);
      expect(find.text('Freezer'), findsOneWidget);
      expect(find.text('Pantry'), findsOneWidget);
      expect(find.text('Cellar'), findsOneWidget);
      expect(find.text('Dairy'), findsOneWidget);
    });

    testWidgets('shows no folder chosen when no backup folder is set', (
      tester,
    ) async {
      await _pumpSettingsPage(tester);

      expect(find.text('No backup folder chosen'), findsOneWidget);
      expect(
        find.byKey(const Key('settings_backup_choose_folder')),
        findsOneWidget,
      );
    });
  });

  group('status rules section', () {
    testWidgets('shows the current expiring threshold', (tester) async {
      await _pumpSettingsPage(tester);
      await _ensureVisible(
        tester,
        find.byKey(const Key('settings_expiring_threshold')),
      );

      final field = tester.widget<TextFormField>(
        find.byKey(const Key('settings_expiring_threshold')),
      );
      expect(field.controller!.text, '3');
    });

    testWidgets(
      'updating the threshold field submits without validation error',
      (tester) async {
        await _pumpSettingsPage(tester);
        await _ensureVisible(
          tester,
          find.byKey(const Key('settings_expiring_threshold')),
        );

        await tester.enterText(
          find.byKey(const Key('settings_expiring_threshold')),
          '7',
        );
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(
          find.text('Enter a whole number of zero or more days.'),
          findsNothing,
        );
      },
    );
  });

  group('categories section', () {
    testWidgets('adding a category shows it in the list', (tester) async {
      await _pumpSettingsPage(tester);
      await _ensureVisible(
        tester,
        find.byKey(const Key('settings_add_category')),
      );

      await tester.tap(find.byKey(const Key('settings_add_category')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, 'Leftovers');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Leftovers'), findsOneWidget);
    });

    testWidgets('deleting a built-in category shows the denial message', (
      tester,
    ) async {
      await _pumpSettingsPage(tester);
      await _ensureVisible(tester, find.text('Dairy'));

      final dairyTile = find.byKey(
        const Key('settings_category_${BuiltInCategoryIds.dairy}'),
      );
      await tester.tap(
        find.descendant(
          of: dairyTile,
          matching: find.byIcon(Icons.delete_outline),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('"Dairy" is a built-in entry and cannot be deleted.'),
        findsOneWidget,
      );
    });
  });

  group('locations section', () {
    testWidgets('deleting a built-in location shows the denial message', (
      tester,
    ) async {
      await _pumpSettingsPage(tester);
      await _ensureVisible(tester, find.text('Fridge'));

      final fridgeTile = find.ancestor(
        of: find.text('Fridge'),
        matching: find.byType(ListTile),
      );
      await tester.tap(
        find.descendant(
          of: fridgeTile,
          matching: find.byIcon(Icons.delete_outline),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('"Fridge" is a built-in entry and cannot be deleted.'),
        findsOneWidget,
      );
    });
  });

  group('OFF contribution section', () {
    testWidgets('the password field is obscured', (tester) async {
      await _pumpSettingsPage(tester);
      await _ensureVisible(
        tester,
        find.byKey(const Key('settings_off_password')),
      );

      final passwordField = tester.widget<TextField>(
        find.byKey(const Key('settings_off_password')),
      );
      expect(passwordField.obscureText, isTrue);
    });

    testWidgets('saving credentials persists them to the store', (
      tester,
    ) async {
      final store = FakeOffCredentialsStore();
      await _pumpSettingsPage(tester, credentialsStore: store);
      await _ensureVisible(
        tester,
        find.byKey(const Key('settings_off_username')),
      );

      await tester.enterText(
        find.byKey(const Key('settings_off_username')),
        'jane',
      );
      await tester.enterText(
        find.byKey(const Key('settings_off_password')),
        'secret',
      );
      await _ensureVisible(
        tester,
        find.byKey(const Key('settings_off_save_credentials')),
      );
      await tester.tap(find.byKey(const Key('settings_off_save_credentials')));
      await tester.pumpAndSettle();

      final saved = await store.read();
      expect(saved, isNotNull);
      expect(saved!.username, 'jane');
      expect(saved.password, 'secret');
      expect(find.text('Credentials saved.'), findsOneWidget);
    });

    testWidgets('clearing credentials removes them from the store', (
      tester,
    ) async {
      final store = FakeOffCredentialsStore();
      await store.save(
        const OffCredentials(username: 'jane', password: 'secret'),
      );
      await _pumpSettingsPage(tester, credentialsStore: store);
      await _ensureVisible(
        tester,
        find.byKey(const Key('settings_off_clear_credentials')),
      );

      await tester.tap(find.byKey(const Key('settings_off_clear_credentials')));
      await tester.pumpAndSettle();

      expect(await store.read(), isNull);
    });
  });
}
