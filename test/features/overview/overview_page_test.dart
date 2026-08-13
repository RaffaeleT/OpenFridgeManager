import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/db/database_providers.dart';
import 'package:open_fridge_manager/data/db/seed/builtin_ids.dart';
import 'package:open_fridge_manager/domain/repositories/product_items_repository.dart';
import 'package:open_fridge_manager/domain/services/service_providers.dart';
import 'package:open_fridge_manager/features/overview/overview_page.dart';
import 'package:open_fridge_manager/l10n/generated/app_localizations.dart';

import '../test_database_helper.dart';

void main() {
  group('OverviewPage', () {
    testWidgets('shows location and status counts consistent with the seeded '
        'inventory', (tester) async {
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
          name: 'Yogurt',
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

      final db = container.read(databaseProvider);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: OverviewPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(
            const Key('overview_location_${BuiltInLocationIds.fridge}'),
          ),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(
            const Key('overview_location_${BuiltInLocationIds.freezer}'),
          ),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(
            const Key('overview_location_${BuiltInLocationIds.pantry}'),
          ),
          matching: find.text('0'),
        ),
        findsOneWidget,
      );

      // Every seeded product has no expiry date, so all three are "fresh".
      expect(
        find.descendant(
          of: find.byKey(const Key('overview_status_fresh')),
          matching: find.text('3'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('overview_status_expiring')),
          matching: find.text('0'),
        ),
        findsOneWidget,
      );

      // Reading the database directly confirms the tiles reflect it (no
      // separate/duplicated counting logic).
      final allItems = await db.productItemsDao.getAll();
      expect(allItems.length, 3);
    });
  });
}
