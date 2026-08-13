import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../domain/repositories/app_settings_repository.dart';
import '../../domain/repositories/categories_repository.dart';
import '../../domain/repositories/locations_repository.dart';
import '../../domain/repositories/off_product_cache_repository.dart';
import '../../domain/repositories/product_items_repository.dart';
import '../../domain/repositories/status_rules_repository.dart';
import '../db/database_providers.dart';
import 'app_settings_repository_impl.dart';
import 'categories_repository_impl.dart';
import 'device_id_provider.dart';
import 'locations_repository_impl.dart';
import 'off_product_cache_repository_impl.dart';
import 'product_items_repository_impl.dart';
import 'status_rules_repository_impl.dart';

part 'repository_providers.g.dart';

/// The concrete [ProductItemsRepositoryImpl], exposing the mutating methods
/// `InventoryActions` needs (`insert`, `applyChanges`, `softDelete`,
/// `restore`) that are deliberately kept off [ProductItemsRepository].
@Riverpod(keepAlive: true)
Future<ProductItemsRepositoryImpl> productItemsRepositoryImpl(Ref ref) async {
  final db = ref.watch(databaseProvider);
  final deviceId = await ref.watch(deviceIdProvider.future);
  return ProductItemsRepositoryImpl(db.productItemsDao, deviceId: deviceId);
}

/// Read/write access to the inventory of product items.
@Riverpod(keepAlive: true)
Future<ProductItemsRepository> productItemsRepository(Ref ref) =>
    ref.watch(productItemsRepositoryImplProvider.future);

/// Read/write access to storage locations.
@Riverpod(keepAlive: true)
Future<LocationsRepository> locationsRepository(Ref ref) async {
  final db = ref.watch(databaseProvider);
  final deviceId = await ref.watch(deviceIdProvider.future);
  return LocationsRepositoryImpl(db.locationsDao, deviceId: deviceId);
}

/// Read/write access to product categories.
@Riverpod(keepAlive: true)
Future<CategoriesRepository> categoriesRepository(Ref ref) async {
  final db = ref.watch(databaseProvider);
  final deviceId = await ref.watch(deviceIdProvider.future);
  return CategoriesRepositoryImpl(db.categoriesDao, deviceId: deviceId);
}

/// Read access to the status rules that drive expiry classification.
@Riverpod(keepAlive: true)
Future<StatusRulesRepository> statusRulesRepository(Ref ref) async {
  final db = ref.watch(databaseProvider);
  final deviceId = await ref.watch(deviceIdProvider.future);
  return StatusRulesRepositoryImpl(db.statusRulesDao, deviceId: deviceId);
}

/// Read/write access to the local Open Food Facts cache.
@Riverpod(keepAlive: true)
OffProductCacheRepository offProductCacheRepository(Ref ref) {
  final db = ref.watch(databaseProvider);
  return OffProductCacheRepositoryImpl(db.offProductCacheDao);
}

/// Read/write access to the single application settings row.
@Riverpod(keepAlive: true)
AppSettingsRepository appSettingsRepository(Ref ref) {
  final db = ref.watch(databaseProvider);
  return AppSettingsRepositoryImpl(db.appSettingsDao);
}
