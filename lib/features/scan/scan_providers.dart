import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/off/off_lookup_service.dart';
import '../../data/off/off_providers.dart';
import '../../domain/services/inventory_actions.dart';
import '../../domain/services/service_providers.dart';
import '../settings/settings_providers.dart';
import 'camera/barcode_scanner.dart';
import 'camera/mobile_barcode_scanner.dart';
import 'scan_add_controller.dart';
import 'scan_expiry_providers.dart';

part 'scan_providers.g.dart';

/// The [BarcodeScanner] used by the scan page in production.
///
/// A new instance per provider read, since the scanner owns a real camera
/// controller/session that must be created and disposed alongside the
/// [ScanPage] that reads this provider; kept out of `keepAlive: true` for
/// exactly that reason (see `ScanPage`'s `ref.dispose` hook).
@riverpod
BarcodeScanner barcodeScanner(Ref ref) {
  final scanner = MobileBarcodeScanner();
  ref.onDispose(() {
    unawaited(scanner.dispose());
  });
  return scanner;
}

/// Builds a [ScanAddController] once [OffLookupService] and
/// [InventoryActions] are available, wired with the category mapper used to
/// resolve a scanned product's OFF category tag onto this app's built-in
/// category id.
@riverpod
Future<ScanAddController> scanAddController(Ref ref) async {
  final lookupService = ref.watch(offLookupServiceProvider);
  final inventoryActions = await ref.watch(inventoryActionsProvider.future);
  final categories = await ref.watch(watchCategoriesProvider.future);
  final textRecognition = ref.watch(textRecognitionServiceProvider);

  final controller = ScanAddController(
    lookupService: lookupService,
    inventoryActions: inventoryActions,
    textRecognitionService: textRecognition,
  );
  final categoriesByOffTag = {
    for (final category in categories)
      if (category.offTag != null) category.offTag!: category.id,
  };
  controller.categoryIdForOffTag = (offTag) => categoriesByOffTag[offTag];

  final defaultLocationByCategoryId = {
    for (final category in categories)
      if (category.defaultLocationId != null)
        category.id: category.defaultLocationId!,
  };
  controller.defaultLocationIdForCategory = (categoryId) =>
      defaultLocationByCategoryId[categoryId];

  ref.onDispose(controller.dispose);
  return controller;
}

// The [ScanExpiryController] provider for the expiry scan flow lives in
// `scan_expiry_providers.dart` (see `ScanExpiryBody`), mirroring how
// `scan_remove_providers.dart` keeps T9's providers separate from this file.
// `textRecognitionServiceProvider` is also defined there, but is reused above
// by `scanAddController` rather than duplicated here.
