// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'inventory_query_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Watches the inventory, re-classified by [ExpiryStatusService] whenever
/// either the products or the active status rules change.
///
/// This is what the reactive screens (Home, Overview, Inventory) watch: a
/// combined stream of the product items and status rules repositories'
/// `watchAll()` (never the DAOs directly), so that editing the "expiring"
/// threshold in Settings immediately re-classifies the whole inventory
/// without a manual refresh.

@ProviderFor(watchInventory)
final watchInventoryProvider = WatchInventoryProvider._();

/// Watches the inventory, re-classified by [ExpiryStatusService] whenever
/// either the products or the active status rules change.
///
/// This is what the reactive screens (Home, Overview, Inventory) watch: a
/// combined stream of the product items and status rules repositories'
/// `watchAll()` (never the DAOs directly), so that editing the "expiring"
/// threshold in Settings immediately re-classifies the whole inventory
/// without a manual refresh.

final class WatchInventoryProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<InventoryEntry>>,
          List<InventoryEntry>,
          Stream<List<InventoryEntry>>
        >
    with
        $FutureModifier<List<InventoryEntry>>,
        $StreamProvider<List<InventoryEntry>> {
  /// Watches the inventory, re-classified by [ExpiryStatusService] whenever
  /// either the products or the active status rules change.
  ///
  /// This is what the reactive screens (Home, Overview, Inventory) watch: a
  /// combined stream of the product items and status rules repositories'
  /// `watchAll()` (never the DAOs directly), so that editing the "expiring"
  /// threshold in Settings immediately re-classifies the whole inventory
  /// without a manual refresh.
  WatchInventoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'watchInventoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$watchInventoryHash();

  @$internal
  @override
  $StreamProviderElement<List<InventoryEntry>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<InventoryEntry>> create(Ref ref) {
    return watchInventory(ref);
  }
}

String _$watchInventoryHash() => r'30b59141ef8db013be11c4a4040543b88e2f99c4';

/// Products expiring soonest, for the Home screen.
///
/// Derived from [watchInventoryProvider]; see
/// [InventoryQueryService.expiringSoon] for the ordering/inclusion rules.
///
/// Exposed as an [AsyncValue] (rather than a raw `Stream`) because that is
/// what a derived, non-stream provider watching another asynchronous
/// provider naturally produces in Riverpod 3: `ref.watch` on a
/// `@Riverpod`-generated stream provider yields its `AsyncValue<T>`, not the
/// underlying `Stream<T>`, so widgets consume this the same way they consume
/// [watchInventoryProvider] itself (`.when(...)`).

@ProviderFor(watchExpiringSoon)
final watchExpiringSoonProvider = WatchExpiringSoonFamily._();

/// Products expiring soonest, for the Home screen.
///
/// Derived from [watchInventoryProvider]; see
/// [InventoryQueryService.expiringSoon] for the ordering/inclusion rules.
///
/// Exposed as an [AsyncValue] (rather than a raw `Stream`) because that is
/// what a derived, non-stream provider watching another asynchronous
/// provider naturally produces in Riverpod 3: `ref.watch` on a
/// `@Riverpod`-generated stream provider yields its `AsyncValue<T>`, not the
/// underlying `Stream<T>`, so widgets consume this the same way they consume
/// [watchInventoryProvider] itself (`.when(...)`).

final class WatchExpiringSoonProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<InventoryEntry>>,
          AsyncValue<List<InventoryEntry>>,
          AsyncValue<List<InventoryEntry>>
        >
    with $Provider<AsyncValue<List<InventoryEntry>>> {
  /// Products expiring soonest, for the Home screen.
  ///
  /// Derived from [watchInventoryProvider]; see
  /// [InventoryQueryService.expiringSoon] for the ordering/inclusion rules.
  ///
  /// Exposed as an [AsyncValue] (rather than a raw `Stream`) because that is
  /// what a derived, non-stream provider watching another asynchronous
  /// provider naturally produces in Riverpod 3: `ref.watch` on a
  /// `@Riverpod`-generated stream provider yields its `AsyncValue<T>`, not the
  /// underlying `Stream<T>`, so widgets consume this the same way they consume
  /// [watchInventoryProvider] itself (`.when(...)`).
  WatchExpiringSoonProvider._({
    required WatchExpiringSoonFamily super.from,
    required int? super.argument,
  }) : super(
         retry: null,
         name: r'watchExpiringSoonProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$watchExpiringSoonHash();

  @override
  String toString() {
    return r'watchExpiringSoonProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<AsyncValue<List<InventoryEntry>>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AsyncValue<List<InventoryEntry>> create(Ref ref) {
    final argument = this.argument as int?;
    return watchExpiringSoon(ref, limit: argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<List<InventoryEntry>> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<List<InventoryEntry>>>(
        value,
      ),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is WatchExpiringSoonProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$watchExpiringSoonHash() => r'39fdf29e940cd01400f8d3e8520840ced03112bb';

/// Products expiring soonest, for the Home screen.
///
/// Derived from [watchInventoryProvider]; see
/// [InventoryQueryService.expiringSoon] for the ordering/inclusion rules.
///
/// Exposed as an [AsyncValue] (rather than a raw `Stream`) because that is
/// what a derived, non-stream provider watching another asynchronous
/// provider naturally produces in Riverpod 3: `ref.watch` on a
/// `@Riverpod`-generated stream provider yields its `AsyncValue<T>`, not the
/// underlying `Stream<T>`, so widgets consume this the same way they consume
/// [watchInventoryProvider] itself (`.when(...)`).

final class WatchExpiringSoonFamily extends $Family
    with $FunctionalFamilyOverride<AsyncValue<List<InventoryEntry>>, int?> {
  WatchExpiringSoonFamily._()
    : super(
        retry: null,
        name: r'watchExpiringSoonProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Products expiring soonest, for the Home screen.
  ///
  /// Derived from [watchInventoryProvider]; see
  /// [InventoryQueryService.expiringSoon] for the ordering/inclusion rules.
  ///
  /// Exposed as an [AsyncValue] (rather than a raw `Stream`) because that is
  /// what a derived, non-stream provider watching another asynchronous
  /// provider naturally produces in Riverpod 3: `ref.watch` on a
  /// `@Riverpod`-generated stream provider yields its `AsyncValue<T>`, not the
  /// underlying `Stream<T>`, so widgets consume this the same way they consume
  /// [watchInventoryProvider] itself (`.when(...)`).

  WatchExpiringSoonProvider call({int? limit}) =>
      WatchExpiringSoonProvider._(argument: limit, from: this);

  @override
  String toString() => r'watchExpiringSoonProvider';
}

/// Counts of non-deleted products per derived [ProductStatus], for the
/// Overview tiles.

@ProviderFor(watchStatusCounts)
final watchStatusCountsProvider = WatchStatusCountsProvider._();

/// Counts of non-deleted products per derived [ProductStatus], for the
/// Overview tiles.

final class WatchStatusCountsProvider
    extends
        $FunctionalProvider<
          AsyncValue<StatusCounts>,
          AsyncValue<StatusCounts>,
          AsyncValue<StatusCounts>
        >
    with $Provider<AsyncValue<StatusCounts>> {
  /// Counts of non-deleted products per derived [ProductStatus], for the
  /// Overview tiles.
  WatchStatusCountsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'watchStatusCountsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$watchStatusCountsHash();

  @$internal
  @override
  $ProviderElement<AsyncValue<StatusCounts>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AsyncValue<StatusCounts> create(Ref ref) {
    return watchStatusCounts(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<StatusCounts> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<StatusCounts>>(value),
    );
  }
}

String _$watchStatusCountsHash() => r'be0941dc4e80f25dd1449274955d7baf9d31af33';
