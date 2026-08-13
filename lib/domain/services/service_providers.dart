import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/repositories/repository_providers.dart';
import 'expiry_status_service.dart';
import 'inventory_actions.dart';
import 'inventory_query_service.dart';

part 'service_providers.g.dart';

/// The stateless service that derives [ProductStatus] from an expiry date.
@Riverpod(keepAlive: true)
ExpiryStatusService expiryStatusService(Ref ref) => const ExpiryStatusService();

/// Aggregate inventory queries for Home, Overview and Inventory.
@Riverpod(keepAlive: true)
Future<InventoryQueryService> inventoryQueryService(Ref ref) async {
  return InventoryQueryService(
    productItems: await ref.watch(productItemsRepositoryProvider.future),
    locations: await ref.watch(locationsRepositoryProvider.future),
    categories: await ref.watch(categoriesRepositoryProvider.future),
    statusRules: await ref.watch(statusRulesRepositoryProvider.future),
    expiryStatusService: ref.watch(expiryStatusServiceProvider),
  );
}

/// The single point of mutation for the inventory (add / remove / setExpiry /
/// update, with undo support for remove).
@Riverpod(keepAlive: true)
Future<InventoryActions> inventoryActions(Ref ref) async {
  final repository = await ref.watch(productItemsRepositoryImplProvider.future);
  return InventoryActions(repository);
}
