import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/db/database_providers.dart';
import 'package:open_fridge_manager/data/db/seed/builtin_ids.dart';
import 'package:open_fridge_manager/domain/repositories/product_items_repository.dart';
import 'package:open_fridge_manager/domain/services/service_providers.dart';
import 'package:open_fridge_manager/features/inventory/inventory_filter.dart';
import 'package:open_fridge_manager/features/inventory/inventory_page.dart';
import 'package:open_fridge_manager/l10n/generated/app_localizations.dart';

import '../test_database_helper.dart';

String fieldText(WidgetTester tester, String key) => tester
    .widget<TextField>(
      find.descendant(
        of: find.byKey(Key(key)),
        matching: find.byType(TextField),
      ),
    )
    .controller!
    .text;

void main() {
  group('InventoryPage', () {
    testWidgets('lists every product with no filter applied', (tester) async {
      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWith((ref) => openTestDatabase())],
      );
      addTearDown(container.dispose);

      final actions = await container.read(inventoryActionsProvider.future);
      await actions.add(
        const NewProductItem(
          name: 'Milk',
          categoryId: BuiltInCategoryIds.dairy,
          locationId: BuiltInLocationIds.fridge,
        ),
      );
      await actions.add(
        const NewProductItem(
          name: 'Frozen peas',
          categoryId: BuiltInCategoryIds.frozen,
          locationId: BuiltInLocationIds.freezer,
        ),
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: InventoryPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Milk'), findsOneWidget);
      expect(find.text('Frozen peas'), findsOneWidget);
      expect(find.text('2 products'), findsOneWidget);
    });

    testWidgets(
      'combining a location filter and a category filter narrows the list',
      (tester) async {
        final container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWith((ref) => openTestDatabase()),
          ],
        );
        addTearDown(container.dispose);

        final actions = await container.read(inventoryActionsProvider.future);
        await actions.add(
          const NewProductItem(
            name: 'Milk',
            categoryId: BuiltInCategoryIds.dairy,
            locationId: BuiltInLocationIds.fridge,
          ),
        );
        await actions.add(
          const NewProductItem(
            name: 'Chicken',
            categoryId: BuiltInCategoryIds.meatFish,
            locationId: BuiltInLocationIds.fridge,
          ),
        );
        await actions.add(
          const NewProductItem(
            name: 'Frozen peas',
            categoryId: BuiltInCategoryIds.frozen,
            locationId: BuiltInLocationIds.freezer,
          ),
        );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: InventoryPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Filter by location: Fridge.
        await tester.tap(find.byKey(const Key('inventory_filter_location')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Fridge').last);
        await tester.pumpAndSettle();

        expect(find.text('Milk'), findsOneWidget);
        expect(find.text('Chicken'), findsOneWidget);
        expect(find.text('Frozen peas'), findsNothing);
        expect(find.text('2 products'), findsOneWidget);

        // Add a category filter on top: Dairy.
        await tester.tap(find.byKey(const Key('inventory_filter_category')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Dairy').last);
        await tester.pumpAndSettle();

        expect(find.text('Milk'), findsOneWidget);
        expect(find.text('Chicken'), findsNothing);
        expect(find.text('1 product'), findsOneWidget);

        // Clearing filters restores the full list.
        await tester.tap(find.byKey(const Key('inventory_clear_filters')));
        await tester.pumpAndSettle();

        expect(find.text('Milk'), findsOneWidget);
        expect(find.text('Chicken'), findsOneWidget);
        expect(find.text('Frozen peas'), findsOneWidget);
        expect(find.text('3 products'), findsOneWidget);
      },
    );

    testWidgets('an empty result shows the empty-state message', (
      tester,
    ) async {
      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWith((ref) => openTestDatabase())],
      );
      addTearDown(container.dispose);

      final actions = await container.read(inventoryActionsProvider.future);
      await actions.add(
        const NewProductItem(
          name: 'Milk',
          categoryId: BuiltInCategoryIds.dairy,
          locationId: BuiltInLocationIds.fridge,
        ),
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: InventoryPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('inventory_filter_location')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Freezer').last);
      await tester.pumpAndSettle();

      expect(find.text('No products match these filters'), findsOneWidget);
      expect(find.text('No products'), findsOneWidget);
    });

    testWidgets(
      'labels are visible with no filter and clearing resets displayed values',
      (tester) async {
        final container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWith((ref) => openTestDatabase()),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: InventoryPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Location'), findsWidgets);
        expect(find.text('Status'), findsWidgets);
        expect(find.text('Category'), findsWidgets);

        // Filter set externally (as the Overview tile does) is displayed.
        container
            .read(inventoryFilterProvider.notifier)
            .setLocation(BuiltInLocationIds.freezer);
        await tester.pumpAndSettle();
        expect(fieldText(tester, 'inventory_filter_location'), 'Freezer');
        expect(find.text('Location'), findsWidgets);

        await tester.tap(find.byKey(const Key('inventory_clear_filters')));
        await tester.pumpAndSettle();
        expect(fieldText(tester, 'inventory_filter_location'), 'All');
        expect(find.text('Location'), findsWidgets);
        expect(find.text('Status'), findsWidgets);
        expect(find.text('Category'), findsWidgets);
      },
    );
  });
}
