import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../camera/barcode_scanner.dart';

/// Camera preview for the top half of the scan shell.
///
/// [BarcodeScanner.buildPreview] is kept mounted across every status (see its
/// doc comment for why); a focus rectangle is layered on top while
/// [BarcodeScannerStatus.ready], and a centered, localized status message
/// (with a retry button) for every other status, so a denied permission, a
/// permanently denied permission, or "no camera available" (e.g. running on
/// an emulator) never renders a black screen or crashes.
class ScanCameraPreview extends StatelessWidget {
  /// Creates the camera preview area for [scanner].
  const ScanCameraPreview({
    required this.scanner,
    required this.onRetry,
    super.key,
  });

  /// The camera abstraction backing the preview.
  final BarcodeScanner scanner;

  /// Called when the user taps "Try again" after a camera failure.
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    // The `MobileScanner` widget (via `scanner.buildPreview`) is kept in the
    // tree across every status, not just `ready`: `MobileScannerController`
    // must already be attached to it when `start()` is called, or the
    // platform call fails with `controllerNotAttached` and the status would
    // never leave `starting` (see `MobileBarcodeScanner.start`, which
    // swallows that exception since `_syncStatus` is the source of truth for
    // the UI). The status-appropriate message is layered on top instead of
    // replacing the preview.
    //
    // `scanner.status` is listened to directly (rather than accepting it as
    // a constructor parameter) so this widget stays in sync with the real
    // camera state regardless of when/why its caller happens to rebuild:
    // callers only rebuild on their own listenable (e.g. the scan
    // controller), not on every `scanner.status` change, which previously
    // left this preview frozen on a stale status (usually `starting`, even
    // once the camera had actually reached `ready`).
    return ColoredBox(
      color: Colors.black,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Once the collapsible camera section (see `ScanCameraSection`)
          // shrinks this preview down to its collapsed strip height, neither
          // overlay fits: `_FocusOverlay`'s box alone is 160dp tall, and both
          // overlays wrap text in a `Column` that would overflow well before
          // that during the collapse/expand animation. `buildPreview` itself
          // stays mounted regardless (see the doc comment above): only the
          // overlay layer is conditionally built.
          final showOverlay = constraints.maxHeight >= _minOverlayHeight;
          return Stack(
            fit: StackFit.expand,
            children: [
              scanner.buildPreview(context),
              if (showOverlay)
                ListenableBuilder(
                  listenable: scanner.status,
                  builder: (context, _) => switch (scanner.status.value) {
                    BarcodeScannerStatus.ready => const _FocusOverlay(),
                    BarcodeScannerStatus.starting => const _StatusMessage(
                      key: Key('scan_camera_starting'),
                      messageBuilder: _startingMessage,
                      showRetry: false,
                    ),
                    BarcodeScannerStatus.permissionDenied => _StatusMessage(
                      key: const Key('scan_camera_permission_denied'),
                      messageBuilder: _permissionDeniedMessage,
                      showRetry: true,
                      onRetry: onRetry,
                    ),
                    BarcodeScannerStatus.permissionPermanentlyDenied =>
                      const _StatusMessage(
                        key: Key('scan_camera_permission_permanently_denied'),
                        messageBuilder: _permissionPermanentlyDeniedMessage,
                        showRetry: false,
                      ),
                    BarcodeScannerStatus.unavailable => const _StatusMessage(
                      key: Key('scan_camera_unavailable'),
                      messageBuilder: _unavailableMessage,
                      showRetry: false,
                    ),
                    BarcodeScannerStatus.error => _StatusMessage(
                      key: const Key('scan_camera_error'),
                      messageBuilder: _errorMessage,
                      showRetry: true,
                      onRetry: onRetry,
                    ),
                  },
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Minimum preview height (in logical pixels) at which the status/focus
/// overlay is rendered on top of the live camera feed. Below this, the
/// collapsed camera strip (see `ScanCameraSection`) is too short for
/// `_FocusOverlay`'s fixed 160dp box (or either overlay's wrapped text)
/// without overflowing, so the overlay is simply omitted: the live preview
/// itself remains visible and mounted at every height.
const double _minOverlayHeight = 200;

String _startingMessage(AppLocalizations l10n) => l10n.scanCameraStarting;
String _permissionDeniedMessage(AppLocalizations l10n) =>
    l10n.scanCameraPermissionDenied;
String _permissionPermanentlyDeniedMessage(AppLocalizations l10n) =>
    l10n.scanCameraPermissionPermanentlyDenied;
String _unavailableMessage(AppLocalizations l10n) => l10n.scanCameraUnavailable;
String _errorMessage(AppLocalizations l10n) => l10n.scanCameraError;

class _FocusOverlay extends StatelessWidget {
  const _FocusOverlay();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            key: const Key('scan_focus_rectangle'),
            width: 240,
            height: 160,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white, width: 2),
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.scanFocusHint,
            style: const TextStyle(color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _StatusMessage extends StatelessWidget {
  const _StatusMessage({
    required this.messageBuilder,
    required this.showRetry,
    this.onRetry,
    super.key,
  });

  final String Function(AppLocalizations l10n) messageBuilder;
  final bool showRetry;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              messageBuilder(l10n),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white),
            ),
            if (showRetry) ...[
              const SizedBox(height: 12),
              OutlinedButton(
                key: const Key('scan_camera_retry_button'),
                onPressed: onRetry,
                child: Text(l10n.scanRetryCamera),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
