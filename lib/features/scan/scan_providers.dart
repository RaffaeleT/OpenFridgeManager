import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/ocr/mlkit_text_recognition_service.dart';
import '../../data/ocr/text_recognition_service.dart';
import '../../data/off/off_providers.dart';
import '../../data/repositories/repository_providers.dart';
import '../../domain/services/service_providers.dart';
import '../settings/settings_providers.dart';
import 'camera/barcode_scanner.dart';
import 'camera/mobile_barcode_scanner.dart';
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

/// The [TextRecognitionService] used by the scan page in production.
///
/// A new instance per provider read (not `keepAlive`), since
/// [MlkitTextRecognitionService] owns a native ML Kit `TextRecognizer` that
/// must be released with `close()` once the scan page using it is disposed,
/// mirroring [barcodeScanner]'s lifecycle.
@riverpod
TextRecognitionService textRecognitionService(Ref ref) {
  final service = MlkitTextRecognitionService();
  ref.onDispose(() {
    unawaited(service.close());
  });
  return service;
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
  final activeCategoryIds = {for (final category in categories) category.id};
  controller.isActiveCategory = activeCategoryIds.contains;

  // Live locations, followed with `listen` rather than `watch`: a sync may
  // change the locations in the middle of a session (ADR-11), and watching
  // them would rebuild the controller and lose the session. Until the first
  // value arrives every location counts as live, the behavior before.
  final activeLocationIds = <String>{};
  var locationsKnown = false;
  ref.listen(watchLocationsProvider, (_, next) {
    final locations = next.value;
    if (locations != null) {
      activeLocationIds
        ..clear()
        ..addAll(locations.map((location) => location.id));
      locationsKnown = true;
    }
  }, fireImmediately: true);
  controller.isActiveLocation = (locationId) =>
      !locationsKnown || activeLocationIds.contains(locationId);

  ref.onDispose(controller.dispose);
  return controller;
}
