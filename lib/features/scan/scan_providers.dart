import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/off/off_lookup_service.dart';
import '../../data/off/off_providers.dart';
import '../../data/repositories/repository_providers.dart';
import '../../domain/services/inventory_actions.dart';
import '../../domain/services/service_providers.dart';
import '../settings/settings_providers.dart';
import 'camera/barcode_scanner.dart';
import 'camera/mobile_barcode_scanner.dart';
import 'scan_add_controller.dart';
import 'scan_expiry_providers.dart';
import 'scan_session_controller.dart';
import 'scan_session_state.dart';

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

/// Builds the [ScanSessionController] for the mode-less scan screen (ADR-10),
/// wired to the same barcode scanner the preview renders and to the category
/// mappings the auto-add needs.
///
/// Parameterized by [intent] — the `intent=add|remove` query parameter — which
/// is an **orientation, not a mode**: it only decides which verb the panel
/// leads with. A separate provider instance per intent is therefore harmless
/// and, more importantly, correct: navigating from the `−` FAB while a
/// session opened from the main FAB is still alive must not silently reuse
/// the other one's focus.
///
/// A fresh instance per read (never `keepAlive`), created and disposed with
/// the scan page, exactly like the three controllers it replaces. Disposing
/// it is what cancels its barcode subscription, so the `ref.onDispose` below
/// is load-bearing rather than tidiness.
@riverpod
Future<ScanSessionController> scanSessionController(
  Ref ref,
  ScanIntent intent,
) async {
  final inventoryActions = await ref.watch(inventoryActionsProvider.future);
  final productItems = await ref.watch(productItemsRepositoryProvider.future);
  final lookupService = ref.watch(offLookupServiceProvider);
  final textRecognition = ref.watch(textRecognitionServiceProvider);
  final categories = await ref.watch(watchCategoriesProvider.future);
  final scanner = ref.watch(barcodeScannerProvider);

  final controller = ScanSessionController(
    inventoryActions: inventoryActions,
    productItems: productItems,
    lookupService: lookupService,
    textRecognitionService: textRecognition,
    scanner: scanner,
    intent: intent,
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
