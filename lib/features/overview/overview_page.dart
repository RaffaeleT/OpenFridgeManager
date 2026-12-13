import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/entities.dart';
import '../../domain/services/inventory_query_providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/taxonomy_labels.dart';
import '../../shared/widgets/fab_stack.dart';
import '../../shared/widgets/location_dot.dart';
import '../../shared/widgets/status_dot.dart';
import '../inventory/inventory_filter.dart';
import '../settings/settings_providers.dart';

/// Overview page: summary tiles by location and by status.
///
/// Tapping a tile sets the shared [inventoryFilterProvider] to the
/// corresponding constraint and navigates to Inventory, so the counts shown
/// here can never disagree with what Inventory displays once filtered the
/// same way (both read from [watchInventoryProvider]).
class OverviewPage extends ConsumerWidget {
  const OverviewPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final inventoryAsync = ref.watch(watchInventoryProvider);
    // Deleted locations included: one still holding a product after a sync
    // (ADR-11, D3) gets a tile, marked as deleted, so the product can be
    // reached from here like any other.
    final locationsAsync = ref.watch(watchLocationsIncludingDeletedProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navOverview)),
      body: inventoryAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) =>
            Center(child: Text(l10n.overviewErrorLoading)),
        data: (entries) {
          final allLocations =
              locationsAsync.value ?? const <StorageLocation>[];
          final locationCounts = <String, int>{
            for (final loc in allLocations) loc.id: 0,
          };
          for (final entry in entries) {
            locationCounts.update(
              entry.item.locationId,
              (value) => value + 1,
              ifAbsent: () => 1,
            );
          }
          final locations = [
            for (final location in allLocations)
              if (!location.isDeleted || (locationCounts[location.id] ?? 0) > 0)
                location,
          ];
          final statusCounts = <ProductStatus, int>{
            for (final status in ProductStatus.values) status: 0,
          };
          for (final entry in entries) {
            statusCounts.update(
              entry.status,
              (value) => value + 1,
              ifAbsent: () => 1,
            );
          }

          return ListView(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              16 + FabStack.clearanceBelowContentOf(context),
            ),
            children: [
              Text(
                l10n.overviewByLocation,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final location in locations)
                    _SummaryTile(
                      key: Key('overview_location_${location.id}'),
                      label: locationLabel(l10n, location),
                      count: locationCounts[location.id] ?? 0,
                      indicator: LocationDot(location: location),
                      onTap: () {
                        ref
                            .read(inventoryFilterProvider.notifier)
                            .setLocation(location.id);
                        context.go('/inventory');
                      },
                    ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                l10n.overviewByStatus,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final status in ProductStatus.values)
                    _SummaryTile(
                      key: Key('overview_status_${status.key}'),
                      label: _statusLabel(l10n, status),
                      count: statusCounts[status] ?? 0,
                      indicator: StatusDot(status: status),
                      onTap: () {
                        ref
                            .read(inventoryFilterProvider.notifier)
                            .setStatus(status);
                        context.go('/inventory');
                      },
                    ),
                ],
              ),
            ],
          );
        },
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

/// A single summary tile showing a [label], a [count] and a colored
/// [indicator] (a [StatusDot] or [LocationDot]); tapping it invokes [onTap].
class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.label,
    required this.count,
    required this.indicator,
    required this.onTap,
    super.key,
  });

  final String label;
  final int count;
  final Widget indicator;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  indicator,
                  const SizedBox(width: 8),
                  Text(label, style: Theme.of(context).textTheme.bodyMedium),
                ],
              ),
              const SizedBox(height: 4),
              Text('$count', style: Theme.of(context).textTheme.headlineSmall),
            ],
          ),
        ),
      ),
    );
  }
}
