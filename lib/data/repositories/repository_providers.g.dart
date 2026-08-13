// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'repository_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The concrete [ProductItemsRepositoryImpl], exposing the mutating methods
/// `InventoryActions` needs (`insert`, `applyChanges`, `softDelete`,
/// `restore`) that are deliberately kept off [ProductItemsRepository].

@ProviderFor(productItemsRepositoryImpl)
final productItemsRepositoryImplProvider =
    ProductItemsRepositoryImplProvider._();

/// The concrete [ProductItemsRepositoryImpl], exposing the mutating methods
/// `InventoryActions` needs (`insert`, `applyChanges`, `softDelete`,
/// `restore`) that are deliberately kept off [ProductItemsRepository].

final class ProductItemsRepositoryImplProvider
    extends
        $FunctionalProvider<
          AsyncValue<ProductItemsRepositoryImpl>,
          ProductItemsRepositoryImpl,
          FutureOr<ProductItemsRepositoryImpl>
        >
    with
        $FutureModifier<ProductItemsRepositoryImpl>,
        $FutureProvider<ProductItemsRepositoryImpl> {
  /// The concrete [ProductItemsRepositoryImpl], exposing the mutating methods
  /// `InventoryActions` needs (`insert`, `applyChanges`, `softDelete`,
  /// `restore`) that are deliberately kept off [ProductItemsRepository].
  ProductItemsRepositoryImplProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'productItemsRepositoryImplProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$productItemsRepositoryImplHash();

  @$internal
  @override
  $FutureProviderElement<ProductItemsRepositoryImpl> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ProductItemsRepositoryImpl> create(Ref ref) {
    return productItemsRepositoryImpl(ref);
  }
}

String _$productItemsRepositoryImplHash() =>
    r'e8372e0504f8624fa0cfaa107d87a7b5645f4958';

/// Read/write access to the inventory of product items.

@ProviderFor(productItemsRepository)
final productItemsRepositoryProvider = ProductItemsRepositoryProvider._();

/// Read/write access to the inventory of product items.

final class ProductItemsRepositoryProvider
    extends
        $FunctionalProvider<
          AsyncValue<ProductItemsRepository>,
          ProductItemsRepository,
          FutureOr<ProductItemsRepository>
        >
    with
        $FutureModifier<ProductItemsRepository>,
        $FutureProvider<ProductItemsRepository> {
  /// Read/write access to the inventory of product items.
  ProductItemsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'productItemsRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$productItemsRepositoryHash();

  @$internal
  @override
  $FutureProviderElement<ProductItemsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ProductItemsRepository> create(Ref ref) {
    return productItemsRepository(ref);
  }
}

String _$productItemsRepositoryHash() =>
    r'16944bdf522b15bb52a3821b08a5517320c07211';

/// Read/write access to storage locations.

@ProviderFor(locationsRepository)
final locationsRepositoryProvider = LocationsRepositoryProvider._();

/// Read/write access to storage locations.

final class LocationsRepositoryProvider
    extends
        $FunctionalProvider<
          AsyncValue<LocationsRepository>,
          LocationsRepository,
          FutureOr<LocationsRepository>
        >
    with
        $FutureModifier<LocationsRepository>,
        $FutureProvider<LocationsRepository> {
  /// Read/write access to storage locations.
  LocationsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'locationsRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$locationsRepositoryHash();

  @$internal
  @override
  $FutureProviderElement<LocationsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<LocationsRepository> create(Ref ref) {
    return locationsRepository(ref);
  }
}

String _$locationsRepositoryHash() =>
    r'40c57d566dde9cde61d1c450b833d8a1554de06b';

/// Read/write access to product categories.

@ProviderFor(categoriesRepository)
final categoriesRepositoryProvider = CategoriesRepositoryProvider._();

/// Read/write access to product categories.

final class CategoriesRepositoryProvider
    extends
        $FunctionalProvider<
          AsyncValue<CategoriesRepository>,
          CategoriesRepository,
          FutureOr<CategoriesRepository>
        >
    with
        $FutureModifier<CategoriesRepository>,
        $FutureProvider<CategoriesRepository> {
  /// Read/write access to product categories.
  CategoriesRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'categoriesRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$categoriesRepositoryHash();

  @$internal
  @override
  $FutureProviderElement<CategoriesRepository> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<CategoriesRepository> create(Ref ref) {
    return categoriesRepository(ref);
  }
}

String _$categoriesRepositoryHash() =>
    r'c3f357868be90c89e73405c36f29484b02bf4067';

/// Read access to the status rules that drive expiry classification.

@ProviderFor(statusRulesRepository)
final statusRulesRepositoryProvider = StatusRulesRepositoryProvider._();

/// Read access to the status rules that drive expiry classification.

final class StatusRulesRepositoryProvider
    extends
        $FunctionalProvider<
          AsyncValue<StatusRulesRepository>,
          StatusRulesRepository,
          FutureOr<StatusRulesRepository>
        >
    with
        $FutureModifier<StatusRulesRepository>,
        $FutureProvider<StatusRulesRepository> {
  /// Read access to the status rules that drive expiry classification.
  StatusRulesRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'statusRulesRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$statusRulesRepositoryHash();

  @$internal
  @override
  $FutureProviderElement<StatusRulesRepository> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<StatusRulesRepository> create(Ref ref) {
    return statusRulesRepository(ref);
  }
}

String _$statusRulesRepositoryHash() =>
    r'95cf59617c011840684e26d5f65185e56dbb7386';

/// Read/write access to the local Open Food Facts cache.

@ProviderFor(offProductCacheRepository)
final offProductCacheRepositoryProvider = OffProductCacheRepositoryProvider._();

/// Read/write access to the local Open Food Facts cache.

final class OffProductCacheRepositoryProvider
    extends
        $FunctionalProvider<
          OffProductCacheRepository,
          OffProductCacheRepository,
          OffProductCacheRepository
        >
    with $Provider<OffProductCacheRepository> {
  /// Read/write access to the local Open Food Facts cache.
  OffProductCacheRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'offProductCacheRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$offProductCacheRepositoryHash();

  @$internal
  @override
  $ProviderElement<OffProductCacheRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  OffProductCacheRepository create(Ref ref) {
    return offProductCacheRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OffProductCacheRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OffProductCacheRepository>(value),
    );
  }
}

String _$offProductCacheRepositoryHash() =>
    r'8ab643b38c0b41306da24183975261eba5347a32';

/// Read/write access to the single application settings row.

@ProviderFor(appSettingsRepository)
final appSettingsRepositoryProvider = AppSettingsRepositoryProvider._();

/// Read/write access to the single application settings row.

final class AppSettingsRepositoryProvider
    extends
        $FunctionalProvider<
          AppSettingsRepository,
          AppSettingsRepository,
          AppSettingsRepository
        >
    with $Provider<AppSettingsRepository> {
  /// Read/write access to the single application settings row.
  AppSettingsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appSettingsRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appSettingsRepositoryHash();

  @$internal
  @override
  $ProviderElement<AppSettingsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AppSettingsRepository create(Ref ref) {
    return appSettingsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppSettingsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppSettingsRepository>(value),
    );
  }
}

String _$appSettingsRepositoryHash() =>
    r'd3964d7fbcdf4d78974690c79eb98aa0fbb74da4';
