import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/repositories/repository_providers.dart';
import '../../domain/services/service_providers.dart';
import 'scan_remove_controller.dart';

part 'scan_remove_providers.g.dart';

/// Builds a [ScanRemoveController] once its repository/service dependencies
/// are available.
///
/// Mirrors `scan_providers.dart`'s `scanAddControllerProvider`: a fresh
/// instance per provider read (never `keepAlive`), created/disposed
/// alongside the [ScanPage] in remove mode.
@riverpod
Future<ScanRemoveController> scanRemoveController(Ref ref) async {
  final productItems = await ref.watch(productItemsRepositoryProvider.future);
  final statusRules = await ref.watch(statusRulesRepositoryProvider.future);
  final inventoryActions = await ref.watch(inventoryActionsProvider.future);

  final controller = ScanRemoveController(
    productItems: productItems,
    statusRules: statusRules,
    inventoryActions: inventoryActions,
  );
  ref.onDispose(controller.dispose);
  return controller;
}
