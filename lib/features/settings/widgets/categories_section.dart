import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/repository_providers.dart';
import '../../../domain/entities/entities.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../settings_providers.dart';
import 'built_in_badge.dart';
import 'taxonomy_deletion.dart';
import 'taxonomy_edit_dialog.dart';

/// Settings section: CRUD for product categories.
///
/// Reads live from [watchCategoriesProvider] so an add/rename/remove
/// performed here is reflected immediately, and mutations always go through
/// `CategoriesRepository` (never raw SQL).
class CategoriesSection extends ConsumerWidget {
  const CategoriesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final categoriesAsync = ref.watch(watchCategoriesProvider);
    final repositoryAsync = ref.watch(categoriesRepositoryProvider);
    final locationsAsync = ref.watch(watchLocationsProvider);

    return repositoryAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stackTrace) =>
          Padding(padding: const EdgeInsets.all(16), child: Text('$error')),
      data: (repository) {
        final categories = categoriesAsync.value ?? const <ProductCategory>[];
        final locations = locationsAsync.value ?? const <StorageLocation>[];
        final locationNameById = {
          for (final location in locations) location.id: location.name,
        };
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.settingsSectionCategories,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  IconButton(
                    key: const Key('settings_add_category'),
                    icon: const Icon(Icons.add),
                    tooltip: l10n.settingsAddCategory,
                    onPressed: () async {
                      final result = await showTaxonomyEditDialog(
                        context: context,
                        title: l10n.settingsAddCategory,
                        showOffTag: true,
                        locations: locations,
                      );
                      if (result != null) {
                        await repository.add(
                          name: result.name,
                          offTag: result.offTag,
                          defaultLocationId: result.defaultLocationId,
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
            for (final category in categories)
              Padding(
                key: Key('settings_category_${category.id}'),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (_categorySubtitle(category, locationNameById)
                            case final subtitle?)
                          Expanded(
                            child: Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          )
                        else
                          const Spacer(),
                        if (category.isBuiltIn)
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
                              title: l10n.settingsEditCategory,
                              initialName: category.name,
                              locations: locations,
                              initialDefaultLocationId:
                                  category.defaultLocationId,
                            );
                            if (result != null) {
                              await repository.rename(category.id, result.name);
                              await repository.setDefaultLocation(
                                category.id,
                                result.defaultLocationId,
                              );
                            }
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline),
                          tooltip: l10n.settingsDeleteAction,
                          onPressed: () => confirmAndDeleteTaxonomyRow(
                            context: context,
                            name: category.name,
                            isBuiltIn: category.isBuiltIn,
                            countProductsIn: () =>
                                repository.countProductsIn(category.id),
                            remove: () => repository.remove(category.id),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  /// The small text shown under a category's name: its OFF tag and/or its
  /// default location's name, or `null` when neither is set.
  String? _categorySubtitle(
    ProductCategory category,
    Map<String, String> locationNameById,
  ) {
    final parts = [
      if (category.offTag != null) category.offTag!,
      if (category.defaultLocationId != null)
        locationNameById[category.defaultLocationId] ??
            category.defaultLocationId!,
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }
}
