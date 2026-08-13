import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'barcode_scanner.dart';

/// In-memory [BarcodeScanner] used by widget tests, since `mobile_scanner`
/// needs a real camera/platform channel it does not have in `flutter_test`.
///
/// Exposed from `lib/` (rather than under `test/`) so both this app's tests
/// and any future manual/demo harness can depend on it without reaching into
/// the test tree.
class FakeBarcodeScanner implements BarcodeScanner {
  /// Creates a fake scanner, ready by default so tests do not need to call
  /// [start] before emitting a barcode.
  FakeBarcodeScanner({
    BarcodeScannerStatus initialStatus = BarcodeScannerStatus.ready,
  }) : _status = ValueNotifier(initialStatus);

  final ValueNotifier<BarcodeScannerStatus> _status;
  final StreamController<BarcodeDetection> _detectionsController =
      StreamController<BarcodeDetection>.broadcast();

  /// Number of times [start] was called.
  int startCallCount = 0;

  /// Number of times [pause] was called.
  int pauseCallCount = 0;

  /// Number of times [resume] was called.
  int resumeCallCount = 0;

  /// Whether [dispose] was called; a disposed fake still tolerates a second
  /// [dispose] call, matching the real controller's contract.
  bool isDisposed = false;

  @override
  ValueListenable<BarcodeScannerStatus> get status => _status;

  @override
  Stream<BarcodeDetection> get detections => _detectionsController.stream;

  /// Test hook: simulates the camera decoding [rawValue].
  void emit(String rawValue) {
    _detectionsController.add(BarcodeDetection(rawValue));
  }

  /// Test hook: simulates a status change (e.g. permission denied).
  void setStatus(BarcodeScannerStatus newStatus) {
    _status.value = newStatus;
  }

  @override
  Widget buildPreview(BuildContext context) =>
      const ColoredBox(color: Colors.black);

  @override
  Future<void> start() async {
    startCallCount++;
  }

  @override
  Future<void> pause() async {
    pauseCallCount++;
  }

  @override
  Future<void> resume() async {
    resumeCallCount++;
  }

  @override
  Future<void> dispose() async {
    isDisposed = true;
    await _detectionsController.close();
  }
}
