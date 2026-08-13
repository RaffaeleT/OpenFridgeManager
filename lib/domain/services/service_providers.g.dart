// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'service_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The stateless service that derives [ProductStatus] from an expiry date.

@ProviderFor(expiryStatusService)
final expiryStatusServiceProvider = ExpiryStatusServiceProvider._();

/// The stateless service that derives [ProductStatus] from an expiry date.

final class ExpiryStatusServiceProvider
    extends
        $FunctionalProvider<
          ExpiryStatusService,
          ExpiryStatusService,
          ExpiryStatusService
        >
    with $Provider<ExpiryStatusService> {
  /// The stateless service that derives [ProductStatus] from an expiry date.
  ExpiryStatusServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'expiryStatusServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$expiryStatusServiceHash();

  @$internal
  @override
  $ProviderElement<ExpiryStatusService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ExpiryStatusService create(Ref ref) {
    return expiryStatusService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ExpiryStatusService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ExpiryStatusService>(value),
    );
  }
}

String _$expiryStatusServiceHash() =>
    r'542685b4a7c23bf078760dd9d5aa1fdd6f58f7b8';

/// Aggregate inventory queries for Home, Overview and Inventory.

@ProviderFor(inventoryQueryService)
final inventoryQueryServiceProvider = InventoryQueryServiceProvider._();

/// Aggregate inventory queries for Home, Overview and Inventory.

final class InventoryQueryServiceProvider
    extends
        $FunctionalProvider<
          AsyncValue<InventoryQueryService>,
          InventoryQueryService,
          FutureOr<InventoryQueryService>
        >
    with
        $FutureModifier<InventoryQueryService>,
        $FutureProvider<InventoryQueryService> {
  /// Aggregate inventory queries for Home, Overview and Inventory.
  InventoryQueryServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'inventoryQueryServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$inventoryQueryServiceHash();

  @$internal
  @override
  $FutureProviderElement<InventoryQueryService> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<InventoryQueryService> create(Ref ref) {
    return inventoryQueryService(ref);
  }
}

String _$inventoryQueryServiceHash() =>
    r'db7fe600a71dc45982b4b6c19a2cf3c546d97671';

/// The single point of mutation for the inventory (add / remove / setExpiry /
/// update, with undo support for remove).

@ProviderFor(inventoryActions)
final inventoryActionsProvider = InventoryActionsProvider._();

/// The single point of mutation for the inventory (add / remove / setExpiry /
/// update, with undo support for remove).

final class InventoryActionsProvider
    extends
        $FunctionalProvider<
          AsyncValue<InventoryActions>,
          InventoryActions,
          FutureOr<InventoryActions>
        >
    with $FutureModifier<InventoryActions>, $FutureProvider<InventoryActions> {
  /// The single point of mutation for the inventory (add / remove / setExpiry /
  /// update, with undo support for remove).
  InventoryActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'inventoryActionsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$inventoryActionsHash();

  @$internal
  @override
  $FutureProviderElement<InventoryActions> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<InventoryActions> create(Ref ref) {
    return inventoryActions(ref);
  }
}

String _$inventoryActionsHash() => r'bfba210c3bad71c2497d4f8cbc372c214460d004';
