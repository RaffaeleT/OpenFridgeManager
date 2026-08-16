import 'package:image_picker/image_picker.dart';

import 'barcode_scanner.dart';

/// Signature of a still-photo capture: returns the file path of the captured
/// photo, or `null` when no usable photo was produced.
///
/// `null` deliberately covers *every* non-success outcome — the user backed
/// out of the camera app, the camera permission was refused, the platform
/// channel failed — because all of them mean the same thing to the callers
/// ([ScanExpiryBody] and the add flow's expiry card): there is no image to run
/// OCR on, show the "capture failed" notice and let the user retry or type the
/// date by hand. Implementations must never throw (see
/// [TextRecognitionService] for the same contract on the OCR side): a capture
/// is a user-driven, routinely-cancelled action, not an exceptional condition.
typedef CaptureExpiryPhoto = Future<String?> Function();

/// Builds a [CaptureExpiryPhoto] that takes a photo with the system camera
/// app, coordinating with [scanner] so the barcode camera and the camera app
/// never fight over the camera hardware.
///
/// The returned closure is safe to call repeatedly and from either expiry
/// flow (the calendar flow's `ScanExpiryBody` and the add flow's expiry card);
/// build one per [BarcodeScanner] and inject it where those widgets take their
/// capture callback.
///
/// # Why the barcode scanner must be paused explicitly
///
/// `image_picker` fires an `ACTION_IMAGE_CAPTURE` intent, so the camera app is
/// a *separate process* asking the OS for the camera while this app still
/// holds an open `mobile_scanner` (CameraX) session. `ScanPage` already pauses
/// the scanner from `didChangeAppLifecycleState`, but that callback arrives
/// over the platform channel only *after* the intent has been dispatched and
/// the activity has actually been backgrounded. In the window between
/// [ImagePicker.pickImage] and that callback both cameras are live, and on
/// Android camera access is effectively exclusive: the camera app can come up
/// black, fail to open, or evict the scanner's session. Pausing first closes
/// that window deterministically instead of relying on the OS to deliver a
/// lifecycle event fast enough.
///
/// # Why resuming is left to the lifecycle observer
///
/// The symmetric "resume when the picker returns" is deliberately **not** done
/// here, even though it looks like the obvious counterpart to the pause. When
/// the app comes back to the foreground, `ScanPage.didChangeAppLifecycleState`
/// already calls [BarcodeScanner.resume] on the `resumed` event. Resuming here
/// as well would mean two overlapping restarts, and
/// `MobileScannerController.start` *throws* (`controllerInitializing`) when a
/// start is already in flight. That throw happens before the controller's own
/// internal try/catch, so it never lands on `controller.value.error`: it
/// propagates to `MobileBarcodeScanner.start`, which swallows
/// `MobileScannerException` by design, and the losing restart is dropped
/// silently — leaving the preview black with the status stuck on `starting`,
/// with nothing logged to explain it. One owner of "resume", the lifecycle
/// observer, avoids that race entirely. (Restarting an already-running camera
/// is a harmless no-op in the same controller, so the asymmetry costs
/// nothing: the risk is only ever on the concurrent-start side.)
///
/// This makes the pause/resume pairing non-obvious enough to be worth stating
/// outright: **this function pauses but never resumes**. It is correct only
/// while its callers live inside a widget whose page observes the app
/// lifecycle and resumes the scanner — which is [ScanPage] for both expiry
/// flows. If the capture is ever reused on a page without that observer, that
/// page has to own the resume itself.
CaptureExpiryPhoto createExpiryPhotoCapture({
  required BarcodeScanner scanner,
  ImagePicker? imagePicker,
}) {
  final picker = imagePicker ?? ImagePicker();

  return () async {
    // Release the camera *before* the intent is dispatched, not after: see
    // the doc comment above for the race this closes.
    try {
      await scanner.pause();
    } catch (_) {
      // A scanner that cannot be paused (already stopped, never started,
      // permission never granted) must not block the capture: the camera app
      // is a separate process and may well succeed anyway. Worst case the
      // capture fails below and is reported as `null`, which is a state the
      // callers already handle.
    }

    try {
      final photo = await picker.pickImage(source: ImageSource.camera);
      // `pickImage` returns null when the user backs out of the camera app.
      return photo?.path;
    } catch (_) {
      // Covers the permission refusal and the `no_available_camera` /
      // `already_active` platform exceptions. All of them are "no photo",
      // which is exactly what `null` means to the callers.
      return null;
    }
  };
}
