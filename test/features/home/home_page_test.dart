import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:open_fridge_manager/data/db/database_providers.dart';
import 'package:open_fridge_manager/data/db/seed/builtin_ids.dart';
import 'package:open_fridge_manager/domain/repositories/product_items_repository.dart';
import 'package:open_fridge_manager/domain/services/service_providers.dart';
import 'package:open_fridge_manager/features/detail/detail_page.dart';
import 'package:open_fridge_manager/features/home/home_page.dart';
import 'package:open_fridge_manager/l10n/generated/app_localizations.dart';

import '../test_database_helper.dart';

final _router = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const HomePage(),
      routes: [
        GoRoute(
          path: 'item/:id',
          builder: (context, state) =>
              DetailPage(itemId: state.pathParameters['id']!),
        ),
      ],
    ),
  ],
);

Future<void> _pumpHomePage(
  WidgetTester tester,
  ProviderContainer container,
) async {
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: _router,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('HomePage', () {
    testWidgets('shows the empty-state message when nothing is expiring', (
      tester,
    ) async {
      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWith((ref) => openTestDatabase())],
      );
      addTearDown(container.dispose);

      await _pumpHomePage(tester, container);

      expect(find.text('Nothing expiring soon'), findsOneWidget);
    });

    testWidgets('lists a product that is already expired', (tester) async {
      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWith((ref) => openTestDatabase())],
      );
      addTearDown(container.dispose);

      final actions = await container.read(inventoryActionsProvider.future);
      final now = DateTime(2026, 8, 12);
      await actions.add(
        NewProductItem(
          name: 'Old milk',
          categoryId: BuiltInCategoryIds.dairy,
          locationId: BuiltInLocationIds.fridge,
          expiryDate: now.subtract(const Duration(days: 2)),
        ),
      );

      await _pumpHomePage(tester, container);

      expect(find.text('Old milk'), findsOneWidget);
    });

    testWidgets('tapping a product tile navigates to its detail page', (
      tester,
    ) async {
      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWith((ref) => openTestDatabase())],
      );
      addTearDown(container.dispose);

      final actions = await container.read(inventoryActionsProvider.future);
      final now = DateTime.now();
      final added = await actions.add(
        NewProductItem(
          name: 'Old milk',
          categoryId: BuiltInCategoryIds.dairy,
          locationId: BuiltInLocationIds.fridge,
          expiryDate: now.subtract(const Duration(days: 2)),
        ),
      );
      final item = added.valueOrNull!;

      await _pumpHomePage(tester, container);

      await tester.tap(find.byKey(Key('home_item_${item.id}')));
      await tester.pumpAndSettle();

      expect(find.byType(DetailPage), findsOneWidget);
      expect(find.text('Old milk'), findsOneWidget);
    });
  });
}
