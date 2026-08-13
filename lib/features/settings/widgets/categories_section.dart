import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/repository_providers.dart';
import '../../../domain/entities/entities.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../settings_providers.dart';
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

    return repositoryAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stackTrace) =>
          Padding(padding: const EdgeInsets.all(16), child: Text('$error')),
      data: (repository) {
        final categories = categoriesAsync.value ?? const <ProductCategory>[];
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
                      );
                      if (result != null) {
                        await repository.add(
                          name: result.name,
                          offTag: result.offTag,
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
            for (final category in categories)
              ListTile(
                key: Key('settings_category_${category.id}'),
                title: Text(category.name),
                subtitle: category.offTag != null
                    ? Text(category.offTag!)
                    : null,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (category.isBuiltIn)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Chip(label: Text(l10n.settingsBuiltInBadge)),
                      ),
                    IconButton(
                      icon: const Icon(Icons.edit),
                      tooltip: l10n.actionEdit,
                      onPressed: () async {
                        final result = await showTaxonomyEditDialog(
                          context: context,
                          title: l10n.settingsEditCategory,
                          initialName: category.name,
                        );
                        if (result != null) {
                          await repository.rename(category.id, result.name);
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
              ),
          ],
        );
      },
    );
  }
}
