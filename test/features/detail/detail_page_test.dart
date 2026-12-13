import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:open_fridge_manager/data/db/database_providers.dart';
import 'package:open_fridge_manager/data/db/seed/builtin_ids.dart';
import 'package:open_fridge_manager/data/repositories/repository_providers.dart';
import 'package:open_fridge_manager/domain/repositories/product_items_repository.dart';
import 'package:open_fridge_manager/domain/services/service_providers.dart';
import 'package:open_fridge_manager/features/detail/detail_page.dart';
import 'package:open_fridge_manager/l10n/generated/app_localizations.dart';
import 'package:open_fridge_manager/shared/undo_snack_bar.dart';

import '../test_database_helper.dart';

/// A single-route [GoRouter] wrapping [DetailPage] at `/item/:id`, so
/// `context.push`/pop-based interactions (if any) and localization resolve
/// exactly as they do in the real app.
GoRouter _routerFor(String itemId) => GoRouter(
  initialLocation: '/item/$itemId',
  routes: [
    GoRoute(
      path: '/item/:id',
      builder: (context, state) =>
          DetailPage(itemId: state.pathParameters['id']!),
    ),
  ],
);

Future<void> _pumpDetailPage(
  WidgetTester tester,
  ProviderContainer container,
  String itemId,
) async {
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: _routerFor(itemId),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('DetailPage', () {
    testWidgets('shows "not found" for a non-existent id', (tester) async {
      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWith((ref) => openTestDatabase())],
      );
      addTearDown(container.dispose);

      await _pumpDetailPage(tester, container, 'does-not-exist');

      expect(find.text('This product no longer exists.'), findsOneWidget);
    });

    testWidgets('shows the product fields', (tester) async {
      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWith((ref) => openTestDatabase())],
      );
      addTearDown(container.dispose);

      final actions = await container.read(inventoryActionsProvider.future);
      final added = await actions.add(
        const NewProductItem(
          name: 'Milk',
          brand: 'Acme',
          categoryId: BuiltInCategoryIds.dairy,
          locationId: BuiltInLocationIds.fridge,
          quantity: 2,
          unit: 'L',
        ),
      );
      final item = added.valueOrNull!;

      await _pumpDetailPage(tester, container, item.id);

      expect(find.text('Milk'), findsOneWidget);
      expect(find.text('Acme'), findsOneWidget);
      expect(find.text('2 L'), findsOneWidget);
    });

    testWidgets('editing and saving updates the product through '
        'InventoryActions', (tester) async {
      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWith((ref) => openTestDatabase())],
      );
      addTearDown(container.dispose);

      final actions = await container.read(inventoryActionsProvider.future);
      final added = await actions.add(
        const NewProductItem(
          name: 'Milk',
          categoryId: BuiltInCategoryIds.dairy,
          locationId: BuiltInLocationIds.fridge,
        ),
      );
      final item = added.valueOrNull!;

      await _pumpDetailPage(tester, container, item.id);

      await tester.tap(find.byKey(const Key('detail_edit')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('detail_name')),
        'Whole milk',
      );
      await tester.tap(find.byKey(const Key('detail_save')));
      await tester.pumpAndSettle();

      expect(find.text('Whole milk'), findsOneWidget);
      expect(find.text('Changes saved.'), findsOneWidget);

      final repository = await container.read(
        productItemsRepositoryProvider.future,
      );
      final stored = await repository.findById(item.id);
      expect(stored!.name, 'Whole milk');
    });

    testWidgets(
      'removing shows an Undo snackbar and restores the product through '
      'InventoryActions',
      (tester) async {
        final container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWith((ref) => openTestDatabase()),
          ],
        );
        addTearDown(container.dispose);

        final actions = await container.read(inventoryActionsProvider.future);
        final added = await actions.add(
          const NewProductItem(
            name: 'Milk',
            categoryId: BuiltInCategoryIds.dairy,
            locationId: BuiltInLocationIds.fridge,
          ),
        );
        final item = added.valueOrNull!;

        await _pumpDetailPage(tester, container, item.id);

        await tester.tap(find.byKey(const Key('detail_remove')));
        await tester.pumpAndSettle();

        expect(find.text('"Milk" was removed.'), findsOneWidget);

        final repository = await container.read(
          productItemsRepositoryProvider.future,
        );
        expect(await repository.findById(item.id), isNull);

        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();

        expect(await repository.findById(item.id), isNotNull);
      },
    );

    testWidgets(
      'the remove Undo snackbar auto-dismisses instead of persisting',
      (tester) async {
        final container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWith((ref) => openTestDatabase()),
          ],
        );
        addTearDown(container.dispose);

        final actions = await container.read(inventoryActionsProvider.future);
        final added = await actions.add(
          const NewProductItem(
            name: 'Milk',
            categoryId: BuiltInCategoryIds.dairy,
            locationId: BuiltInLocationIds.fridge,
          ),
        );
        final item = added.valueOrNull!;

        await _pumpDetailPage(tester, container, item.id);

        await tester.tap(find.byKey(const Key('detail_remove')));
        await tester.pumpAndSettle();
        expect(find.text('Undo'), findsOneWidget);

        // Past the display duration plus the exit animation.
        await tester.pump(kUndoSnackBarDuration + const Duration(seconds: 1));
        await tester.pumpAndSettle();

        expect(find.text('Undo'), findsNothing);
      },
    );

    testWidgets(
      'the type-date action accepts an unseparated 8-digit date and persists '
      'it on save',
      (tester) async {
        final container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWith((ref) => openTestDatabase()),
          ],
        );
        addTearDown(container.dispose);

        final actions = await container.read(inventoryActionsProvider.future);
        final added = await actions.add(
          const NewProductItem(
            name: 'Milk',
            categoryId: BuiltInCategoryIds.dairy,
            locationId: BuiltInLocationIds.fridge,
          ),
        );
        final item = added.valueOrNull!;

        await _pumpDetailPage(tester, container, item.id);

        await tester.tap(find.byKey(const Key('detail_edit')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('detail_type_expiry')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('manual_date_field')),
          '17012028',
        );
        await tester.tap(find.byKey(const Key('manual_date_confirm')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('detail_save')));
        await tester.pumpAndSettle();

        final repository = await container.read(
          productItemsRepositoryProvider.future,
        );
        final stored = await repository.findById(item.id);
        expect(stored!.expiryDate, DateTime(2028, 1, 17));
      },
    );

    testWidgets(
      'the calendar picker action is still present next to the type-date one',
      (tester) async {
        final container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWith((ref) => openTestDatabase()),
          ],
        );
        addTearDown(container.dispose);

        final actions = await container.read(inventoryActionsProvider.future);
        final added = await actions.add(
          const NewProductItem(
            name: 'Milk',
            categoryId: BuiltInCategoryIds.dairy,
            locationId: BuiltInLocationIds.fridge,
          ),
        );
        final item = added.valueOrNull!;

        await _pumpDetailPage(tester, container, item.id);
        await tester.tap(find.byKey(const Key('detail_edit')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('detail_pick_expiry')), findsOneWidget);
        expect(find.byKey(const Key('detail_type_expiry')), findsOneWidget);
      },
    );
  });
}
