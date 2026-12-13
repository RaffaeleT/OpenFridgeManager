import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/core/result.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/db/database_providers.dart';
import 'package:open_fridge_manager/data/off/off_failure_reason.dart';
import 'package:open_fridge_manager/data/off/off_product.dart';
import 'package:open_fridge_manager/data/off/off_providers.dart';
import 'package:open_fridge_manager/features/scan/camera/fake_barcode_scanner.dart';
import 'package:open_fridge_manager/features/scan/scan_page.dart';
import 'package:open_fridge_manager/features/scan/scan_providers.dart';
import 'package:open_fridge_manager/features/scan/scan_session_state.dart';
import 'package:open_fridge_manager/shared/undo_snack_bar.dart';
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
  AppDatabase? db,
  ScanIntent intent = ScanIntent.add,
}) async {
  final scanner = FakeBarcodeScanner();
  final navigatorKey = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWith((ref) => db ?? _openScanTestDatabase()),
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

Future<void> _insertProduct(
  AppDatabase db, {
  required String id,
  required String barcode,
  String name = 'Yogurt',
  String categoryId = 'cat_dairy',
  String locationId = 'loc_fridge',
  double quantity = 1,
  DateTime? expiryDate,
}) async {
  final now = DateTime(2026, 8, 17, 12);
  await db
      .into(db.productItems)
      .insert(
        ProductItemsCompanion.insert(
          id: id,
          name: name,
          categoryId: categoryId,
          locationId: locationId,
          barcode: Value(barcode),
          quantity: Value(quantity),
          expiryDate: Value(expiryDate),
          addedAt: now,
          updatedAt: now,
          sourceDeviceId: 'test-device',
        ),
      );
}

void main() {
  group('ScanPage end to end (mode-less scan screen, ADR-10)', () {
    testWidgets(
      'unknown barcode + complete OFF lookup auto-adds a row with zero taps',
      (tester) async {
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

        // No tap happened between the scan and this assertion: the row is
        // already in `focused`.
        expect(find.byKey(const Key('scan_focused_title')), findsOneWidget);
        final title = tester.widget<Text>(
          find.byKey(const Key('scan_focused_title')),
        );
        expect(title.data, contains('Whole milk'));
      },
    );

    testWidgets(
      'the Undo snackbar shown after a commit auto-dismisses instead of '
      'persisting (SnackBar.persist defaults to true when it has an action)',
      (tester) async {
        final offClient = FakeOffClient()
          ..productToReturn = const OffProduct(
            barcode: '8001505005707',
            name: 'Whole milk',
            categoriesTags: ['en:dairies'],
          );
        final scanner = await _pumpScanPage(tester, offClient: offClient);

        scanner.emit('8001505005707');
        await tester.pumpAndSettle();
        expect(find.text('Undo'), findsOneWidget);

        // Past the display duration plus the exit animation.
        await tester.pump(kUndoSnackBarDuration + const Duration(seconds: 1));
        await tester.pumpAndSettle();

        expect(find.text('Undo'), findsNothing);
      },
    );

    testWidgets(
      'unknown barcode + failed OFF lookup needs one field, then the row is '
      'created',
      (tester) async {
        final offClient = FakeOffClient()
          ..failureToReturn = const Failure(
            'not found',
            cause: OffFailureReason.notFound,
          );
        final scanner = await _pumpScanPage(tester, offClient: offClient);

        scanner.emit('0000000000000');
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('scan_needs_info_name')), findsOneWidget);
        expect(find.textContaining('0000000000000'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('scan_needs_info_name')),
          'Home-made jam',
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('scan_needs_info_commit')));
        await tester.pumpAndSettle();

        final title = tester.widget<Text>(
          find.byKey(const Key('scan_focused_title')),
        );
        expect(title.data, contains('Home-made jam'));
      },
    );

    testWidgets(
      'known barcode enters choosing; AGGIUNGI creates a new lot, TOGLI '
      'consumes the FEFO lot, TOGLI to zero removes it, and ANNULLA restores '
      'both branches',
      (tester) async {
        final db = _openScanTestDatabase();
        addTearDown(db.close);
        const barcode = '1111111111111';
        await _insertProduct(
          db,
          id: 'soon',
          barcode: barcode,
          name: 'Whole milk',
          quantity: 1,
          expiryDate: DateTime(2026, 9, 1),
        );
        final offClient = FakeOffClient();
        final scanner = await _pumpScanPage(
          tester,
          offClient: offClient,
          db: db,
        );

        scanner.emit(barcode);
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('scan_choosing_summary')), findsOneWidget);
        // `find.byKey` matches both `_VerbButton` (the key's original owner)
        // and the concrete `FilledButton`/`OutlinedButton` it forwards the
        // same key to, hence `findsWidgets` (>=1) rather than `findsOneWidget`
        // here.
        expect(find.byKey(const Key('scan_verb_add')), findsWidgets);
        expect(find.byKey(const Key('scan_verb_remove')), findsWidgets);

        // AGGIUNGI creates a new lot (a new purchase), not an increment of
        // the existing one.
        await tester.tap(find.byKey(const Key('scan_verb_add')).last);
        await tester.pumpAndSettle();
        expect(
          (await db.select(db.productItems).get()).where(
            (row) => row.deletedAt == null,
          ),
          hasLength(2),
        );
        expect(find.text('Undo').evaluate().isNotEmpty, isTrue);

        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();
        expect(
          (await db.select(db.productItems).get()).where(
            (row) => row.deletedAt == null,
          ),
          hasLength(1),
        );

        // The undo of an `added` commit removes the lot it created but keeps
        // the step it found (`focused`, the step `AGGIUNGI` moved into), so
        // the verbs are not on screen until a fresh scan re-enters
        // `choosing`. That scan has to land outside the debounce window —
        // real wall-clock time, same as the earlier `runAsync` wait — or it
        // is dropped as a repeat of the very first read.
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(seconds: 4)),
        );
        scanner.emit(barcode);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('scan_verb_remove')).last);
        await tester.pumpAndSettle();

        final afterRemove = await (db.select(
          db.productItems,
        )..where((t) => t.id.equals('soon'))).getSingle();
        expect(afterRemove.deletedAt, isNotNull);

        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();

        final restored = await (db.select(
          db.productItems,
        )..where((t) => t.id.equals('soon'))).getSingle();
        expect(restored.deletedAt, isNull);
        expect(restored.quantity, 1);
      },
    );

    testWidgets(
      'a barcode then a typed date lands on the lot just created, with no '
      'other interaction (requirement 2)',
      (tester) async {
        final offClient = FakeOffClient()
          ..productToReturn = const OffProduct(
            barcode: '2222222222222',
            name: 'Greek yogurt',
          );
        final scanner = await _pumpScanPage(tester, offClient: offClient);

        scanner.emit('2222222222222');
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('scan_focused_title')), findsOneWidget);

        await tester.tap(find.byKey(const Key('scan_expiry_type')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('manual_date_field')),
          '01122027',
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('manual_date_confirm')));
        await tester.pumpAndSettle();

        expect(find.textContaining(DateFormatMatcher.expected), findsOneWidget);
      },
    );

    testWidgets(
      'after a typed date the slot confirms it inline with "Expiry date saved"',
      (tester) async {
        final offClient = FakeOffClient()
          ..productToReturn = const OffProduct(
            barcode: '2222222222222',
            name: 'Greek yogurt',
          );
        final scanner = await _pumpScanPage(tester, offClient: offClient);

        scanner.emit('2222222222222');
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('scan_expiry_saved')), findsNothing);

        await tester.tap(find.byKey(const Key('scan_expiry_type')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('manual_date_field')),
          '01122027',
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('manual_date_confirm')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('scan_expiry_saved')), findsOneWidget);
        expect(find.text('Expiry date saved'), findsOneWidget);
      },
    );

    testWidgets('a date typed for one lot lands on that lot even if the camera '
        'auto-adds another product while the dialog is open', (tester) async {
      final db = _openScanTestDatabase();
      addTearDown(db.close);
      final offClient = FakeOffClient()
        ..productToReturn = const OffProduct(
          barcode: '2222222222222',
          name: 'Greek yogurt',
        );
      final scanner = await _pumpScanPage(tester, offClient: offClient, db: db);

      scanner.emit('2222222222222');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('scan_expiry_type')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('manual_date_field')),
        '01122027',
      );
      await tester.pumpAndSettle();

      // The camera keeps reading under the dialog: another package passes
      // by and is auto-added, so the panel behind the dialog now shows it.
      offClient.productToReturn = const OffProduct(
        barcode: '3333333333333',
        name: 'Butter',
      );
      scanner.emit('3333333333333');
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('manual_date_confirm')));
      await tester.pumpAndSettle();

      Future<DateTime?> expiryOf(String barcode) async => (await (db.select(
        db.productItems,
      )..where((t) => t.barcode.equals(barcode))).getSingle()).expiryDate;
      expect(await expiryOf('2222222222222'), DateTime(2027, 12, 1));
      expect(await expiryOf('3333333333333'), isNull);
    });

    testWidgets(
      'the same barcode read twice, far enough apart, is not ignored a '
      'second time (regression on the legacy last-handled-barcode flag)',
      (tester) async {
        final db = _openScanTestDatabase();
        addTearDown(db.close);
        const barcode = '3333333333333';
        await _insertProduct(db, id: 'a', barcode: barcode, quantity: 1);
        final offClient = FakeOffClient();
        final scanner = await _pumpScanPage(
          tester,
          offClient: offClient,
          db: db,
        );

        scanner.emit(barcode);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('scan_choosing_summary')), findsOneWidget);

        // The debounce window is measured against the real wall clock
        // (`ScanSessionController`'s injected clock defaults to
        // `DateTime.now`), so this must really wait past `rescanWindow`
        // (3 s) rather than advance `flutter_test`'s fake async clock, which
        // `DateTime.now()` never reads from. `runAsync` steps outside the
        // fake zone for exactly that.
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(seconds: 4)),
        );
        await _insertProduct(
          db,
          id: 'b',
          barcode: barcode,
          name: 'A second lot',
          quantity: 1,
        );
        scanner.emit(barcode);
        await tester.pumpAndSettle();

        // "2", not "2.0": the total is a double, but a whole number has to
        // read as a count and not as a typo.
        expect(find.textContaining('You have 2 '), findsOneWidget);
        expect(find.textContaining('You have 2.0'), findsNothing);
      },
    );

    testWidgets(
      'both verbs are present and pressable in choosing regardless of '
      'intent',
      (tester) async {
        final db = _openScanTestDatabase();
        addTearDown(db.close);
        const barcode = '4444444444444';
        await _insertProduct(db, id: 'a', barcode: barcode, quantity: 1);
        final offClient = FakeOffClient();
        final scanner = await _pumpScanPage(
          tester,
          offClient: offClient,
          db: db,
          intent: ScanIntent.add,
        );

        scanner.emit(barcode);
        await tester.pumpAndSettle();

        final addButton = tester.widget<FilledButton>(
          find.byWidgetPredicate(
            (widget) =>
                widget is FilledButton &&
                widget.key == const Key('scan_verb_add'),
          ),
        );
        final removeButton = tester.widget<OutlinedButton>(
          find.byWidgetPredicate(
            (widget) =>
                widget is OutlinedButton &&
                widget.key == const Key('scan_verb_remove'),
          ),
        );
        expect(addButton.onPressed, isNotNull);
        expect(removeButton.onPressed, isNotNull);
      },
    );

    testWidgets(
      'intent=remove renders TOGLI as the FilledButton without disabling '
      'AGGIUNGI',
      (tester) async {
        final db = _openScanTestDatabase();
        addTearDown(db.close);
        const barcode = '5555555555555';
        await _insertProduct(db, id: 'a', barcode: barcode, quantity: 1);
        final offClient = FakeOffClient();
        final scanner = await _pumpScanPage(
          tester,
          offClient: offClient,
          db: db,
          intent: ScanIntent.remove,
        );

        scanner.emit(barcode);
        await tester.pumpAndSettle();

        final removeButton = tester.widget<FilledButton>(
          find.byWidgetPredicate(
            (widget) =>
                widget is FilledButton &&
                widget.key == const Key('scan_verb_remove'),
          ),
        );
        final addButton = tester.widget<OutlinedButton>(
          find.byWidgetPredicate(
            (widget) =>
                widget is OutlinedButton &&
                widget.key == const Key('scan_verb_add'),
          ),
        );
        expect(removeButton.onPressed, isNotNull);
        expect(addButton.onPressed, isNotNull);
      },
    );

    testWidgets(
      'an auto-add never files the lot under a deleted default location '
      '(ADR-11, D3: deleted by another member of the shared pantry)',
      (tester) async {
        final db = _openScanTestDatabase();
        addTearDown(db.close);
        final now = DateTime(2026, 8, 17, 12);
        await db.locationsDao.insertLocation(
          const LocationsCompanion(id: Value('loc_garage'), name: Value('G')),
          deviceId: 'test-device',
          now: now,
        );
        await db.categoriesDao.updateCategory(
          'cat_dairy',
          const CategoriesCompanion(defaultLocationId: Value('loc_garage')),
          deviceId: 'test-device',
          now: now,
        );
        await db.locationsDao.softDelete('loc_garage', deviceId: 'peer');
        const barcode = '8001505005707';
        final offClient = FakeOffClient()
          ..productToReturn = const OffProduct(
            barcode: barcode,
            name: 'Whole milk',
            categoriesTags: ['en:dairies'],
          );
        final scanner = await _pumpScanPage(
          tester,
          offClient: offClient,
          db: db,
        );

        scanner.emit(barcode);
        await tester.pumpAndSettle();

        final added = await db.productItemsDao.findByBarcode(barcode);
        expect(added, hasLength(1));
        expect(added.single.categoryId, 'cat_dairy');
        expect(added.single.locationId, 'loc_fridge');
      },
    );
  });
}

/// The English rendering of `1 Dec 2027`, produced by `DateFormat.yMMMd()` in
/// [ScanExpirySlot] — kept as a single named constant rather than repeated
/// literal so a locale/format change only needs one edit.
abstract class DateFormatMatcher {
  static const String expected = 'Dec 1, 2027';
}
