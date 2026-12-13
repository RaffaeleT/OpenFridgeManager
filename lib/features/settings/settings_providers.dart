import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/repositories/repository_providers.dart';
import '../../domain/entities/entities.dart';

part 'settings_providers.g.dart';

/// Watches the single application settings row.
///
/// A dedicated `@riverpod` stream provider, rather than a `StreamBuilder`
/// created ad hoc inside a widget's `build`: Riverpod owns the subscription
/// and disposes it deterministically together with the provider, which keeps
/// the Settings screen consistent with the rest of the app (see
/// `inventory_query_providers.dart`) and avoids re-subscribing to a brand new
/// `watchSettings()` stream on every rebuild.
@riverpod
Stream<AppSettings?> watchAppSettings(Ref ref) {
  final repository = ref.watch(appSettingsRepositoryProvider);
  return repository.watchSettings();
}

/// Watches the active storage locations, ordered for display.
@riverpod
Stream<List<StorageLocation>> watchLocations(Ref ref) async* {
  final repository = await ref.watch(locationsRepositoryProvider.future);
  yield* repository.watchAll();
}

/// Watches the active product categories, ordered for display.
@riverpod
Stream<List<ProductCategory>> watchCategories(Ref ref) async* {
  final repository = await ref.watch(categoriesRepositoryProvider.future);
  yield* repository.watchAll();
}

/// Watches every storage location, deleted ones included, ordered for
/// display.
///
/// For resolving a product's location by id: after a sync a live product may
/// sit in a location another member deleted (ADR-11, D3). Screens show it
/// under its last name, marked as deleted, rather than hiding the product;
/// the choices offered to the user still come from [watchLocations].
@riverpod
Stream<List<StorageLocation>> watchLocationsIncludingDeleted(Ref ref) async* {
  final repository = await ref.watch(locationsRepositoryProvider.future);
  yield* repository.watchAllIncludingDeleted();
}

/// Watches every product category, deleted ones included, ordered for
/// display. See [watchLocationsIncludingDeleted].
@riverpod
Stream<List<ProductCategory>> watchCategoriesIncludingDeleted(Ref ref) async* {
  final repository = await ref.watch(categoriesRepositoryProvider.future);
  yield* repository.watchAllIncludingDeleted();
}

/// Watches the active status rules, ordered for display.
///
/// The same stream `ExpiryStatusService`'s callers observe (see ADR-02), so
/// editing the "expiring" threshold here re-classifies the whole inventory
/// immediately, without a restart.
@riverpod
Stream<List<StatusRule>> watchStatusRules(Ref ref) async* {
  final repository = await ref.watch(statusRulesRepositoryProvider.future);
  yield* repository.watchAll();
}
