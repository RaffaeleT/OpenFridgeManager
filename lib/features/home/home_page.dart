import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/entities.dart';
import '../../domain/services/inventory_query_providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/widgets/fab_stack.dart';
import '../../shared/widgets/product_list_tile.dart';
import '../settings/settings_providers.dart';

/// Landing page: products expiring soon, nearest expiry first.
///
/// Backed by [watchExpiringSoonProvider] (itself derived from
/// [watchInventoryProvider]), so the list re-classifies immediately whenever
/// the underlying products or the "expiring" threshold change.
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final entriesAsync = ref.watch(watchExpiringSoonProvider());
    // Deleted locations included: after a sync a live product may sit in a
    // location another member deleted (ADR-11, D3), and it must stay visible.
    final locationsAsync = ref.watch(watchLocationsIncludingDeletedProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navHome)),
      body: entriesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) =>
            Center(child: Text(l10n.homeErrorLoading)),
        data: (entries) {
          if (entries.isEmpty) {
            return Center(child: Text(l10n.homeEmptyTitle));
          }
          final locations = locationsAsync.value ?? const <StorageLocation>[];
          final locationsById = {for (final loc in locations) loc.id: loc};

          return ListView.builder(
            padding: EdgeInsets.only(
              bottom: FabStack.clearanceBelowContentOf(context),
            ),
            itemCount: entries.length,
            itemBuilder: (context, index) {
              final entry = entries[index];
              final location = locationsById[entry.item.locationId];
              if (location == null) {
                return const SizedBox.shrink();
              }
              return ProductListTile(
                key: Key('home_item_${entry.item.id}'),
                entry: entry,
                location: location,
                onTap: () => context.push('item/${entry.item.id}'),
              );
            },
          );
        },
      ),
    );
  }
}
