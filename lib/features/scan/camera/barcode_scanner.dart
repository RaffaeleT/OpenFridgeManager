import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// The current state of a [BarcodeScanner]'s camera.
enum BarcodeScannerStatus {
  /// The camera is being initialized; no preview to show yet.
  starting,

  /// The camera is running and actively looking for a barcode.
  ready,

  /// The user denied the camera permission (but may grant it again if asked).
  permissionDenied,

  /// The user denied the camera permission permanently ("don't ask again"),
  /// so requesting it again would be a no-op: the user must enable it from
  /// the system settings.
  permissionPermanentlyDenied,

  /// No camera hardware is available (e.g. most desktop/emulator setups).
  unavailable,

  /// The camera failed for a reason not covered by the above (a generic
  /// [MobileScannerException] or similar platform error).
  error,
}

/// A single barcode detection event.
class BarcodeDetection {
  /// Creates a detection event for [rawValue].
  const BarcodeDetection(this.rawValue);

  /// The decoded barcode payload (e.g. an EAN/UPC string).
  final String rawValue;
}

/// Abstraction over the camera/barcode-scanning hardware, so the scan flow's
/// logic (lookup, locked/edit cards, save) can be built and tested without a
/// real camera or the `mobile_scanner` platform channel.
///
/// [MobileScannerBarcodeScanner] is the real implementation, backed by the
/// `mobile_scanner` package. Tests inject [FakeBarcodeScanner] instead.
abstract interface class BarcodeScanner {
  /// The current camera status, updated as permissions are granted/denied or
  /// the camera starts/stops.
  ValueListenable<BarcodeScannerStatus> get status;

  /// Emits a [BarcodeDetection] every time a barcode is decoded.
  ///
  /// Implementations are expected to debounce repeat reads of the same code
  /// while the camera keeps it in frame (see `ScanBarcodeListener` for the
  /// policy used by the scan shell).
  Stream<BarcodeDetection> get detections;

  /// Builds the camera preview widget.
  ///
  /// Callers must keep this widget mounted across every [status], not just
  /// [BarcodeScannerStatus.ready]: implementations backed by a platform view
  /// (e.g. [MobileBarcodeScanner]) require it to already be in the tree when
  /// [start] is called, and layer their own status-appropriate placeholder on
  /// top of it instead of replacing it.
  Widget buildPreview(BuildContext context);

  /// Requests the camera permission (if not already granted) and starts the
  /// camera. Safe to call multiple times.
  Future<void> start();

  /// Pauses the camera without releasing it, e.g. while the app is
  /// backgrounded.
  Future<void> pause();

  /// Resumes a paused camera.
  Future<void> resume();

  /// Releases the camera and any platform resources. Must be called exactly
  /// once, when the owning widget is disposed.
  Future<void> dispose();
}
