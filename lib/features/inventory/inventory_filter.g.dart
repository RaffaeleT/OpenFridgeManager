// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'inventory_filter.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Holds the Inventory screen's active filter.
///
/// Shared, in-memory state (not persisted): the Overview screen's tiles set
/// this provider's state before navigating to Inventory, so tapping a tile
/// opens Inventory with the corresponding filter already applied, without a
/// router change (no query parameter/extra threaded through `AppRoutes`).

@ProviderFor(InventoryFilterNotifier)
final inventoryFilterProvider = InventoryFilterNotifierProvider._();

/// Holds the Inventory screen's active filter.
///
/// Shared, in-memory state (not persisted): the Overview screen's tiles set
/// this provider's state before navigating to Inventory, so tapping a tile
/// opens Inventory with the corresponding filter already applied, without a
/// router change (no query parameter/extra threaded through `AppRoutes`).
final class InventoryFilterNotifierProvider
    extends $NotifierProvider<InventoryFilterNotifier, InventoryFilter> {
  /// Holds the Inventory screen's active filter.
  ///
  /// Shared, in-memory state (not persisted): the Overview screen's tiles set
  /// this provider's state before navigating to Inventory, so tapping a tile
  /// opens Inventory with the corresponding filter already applied, without a
  /// router change (no query parameter/extra threaded through `AppRoutes`).
  InventoryFilterNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'inventoryFilterProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$inventoryFilterNotifierHash();

  @$internal
  @override
  InventoryFilterNotifier create() => InventoryFilterNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(InventoryFilter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<InventoryFilter>(value),
    );
  }
}

String _$inventoryFilterNotifierHash() =>
    r'bcc02aba39574a01d0f69d61da7858ea319826ab';

/// Holds the Inventory screen's active filter.
///
/// Shared, in-memory state (not persisted): the Overview screen's tiles set
/// this provider's state before navigating to Inventory, so tapping a tile
/// opens Inventory with the corresponding filter already applied, without a
/// router change (no query parameter/extra threaded through `AppRoutes`).

abstract class _$InventoryFilterNotifier extends $Notifier<InventoryFilter> {
  InventoryFilter build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<InventoryFilter, InventoryFilter>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<InventoryFilter, InventoryFilter>,
              InventoryFilter,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
