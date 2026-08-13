import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/repositories/repository_providers.dart';
import '../entities/entities.dart';
import 'expiry_status_service.dart';
import 'inventory_query_service.dart';
import 'service_providers.dart';

part 'inventory_query_providers.g.dart';

/// Combines the latest values of [productItems] and [statusRules] into a
/// stream of [InventoryEntry] lists, re-emitting whenever either source
/// changes.
///
/// A small dependency-free "combine latest": no third-party reactive stream
/// library is pulled in just for this. Both source streams are DAO-backed
/// broadcast streams that immediately replay their current value to a new
/// listener (drift's `watch()` contract), so this never emits before it has
/// seen at least one value from each side... except when only one side has
/// emitted so far, which the `?? const []`/`?? const <StatusRule>[]` mirrors
/// are not able to represent as "not yet ready" — instead the first
/// classification is computed as soon as *both* sides have produced at least
/// one value.
Stream<List<InventoryEntry>> _watchClassifiedInventory({
  required Stream<List<ProductItem>> productItems,
  required Stream<List<StatusRule>> statusRules,
  required ExpiryStatusService expiryStatusService,
}) {
  late final StreamController<List<InventoryEntry>> controller;
  List<ProductItem>? latestItems;
  List<StatusRule>? latestRules;
  StreamSubscription<List<ProductItem>>? itemsSub;
  StreamSubscription<List<StatusRule>>? rulesSub;

  void emitIfReady() {
    final items = latestItems;
    final rules = latestRules;
    if (items == null || rules == null) {
      return;
    }
    controller.add([
      for (final item in items)
        InventoryEntry(
          item: item,
          status: expiryStatusService.resolve(
            expiryDate: item.expiryDate,
            rules: rules,
          ),
          daysUntilExpiry: expiryStatusService.daysUntilExpiry(
            expiryDate: item.expiryDate,
          ),
        ),
    ]);
  }

  controller = StreamController<List<InventoryEntry>>.broadcast(
    onListen: () {
      itemsSub = productItems.listen((items) {
        latestItems = items;
        emitIfReady();
      }, onError: controller.addError);
      rulesSub = statusRules.listen((rules) {
        latestRules = rules;
        emitIfReady();
      }, onError: controller.addError);
    },
    onCancel: () async {
      await itemsSub?.cancel();
      await rulesSub?.cancel();
    },
  );

  return controller.stream;
}

/// Watches the inventory, re-classified by [ExpiryStatusService] whenever
/// either the products or the active status rules change.
///
/// This is what the reactive screens (Home, Overview, Inventory) watch: a
/// combined stream of the product items and status rules repositories'
/// `watchAll()` (never the DAOs directly), so that editing the "expiring"
/// threshold in Settings immediately re-classifies the whole inventory
/// without a manual refresh.
@Riverpod(keepAlive: true)
Stream<List<InventoryEntry>> watchInventory(Ref ref) async* {
  final productItems = await ref.watch(productItemsRepositoryProvider.future);
  final statusRules = await ref.watch(statusRulesRepositoryProvider.future);
  final expiryStatusService = ref.watch(expiryStatusServiceProvider);

  yield* _watchClassifiedInventory(
    productItems: productItems.watchAll(),
    statusRules: statusRules.watchAll(),
    expiryStatusService: expiryStatusService,
  );
}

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
@riverpod
AsyncValue<List<InventoryEntry>> watchExpiringSoon(Ref ref, {int? limit}) {
  final inventory = ref.watch(watchInventoryProvider);
  return inventory.whenData((entries) => _expiringSoon(entries, limit));
}

List<InventoryEntry> _expiringSoon(List<InventoryEntry> entries, int? limit) {
  final soon = entries.where((e) => e.status != ProductStatus.fresh).toList()
    ..sort((a, b) => a.daysUntilExpiry!.compareTo(b.daysUntilExpiry!));
  if (limit != null && soon.length > limit) {
    return soon.sublist(0, limit);
  }
  return soon;
}

/// Counts of non-deleted products per derived [ProductStatus], for the
/// Overview tiles.
@riverpod
AsyncValue<StatusCounts> watchStatusCounts(Ref ref) {
  final inventory = ref.watch(watchInventoryProvider);
  return inventory.whenData((entries) {
    final counts = <ProductStatus, int>{
      for (final status in ProductStatus.values) status: 0,
    };
    for (final entry in entries) {
      counts.update(entry.status, (value) => value + 1, ifAbsent: () => 1);
    }
    return counts;
  });
}
