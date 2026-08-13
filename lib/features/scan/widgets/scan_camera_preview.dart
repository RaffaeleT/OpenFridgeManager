import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../camera/barcode_scanner.dart';

/// Camera preview for the top half of the scan shell.
///
/// Shows [BarcodeScanner.buildPreview] plus a focus rectangle while
/// [BarcodeScannerStatus.ready], and a centered, localized status
/// message (with a retry button) for every other status, so a denied
/// permission, a permanently denied permission, or "no camera available"
/// (e.g. running on an emulator) never renders a black screen or crashes.
class ScanCameraPreview extends StatelessWidget {
  /// Creates the camera preview area for [scanner], currently at [status].
  const ScanCameraPreview({
    required this.scanner,
    required this.status,
    required this.onRetry,
    super.key,
  });

  /// The camera abstraction backing the preview.
  final BarcodeScanner scanner;

  /// The scanner's current status.
  final BarcodeScannerStatus status;

  /// Called when the user taps "Try again" after a camera failure.
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black,
      child: switch (status) {
        BarcodeScannerStatus.ready => _ReadyPreview(scanner: scanner),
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
    );
  }
}

String _startingMessage(AppLocalizations l10n) => l10n.scanCameraStarting;
String _permissionDeniedMessage(AppLocalizations l10n) =>
    l10n.scanCameraPermissionDenied;
String _permissionPermanentlyDeniedMessage(AppLocalizations l10n) =>
    l10n.scanCameraPermissionPermanentlyDenied;
String _unavailableMessage(AppLocalizations l10n) => l10n.scanCameraUnavailable;
String _errorMessage(AppLocalizations l10n) => l10n.scanCameraError;

class _ReadyPreview extends StatelessWidget {
  const _ReadyPreview({required this.scanner});

  final BarcodeScanner scanner;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Stack(
      fit: StackFit.expand,
      children: [
        scanner.buildPreview(context),
        Center(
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
        ),
      ],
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
