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
import 'package:open_fridge_manager/features/home/home_page.dart';
import 'package:open_fridge_manager/features/inventory/inventory_page.dart';
import 'package:open_fridge_manager/features/overview/overview_page.dart';
import 'package:open_fridge_manager/l10n/generated/app_localizations.dart';

import 'test_database_helper.dart';

/// ADR-11, D3: "A deletes category Snack, B adds a product in Snack"
/// converges to a live product in a deleted category (and the same for a
/// location). The merge does not repair it; the UI must show the product
/// under the deleted row's last name, marked as deleted, and editing must
/// require a live one. The state is built here the way it arrives from a
/// sync: product first, then the category and location deleted by a peer.
void main() {
  late ProviderContainer container;
  late String productId;

  Future<void> setUpDeletedTaxonomies() async {
    container = ProviderContainer(
      overrides: [databaseProvider.overrideWith((ref) => openTestDatabase())],
    );
    final locations = await container.read(locationsRepositoryProvider.future);
    final categories = await container.read(
      categoriesRepositoryProvider.future,
    );
    final garage = await locations.add(name: 'Garage');
    final snack = await categories.add(name: 'Snack');
    final actions = await container.read(inventoryActionsProvider.future);
    final added = await actions.add(
      NewProductItem(
        name: 'Beer',
        categoryId: snack,
        locationId: garage,
        // Expiring, so Home lists it too.
        expiryDate: DateTime.now().add(const Duration(days: 1)),
      ),
    );
    productId = added.valueOrNull!.id;

    final db = container.read(databaseProvider);
    expect(await db.categoriesDao.softDelete(snack, deviceId: 'peer'), isTrue);
    expect(await db.locationsDao.softDelete(garage, deviceId: 'peer'), isTrue);
  }

  Widget app(Widget home) => UncontrolledProviderScope(
    container: container,
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
    ),
  );

  Widget routedApp(String initialLocation, Widget Function() home) =>
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: GoRouter(
            initialLocation: initialLocation,
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => home(),
                routes: [
                  GoRoute(
                    path: 'item/:id',
                    builder: (context, state) =>
                        DetailPage(itemId: state.pathParameters['id']!),
                  ),
                ],
              ),
              GoRoute(
                path: '/inventory',
                builder: (context, state) => const InventoryPage(),
              ),
            ],
          ),
        ),
      );

  tearDown(() => container.dispose());

  testWidgets('Detail shows the deleted category and location by name, '
      'and saving requires live ones', (tester) async {
    await setUpDeletedTaxonomies();
    await tester.pumpWidget(routedApp('/item/$productId', HomePage.new));
    await tester.pumpAndSettle();

    expect(find.text('Snack (deleted)'), findsOneWidget);
    expect(find.text('Garage (deleted)'), findsOneWidget);

    // Before the fix the dropdowns, built from the live rows only, asserted
    // on a value matching no item.
    await tester.tap(find.byKey(const Key('detail_edit')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('detail_save')));
    await tester.pumpAndSettle();
    expect(
      find.text('This category was deleted: choose another one.'),
      findsOneWidget,
    );
    expect(
      find.text('This location was deleted: choose another one.'),
      findsOneWidget,
    );
    final products = await container.read(
      productItemsRepositoryProvider.future,
    );
    final unchanged = await products.findById(productId);
    expect(unchanged!.categoryId, isNot(BuiltInCategoryIds.dairy));

    await tester.tap(find.byKey(const Key('detail_category')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dairy').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('detail_location')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fridge').last);
    await tester.pumpAndSettle();
    // The validation messages pushed the button below the viewport.
    await tester.scrollUntilVisible(
      find.byKey(const Key('detail_save')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('detail_save')));
    await tester.pumpAndSettle();

    expect(find.text('Changes saved.'), findsOneWidget);
    final saved = await products.findById(productId);
    expect(saved!.categoryId, BuiltInCategoryIds.dairy);
    expect(saved.locationId, BuiltInLocationIds.fridge);
  });

  testWidgets('Home keeps listing a product whose location was deleted', (
    tester,
  ) async {
    await setUpDeletedTaxonomies();
    await tester.pumpWidget(routedApp('/', HomePage.new));
    await tester.pumpAndSettle();

    expect(find.byKey(Key('home_item_$productId')), findsOneWidget);
    expect(find.byTooltip('Garage (deleted)'), findsOneWidget);
  });

  testWidgets('Inventory lists the product and offers its deleted location '
      'and category as filters, marked as deleted', (tester) async {
    await setUpDeletedTaxonomies();
    await tester.pumpWidget(app(const InventoryPage()));
    await tester.pumpAndSettle();

    expect(find.byKey(Key('inventory_item_$productId')), findsOneWidget);

    await tester.tap(find.byKey(const Key('inventory_filter_location')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Garage (deleted)').last);
    await tester.pumpAndSettle();
    expect(find.byKey(Key('inventory_item_$productId')), findsOneWidget);
    expect(find.text('1 product'), findsOneWidget);

    await tester.tap(find.byKey(const Key('inventory_filter_category')));
    await tester.pumpAndSettle();
    expect(find.text('Snack (deleted)'), findsWidgets);
  });

  testWidgets('Overview counts the product under its deleted location', (
    tester,
  ) async {
    await setUpDeletedTaxonomies();
    final db = container.read(databaseProvider);
    final garage = (await db.productItemsDao.findById(productId))!.locationId;
    await tester.pumpWidget(routedApp('/', OverviewPage.new));
    await tester.pumpAndSettle();

    final tile = find.byKey(Key('overview_location_$garage'));
    expect(tile, findsOneWidget);
    expect(
      find.descendant(of: tile, matching: find.text('Garage (deleted)')),
      findsOneWidget,
    );
  });
}
