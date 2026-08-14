import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/ocr/mlkit_text_recognition_service.dart';
import '../../data/ocr/text_recognition_service.dart';
import '../../data/repositories/repository_providers.dart';
import '../../domain/services/service_providers.dart';
import 'scan_expiry_controller.dart';

part 'scan_expiry_providers.g.dart';

/// The [TextRecognitionService] used by the scan page in production.
///
/// A new instance per provider read (not `keepAlive`), since
/// [MlkitTextRecognitionService] owns a native ML Kit [TextRecognizer] that
/// must be released with `close()` once the scan page using it is disposed,
/// mirroring `barcodeScannerProvider`'s lifecycle.
@riverpod
TextRecognitionService textRecognitionService(Ref ref) {
  final service = MlkitTextRecognitionService();
  ref.onDispose(() {
    unawaited(service.close());
  });
  return service;
}

/// Builds a [ScanExpiryController] once its repository/service dependencies
/// are available.
///
/// Mirrors `scan_remove_providers.dart`'s `scanRemoveControllerProvider`: a
/// fresh instance per provider read (never `keepAlive`), created/disposed
/// alongside the [ScanPage] in expiry mode.
@riverpod
Future<ScanExpiryController> scanExpiryController(Ref ref) async {
  final productItemsRepository = await ref.watch(
    productItemsRepositoryProvider.future,
  );
  final inventoryActions = await ref.watch(inventoryActionsProvider.future);
  final textRecognition = ref.watch(textRecognitionServiceProvider);

  final controller = ScanExpiryController(
    productItemsRepository: productItemsRepository,
    inventoryActions: inventoryActions,
    textRecognitionService: textRecognition,
  );
  ref.onDispose(controller.dispose);
  return controller;
}
