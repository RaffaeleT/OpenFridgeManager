import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/entities.dart';
import '../../domain/services/inventory_query_providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/taxonomy_labels.dart';
import '../../shared/widgets/fab_stack.dart';
import '../../shared/widgets/product_list_tile.dart';
import '../settings/settings_providers.dart';
import 'inventory_filter.dart';

/// Inventory page: the full product list, filterable by location, status and
/// category.
///
/// The active filter lives in [inventoryFilterProvider], shared with
/// the Overview screen: tapping an Overview tile sets this provider before
/// navigating here, so Inventory opens with the corresponding filter already
/// applied.
class InventoryPage extends ConsumerWidget {
  const InventoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final filter = ref.watch(inventoryFilterProvider);
    final inventoryAsync = ref.watch(watchInventoryProvider);
    // Deleted rows included, for lookups and for the filters: after a sync a
    // live product may sit in a category or location another member deleted
    // (ADR-11, D3). It stays listed, and its deleted category or location
    // stays filterable, marked as deleted.
    final locationsAsync = ref.watch(watchLocationsIncludingDeletedProvider);
    final categoriesAsync = ref.watch(watchCategoriesIncludingDeletedProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navInventory)),
      body: inventoryAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) =>
            Center(child: Text(l10n.inventoryErrorLoading)),
        data: (entries) {
          final allLocations =
              locationsAsync.value ?? const <StorageLocation>[];
          final allCategories =
              categoriesAsync.value ?? const <ProductCategory>[];
          final locationsById = {for (final loc in allLocations) loc.id: loc};
          // A deleted row is offered as a filter only while a product still
          // uses it, or while it is the active filter (set from Overview).
          final usedLocations = {
            for (final entry in entries) entry.item.locationId,
            ?filter.locationId,
          };
          final usedCategories = {
            for (final entry in entries) entry.item.categoryId,
            ?filter.categoryId,
          };
          final locations = [
            for (final location in allLocations)
              if (!location.isDeleted || usedLocations.contains(location.id))
                location,
          ];
          final categories = [
            for (final category in allCategories)
              if (!category.isDeleted || usedCategories.contains(category.id))
                category,
          ];

          final filtered =
              entries.where((entry) {
                if (filter.locationId != null &&
                    entry.item.locationId != filter.locationId) {
                  return false;
                }
                if (filter.categoryId != null &&
                    entry.item.categoryId != filter.categoryId) {
                  return false;
                }
                if (filter.status != null && entry.status != filter.status) {
                  return false;
                }
                return true;
              }).toList()..sort((a, b) {
                final aDays = a.daysUntilExpiry;
                final bDays = b.daysUntilExpiry;
                if (aDays == null && bDays == null) return 0;
                if (aDays == null) return 1;
                if (bDays == null) return -1;
                return aDays.compareTo(bDays);
              });

          return Column(
            children: [
              _FilterBar(
                filter: filter,
                locations: locations,
                categories: categories,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    l10n.inventoryResultCount(filtered.length),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? Center(child: Text(l10n.inventoryEmptyTitle))
                    : ListView.builder(
                        padding: EdgeInsets.only(
                          bottom: FabStack.clearanceBelowContentOf(context),
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final entry = filtered[index];
                          final location = locationsById[entry.item.locationId];
                          if (location == null) {
                            return const SizedBox.shrink();
                          }
                          return ProductListTile(
                            key: Key('inventory_item_${entry.item.id}'),
                            entry: entry,
                            location: location,
                            onTap: () => context.push('item/${entry.item.id}'),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The filter row: location / status / category dropdowns, plus a button to
/// clear every dimension at once.
class _FilterBar extends ConsumerWidget {
  const _FilterBar({
    required this.filter,
    required this.locations,
    required this.categories,
  });

  final InventoryFilter filter;
  final List<StorageLocation> locations;
  final List<ProductCategory> categories;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final notifier = ref.read(inventoryFilterProvider.notifier);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _FilterMenu<String?>(
            fieldKey: const Key('inventory_filter_location'),
            label: l10n.inventoryFilterLocation,
            value: filter.locationId,
            entries: [
              DropdownMenuEntry<String?>(
                value: null,
                label: l10n.inventoryFilterAll,
              ),
              for (final location in locations)
                DropdownMenuEntry<String?>(
                  value: location.id,
                  label: locationLabel(l10n, location),
                ),
            ],
            onSelected: notifier.setLocation,
          ),
          _FilterMenu<ProductStatus?>(
            fieldKey: const Key('inventory_filter_status'),
            label: l10n.inventoryFilterStatus,
            value: filter.status,
            entries: [
              DropdownMenuEntry<ProductStatus?>(
                value: null,
                label: l10n.inventoryFilterAll,
              ),
              for (final status in ProductStatus.values)
                DropdownMenuEntry<ProductStatus?>(
                  value: status,
                  label: _statusLabel(l10n, status),
                ),
            ],
            onSelected: notifier.setStatus,
          ),
          _FilterMenu<String?>(
            fieldKey: const Key('inventory_filter_category'),
            label: l10n.inventoryFilterCategory,
            value: filter.categoryId,
            entries: [
              DropdownMenuEntry<String?>(
                value: null,
                label: l10n.inventoryFilterAll,
              ),
              for (final category in categories)
                DropdownMenuEntry<String?>(
                  value: category.id,
                  label: categoryLabel(l10n, category),
                ),
            ],
            onSelected: notifier.setCategory,
          ),
          if (!filter.isEmpty)
            TextButton(
              key: const Key('inventory_clear_filters'),
              onPressed: notifier.clear,
              child: Text(l10n.inventoryClearFilters),
            ),
        ],
      ),
    );
  }

  String _statusLabel(AppLocalizations l10n, ProductStatus status) =>
      switch (status) {
        ProductStatus.fresh => l10n.statusFresh,
        ProductStatus.expiring => l10n.statusExpiring,
        ProductStatus.expired => l10n.statusExpired,
      };
}

/// A labelled dropdown whose label stays visible even when the value is
/// "All" (null).
///
/// [DropdownMenu] only reads `initialSelection` when created, so the widget is
/// re-keyed by the current value: external changes (Overview tile, "clear")
/// rebuild it with the right selection.
class _FilterMenu<T> extends StatelessWidget {
  const _FilterMenu({
    required this.fieldKey,
    required this.label,
    required this.value,
    required this.entries,
    required this.onSelected,
  });

  final Key fieldKey;
  final String label;
  final T value;
  final List<DropdownMenuEntry<T>> entries;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return KeyedSubtree(
      key: ValueKey<Object?>(value),
      child: DropdownMenu<T>(
        key: fieldKey,
        width: 152,
        label: Text(label),
        initialSelection: value,
        requestFocusOnTap: false,
        dropdownMenuEntries: entries,
        onSelected: (selected) => onSelected(selected as T),
      ),
    );
  }
}
