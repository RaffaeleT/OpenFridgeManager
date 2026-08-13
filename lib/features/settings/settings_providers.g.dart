// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'settings_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Watches the single application settings row.
///
/// A dedicated `@riverpod` stream provider, rather than a `StreamBuilder`
/// created ad hoc inside a widget's `build`: Riverpod owns the subscription
/// and disposes it deterministically together with the provider, which keeps
/// the Settings screen consistent with the rest of the app (see
/// `inventory_query_providers.dart`) and avoids re-subscribing to a brand new
/// `watchSettings()` stream on every rebuild.

@ProviderFor(watchAppSettings)
final watchAppSettingsProvider = WatchAppSettingsProvider._();

/// Watches the single application settings row.
///
/// A dedicated `@riverpod` stream provider, rather than a `StreamBuilder`
/// created ad hoc inside a widget's `build`: Riverpod owns the subscription
/// and disposes it deterministically together with the provider, which keeps
/// the Settings screen consistent with the rest of the app (see
/// `inventory_query_providers.dart`) and avoids re-subscribing to a brand new
/// `watchSettings()` stream on every rebuild.

final class WatchAppSettingsProvider
    extends
        $FunctionalProvider<
          AsyncValue<AppSettings?>,
          AppSettings?,
          Stream<AppSettings?>
        >
    with $FutureModifier<AppSettings?>, $StreamProvider<AppSettings?> {
  /// Watches the single application settings row.
  ///
  /// A dedicated `@riverpod` stream provider, rather than a `StreamBuilder`
  /// created ad hoc inside a widget's `build`: Riverpod owns the subscription
  /// and disposes it deterministically together with the provider, which keeps
  /// the Settings screen consistent with the rest of the app (see
  /// `inventory_query_providers.dart`) and avoids re-subscribing to a brand new
  /// `watchSettings()` stream on every rebuild.
  WatchAppSettingsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'watchAppSettingsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$watchAppSettingsHash();

  @$internal
  @override
  $StreamProviderElement<AppSettings?> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<AppSettings?> create(Ref ref) {
    return watchAppSettings(ref);
  }
}

String _$watchAppSettingsHash() => r'284843f7e7a1b7472c65263efb210abb9e40adb4';

/// Watches the active storage locations, ordered for display.

@ProviderFor(watchLocations)
final watchLocationsProvider = WatchLocationsProvider._();

/// Watches the active storage locations, ordered for display.

final class WatchLocationsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<StorageLocation>>,
          List<StorageLocation>,
          Stream<List<StorageLocation>>
        >
    with
        $FutureModifier<List<StorageLocation>>,
        $StreamProvider<List<StorageLocation>> {
  /// Watches the active storage locations, ordered for display.
  WatchLocationsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'watchLocationsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$watchLocationsHash();

  @$internal
  @override
  $StreamProviderElement<List<StorageLocation>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<StorageLocation>> create(Ref ref) {
    return watchLocations(ref);
  }
}

String _$watchLocationsHash() => r'57f762a64cbdc83da16868fa18073bc2a45f6059';

/// Watches the active product categories, ordered for display.

@ProviderFor(watchCategories)
final watchCategoriesProvider = WatchCategoriesProvider._();

/// Watches the active product categories, ordered for display.

final class WatchCategoriesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ProductCategory>>,
          List<ProductCategory>,
          Stream<List<ProductCategory>>
        >
    with
        $FutureModifier<List<ProductCategory>>,
        $StreamProvider<List<ProductCategory>> {
  /// Watches the active product categories, ordered for display.
  WatchCategoriesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'watchCategoriesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$watchCategoriesHash();

  @$internal
  @override
  $StreamProviderElement<List<ProductCategory>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<ProductCategory>> create(Ref ref) {
    return watchCategories(ref);
  }
}

String _$watchCategoriesHash() => r'1e7a79f365f8c492c098097981cfd62edb2e2c0b';

/// Watches the active status rules, ordered for display.
///
/// The same stream `ExpiryStatusService`'s callers observe (see ADR-02), so
/// editing the "expiring" threshold here re-classifies the whole inventory
/// immediately, without a restart.

@ProviderFor(watchStatusRules)
final watchStatusRulesProvider = WatchStatusRulesProvider._();

/// Watches the active status rules, ordered for display.
///
/// The same stream `ExpiryStatusService`'s callers observe (see ADR-02), so
/// editing the "expiring" threshold here re-classifies the whole inventory
/// immediately, without a restart.

final class WatchStatusRulesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<StatusRule>>,
          List<StatusRule>,
          Stream<List<StatusRule>>
        >
    with $FutureModifier<List<StatusRule>>, $StreamProvider<List<StatusRule>> {
  /// Watches the active status rules, ordered for display.
  ///
  /// The same stream `ExpiryStatusService`'s callers observe (see ADR-02), so
  /// editing the "expiring" threshold here re-classifies the whole inventory
  /// immediately, without a restart.
  WatchStatusRulesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'watchStatusRulesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$watchStatusRulesHash();

  @$internal
  @override
  $StreamProviderElement<List<StatusRule>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<StatusRule>> create(Ref ref) {
    return watchStatusRules(ref);
  }
}

String _$watchStatusRulesHash() => r'73123dc62fe25638ef40d9a673b87a51990d6a38';
