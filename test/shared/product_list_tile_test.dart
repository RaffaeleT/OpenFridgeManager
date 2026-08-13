import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/domain/entities/entities.dart';
import 'package:open_fridge_manager/domain/services/inventory_query_service.dart';
import 'package:open_fridge_manager/l10n/generated/app_localizations.dart';
import 'package:open_fridge_manager/shared/widgets/product_list_tile.dart';

ProductItem _item({
  String id = 'item-1',
  String name = 'Milk',
  String locationId = 'loc_fridge',
}) {
  final now = DateTime(2026, 8, 12);
  return ProductItem(
    id: id,
    name: name,
    categoryId: 'cat_dairy',
    locationId: locationId,
    quantity: 1,
    unit: 'pcs',
    addedAt: now,
    updatedAt: now,
    syncVersion: 1,
    sourceDeviceId: 'device-1',
  );
}

StorageLocation _location({
  String id = 'loc_fridge',
  String name = 'Fridge',
  String? colorKey = 'fridge',
}) {
  final now = DateTime(2026, 8, 12);
  return StorageLocation(
    id: id,
    name: name,
    colorKey: colorKey,
    isBuiltIn: true,
    sortOrder: 0,
    updatedAt: now,
    syncVersion: 1,
    sourceDeviceId: 'device-1',
  );
}

Future<void> _pump(
  WidgetTester tester, {
  required InventoryEntry entry,
  required StorageLocation location,
  VoidCallback? onTap,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: ProductListTile(entry: entry, location: location, onTap: onTap),
      ),
    ),
  );
}

void main() {
  group('ProductListTile', () {
    testWidgets('shows the product name', (tester) async {
      final entry = InventoryEntry(
        item: _item(),
        status: ProductStatus.fresh,
        daysUntilExpiry: null,
      );
      await _pump(tester, entry: entry, location: _location());

      expect(find.text('Milk'), findsOneWidget);
    });

    testWidgets('shows a status dot labeled with the localized status', (
      tester,
    ) async {
      final entry = InventoryEntry(
        item: _item(),
        status: ProductStatus.expiring,
        daysUntilExpiry: 2,
      );
      await _pump(tester, entry: entry, location: _location());

      expect(find.bySemanticsLabel('Expiring'), findsOneWidget);
    });

    testWidgets('shows a location dot labeled with the localized location', (
      tester,
    ) async {
      final entry = InventoryEntry(
        item: _item(locationId: 'loc_fridge'),
        status: ProductStatus.fresh,
        daysUntilExpiry: null,
      );
      await _pump(
        tester,
        entry: entry,
        location: _location(id: 'loc_fridge', colorKey: 'fridge'),
      );

      expect(find.bySemanticsLabel('Fridge'), findsOneWidget);
    });

    testWidgets('a different status renders a different status label', (
      tester,
    ) async {
      final entry = InventoryEntry(
        item: _item(),
        status: ProductStatus.expired,
        daysUntilExpiry: -3,
      );
      await _pump(tester, entry: entry, location: _location());

      expect(find.bySemanticsLabel('Expired'), findsOneWidget);
      expect(find.bySemanticsLabel('Fresh'), findsNothing);
    });

    testWidgets('tapping the tile invokes onTap', (tester) async {
      var tapped = false;
      final entry = InventoryEntry(
        item: _item(),
        status: ProductStatus.fresh,
        daysUntilExpiry: null,
      );
      await _pump(
        tester,
        entry: entry,
        location: _location(),
        onTap: () => tapped = true,
      );

      await tester.tap(find.byType(ProductListTile));
      await tester.pump();

      expect(tapped, isTrue);
    });
  });
}
