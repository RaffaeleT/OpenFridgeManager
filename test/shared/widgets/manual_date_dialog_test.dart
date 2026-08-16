import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/l10n/generated/app_localizations.dart';
import 'package:open_fridge_manager/shared/widgets/manual_date_dialog.dart';

/// Pumps a host with a button that opens [showManualDateDialog] and records
/// whatever the dialog resolves to, so tests can assert both the returned
/// value and the "cancelled" (`null`) case through the real public entry
/// point rather than by driving the widget directly.
Future<List<DateTime?>> _pumpHost(
  WidgetTester tester, {
  DateTime? initialDate,
}) async {
  final results = <DateTime?>[];
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            key: const Key('open'),
            onPressed: () async {
              results.add(
                await showManualDateDialog(context, initialDate: initialDate),
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.byKey(const Key('open')));
  await tester.pumpAndSettle();
  return results;
}

void main() {
  testWidgets('typing 8 digits day-first returns the date', (tester) async {
    final results = await _pumpHost(tester);

    await tester.enterText(find.byKey(const Key('manual_date_field')), '17012028');
    await tester.tap(find.byKey(const Key('manual_date_confirm')));
    await tester.pumpAndSettle();

    expect(results, [DateTime(2028, 1, 17)]);
    expect(find.byKey(const Key('manual_date_dialog')), findsNothing);
  });

  testWidgets('typing 8 digits month-first returns the same date', (
    tester,
  ) async {
    final results = await _pumpHost(tester);

    await tester.enterText(find.byKey(const Key('manual_date_field')), '01172028');
    await tester.tap(find.byKey(const Key('manual_date_confirm')));
    await tester.pumpAndSettle();

    expect(results, [DateTime(2028, 1, 17)]);
  });

  testWidgets('typing 8 digits ISO-first returns the same date', (
    tester,
  ) async {
    final results = await _pumpHost(tester);

    await tester.enterText(find.byKey(const Key('manual_date_field')), '20280117');
    await tester.tap(find.byKey(const Key('manual_date_confirm')));
    await tester.pumpAndSettle();

    expect(results, [DateTime(2028, 1, 17)]);
  });

  testWidgets('an input with separators is accepted too', (tester) async {
    final results = await _pumpHost(tester);

    await tester.enterText(
      find.byKey(const Key('manual_date_field')),
      '17/01/2028',
    );
    await tester.tap(find.byKey(const Key('manual_date_confirm')));
    await tester.pumpAndSettle();

    expect(results, [DateTime(2028, 1, 17)]);
  });

  testWidgets('confirming an invalid date keeps the dialog open and shows an '
      'error instead of returning a guessed date', (tester) async {
    final results = await _pumpHost(tester);

    await tester.enterText(find.byKey(const Key('manual_date_field')), '31022030');
    await tester.tap(find.byKey(const Key('manual_date_confirm')));
    await tester.pumpAndSettle();

    // Nothing was returned: the dialog is still up.
    expect(results, isEmpty);
    expect(find.byKey(const Key('manual_date_dialog')), findsOneWidget);
    expect(find.text('That is not a valid date. Check the day, the month and the year.'), findsOneWidget);
  });

  testWidgets('confirming a too-short input reports the length error', (
    tester,
  ) async {
    final results = await _pumpHost(tester);

    await tester.enterText(find.byKey(const Key('manual_date_field')), '1701');
    await tester.tap(find.byKey(const Key('manual_date_confirm')));
    await tester.pumpAndSettle();

    expect(results, isEmpty);
    expect(
      find.text('Enter exactly 8 digits: day, month and 4-digit year.'),
      findsOneWidget,
    );
  });

  testWidgets('confirming an empty field reports the empty error', (
    tester,
  ) async {
    final results = await _pumpHost(tester);

    await tester.tap(find.byKey(const Key('manual_date_confirm')));
    await tester.pumpAndSettle();

    expect(results, isEmpty);
    expect(find.text('Enter a date.'), findsOneWidget);
  });

  testWidgets('no error is shown while the user is still typing, only after '
      'a confirm attempt', (tester) async {
    await _pumpHost(tester);

    await tester.enterText(find.byKey(const Key('manual_date_field')), '1');
    await tester.pumpAndSettle();

    expect(
      find.text('Enter exactly 8 digits: day, month and 4-digit year.'),
      findsNothing,
    );
  });

  testWidgets('an error shown after a failed confirm is cleared once the user '
      'edits the field again', (tester) async {
    await _pumpHost(tester);

    await tester.enterText(find.byKey(const Key('manual_date_field')), '1701');
    await tester.tap(find.byKey(const Key('manual_date_confirm')));
    await tester.pumpAndSettle();
    expect(
      find.text('Enter exactly 8 digits: day, month and 4-digit year.'),
      findsOneWidget,
    );

    await tester.enterText(find.byKey(const Key('manual_date_field')), '17012');
    await tester.pumpAndSettle();

    expect(
      find.text('Enter exactly 8 digits: day, month and 4-digit year.'),
      findsNothing,
    );
  });

  testWidgets('cancelling returns null', (tester) async {
    final results = await _pumpHost(tester);

    await tester.enterText(find.byKey(const Key('manual_date_field')), '17012028');
    await tester.tap(find.byKey(const Key('manual_date_cancel')));
    await tester.pumpAndSettle();

    expect(results, [null]);
  });

  testWidgets('an initial date prefills the field day-first and round-trips', (
    tester,
  ) async {
    final results = await _pumpHost(tester, initialDate: DateTime(2028, 1, 17));

    expect(
      tester.widget<TextField>(find.byKey(const Key('manual_date_field'))).controller?.text,
      '17012028',
    );

    // Confirming without editing yields the same date back.
    await tester.tap(find.byKey(const Key('manual_date_confirm')));
    await tester.pumpAndSettle();
    expect(results, [DateTime(2028, 1, 17)]);
  });
}
