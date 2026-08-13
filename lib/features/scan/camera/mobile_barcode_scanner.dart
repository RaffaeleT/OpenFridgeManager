import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'barcode_scanner.dart';

/// [BarcodeScanner] backed by the `mobile_scanner` package.
///
/// # Permission handling
///
/// `mobile_scanner` requests the camera permission itself, as part of
/// [MobileScannerController.start] (the permission is declared in the
/// Android manifest; this class only reacts to the runtime outcome). A
/// denial surfaces as a [MobileScannerException] with
/// [MobileScannerErrorCode.permissionDenied] on
/// [MobileScannerController.value].error, which [_syncStatus] maps onto
/// [BarcodeScannerStatus.permissionDenied]. `mobile_scanner`'s Android/iOS
/// implementations do not currently distinguish a temporary denial from a
/// permanent ("don't ask again") one at this layer, so
/// [BarcodeScannerStatus.permissionPermanentlyDenied] is never produced by
/// this class today; the enum value exists so the UI already has a place to
/// show a "open settings" affordance if a future `mobile_scanner`/
/// `permission_handler` upgrade lets this class tell the two apart.
///
/// # Lifecycle
///
/// [dispose] disposes the underlying [MobileScannerController]; callers must
/// call it exactly once. [pause]/[resume] stop/start the camera without
/// releasing the controller, for use from `AppLifecycleListener` when the app
/// is backgrounded so the camera hardware is not held while not visible.
class MobileBarcodeScanner implements BarcodeScanner {
  /// Creates a scanner and its underlying [MobileScannerController].
  MobileBarcodeScanner()
    : _controller = MobileScannerController(
        detectionSpeed: DetectionSpeed.noDuplicates,
      ) {
    _controller.addListener(_syncStatus);
  }

  final MobileScannerController _controller;
  final ValueNotifier<BarcodeScannerStatus> _status = ValueNotifier(
    BarcodeScannerStatus.starting,
  );
  StreamController<BarcodeDetection>? _detectionsController;

  @override
  ValueListenable<BarcodeScannerStatus> get status => _status;

  @override
  Stream<BarcodeDetection> get detections {
    final controller = _detectionsController ??=
        StreamController<BarcodeDetection>.broadcast(
          onListen: _attachBarcodeSubscription,
          onCancel: () => _barcodeSubscription?.cancel(),
        );
    return controller.stream;
  }

  StreamSubscription<BarcodeCapture>? _barcodeSubscription;

  void _attachBarcodeSubscription() {
    _barcodeSubscription = _controller.barcodes.listen((capture) {
      for (final barcode in capture.barcodes) {
        final rawValue = barcode.rawValue;
        if (rawValue != null && rawValue.isNotEmpty) {
          _detectionsController?.add(BarcodeDetection(rawValue));
        }
      }
    });
  }

  void _syncStatus() {
    final value = _controller.value;
    final error = value.error;
    if (error != null) {
      _status.value = switch (error.errorCode) {
        MobileScannerErrorCode.permissionDenied =>
          BarcodeScannerStatus.permissionDenied,
        MobileScannerErrorCode.unsupported => BarcodeScannerStatus.unavailable,
        _ => BarcodeScannerStatus.error,
      };
      return;
    }
    if (value.isRunning) {
      _status.value = BarcodeScannerStatus.ready;
    } else if (!value.isInitialized) {
      _status.value = BarcodeScannerStatus.starting;
    }
  }

  @override
  Widget buildPreview(BuildContext context) =>
      MobileScanner(controller: _controller);

  @override
  Future<void> start() async {
    try {
      await _controller.start();
    } on MobileScannerException {
      // The failure is already reflected on `_controller.value.error` and
      // picked up by `_syncStatus` (registered as a listener); nothing further
      // to do here, and rethrowing would surface as an unhandled error in the
      // scan page since it has no reason to await `start()`'s future itself.
    }
  }

  @override
  Future<void> pause() => _controller.stop();

  @override
  Future<void> resume() => start();

  @override
  Future<void> dispose() async {
    _controller.removeListener(_syncStatus);
    await _barcodeSubscription?.cancel();
    await _detectionsController?.close();
    await _controller.dispose();
    _status.dispose();
  }
}
