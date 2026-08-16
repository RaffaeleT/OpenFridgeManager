import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/repository_providers.dart';
import '../../../domain/entities/entities.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../settings_providers.dart';
import 'built_in_badge.dart';
import 'taxonomy_deletion.dart';
import 'taxonomy_edit_dialog.dart';

/// Settings section: CRUD for storage locations.
///
/// Reads live from [watchLocationsProvider] so an add/rename/remove
/// performed here is reflected immediately, and mutations always go through
/// `LocationsRepository` (never raw SQL).
class LocationsSection extends ConsumerWidget {
  const LocationsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final locationsAsync = ref.watch(watchLocationsProvider);
    final repositoryAsync = ref.watch(locationsRepositoryProvider);

    return repositoryAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stackTrace) =>
          Padding(padding: const EdgeInsets.all(16), child: Text('$error')),
      data: (repository) {
        final locations = locationsAsync.value ?? const <StorageLocation>[];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.settingsSectionLocations,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  IconButton(
                    key: const Key('settings_add_location'),
                    icon: const Icon(Icons.add),
                    tooltip: l10n.settingsAddLocation,
                    onPressed: () async {
                      final result = await showTaxonomyEditDialog(
                        context: context,
                        title: l10n.settingsAddLocation,
                      );
                      if (result != null) {
                        await repository.add(name: result.name);
                      }
                    },
                  ),
                ],
              ),
            ),
            for (final location in locations)
              ListTile(
                key: Key('settings_location_${location.id}'),
                title: Text(location.name),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (location.isBuiltIn)
                      const Padding(
                        padding: EdgeInsets.only(right: 8),
                        child: BuiltInBadge(),
                      ),
                    IconButton(
                      icon: const Icon(Icons.edit),
                      tooltip: l10n.actionEdit,
                      onPressed: () async {
                        final result = await showTaxonomyEditDialog(
                          context: context,
                          title: l10n.settingsEditLocation,
                          initialName: location.name,
                        );
                        if (result != null) {
                          await repository.rename(location.id, result.name);
                        }
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline),
                      tooltip: l10n.settingsDeleteAction,
                      onPressed: () => confirmAndDeleteTaxonomyRow(
                        context: context,
                        name: location.name,
                        isBuiltIn: location.isBuiltIn,
                        countProductsIn: () =>
                            repository.countProductsIn(location.id),
                        remove: () => repository.remove(location.id),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
