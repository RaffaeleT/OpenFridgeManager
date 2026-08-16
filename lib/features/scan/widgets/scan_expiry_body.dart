import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/widgets/manual_date_dialog.dart';
import '../camera/barcode_scanner.dart';
// Imported for the doc references to [createExpiryPhotoCapture]: this widget
// takes the capture function as a parameter and never constructs one itself
// (the owning page does), so the import carries no runtime dependency.
import '../camera/expiry_photo_capture.dart';
import '../scan_expiry_controller.dart';
import '../scan_expiry_providers.dart';
import '../scan_expiry_state.dart';
import 'scan_camera_section.dart';

/// Body of [ScanPage] in [ScanMode.expiry]: resolves a scanned barcode
/// against the active inventory (see [ScanExpiryController] for why a
/// barcode, not a product id, is how this flow finds which product to
/// update), then lets the user capture a photo of the expiry print for OCR
/// and confirm/correct the recognized date before saving.
///
/// Kept as its own widget (rather than folded into `scan_page.dart`), the
/// same way T9 isolated [ScanRemoveBody]: [ScanPage] only needs a single,
/// minimal insertion point in the shared scan shell (see
/// `ScanPage.build`'s `case ScanMode.expiry` branch).
///
/// # Image capture
///
/// [capturePhoto] is where a still photo of the package is produced for OCR.
/// The real implementation is [createExpiryPhotoCapture], which takes the
/// photo with the system camera app and coordinates with the shared
/// [BarcodeScanner] so the two cameras do not contend for the hardware; it is
/// built and injected by the owning page, which is also what makes the
/// pause/resume split in that function correct (read its doc comment before
/// reusing it elsewhere: it pauses the scanner but relies on the page's app
/// lifecycle observer to resume it).
///
/// [defaultCapturePhoto] remains the fallback used when no capture function is
/// injected — notably in widget tests, which have no camera. It reports "no
/// photo captured", so the flow degrades to manual date entry rather than
/// failing. Everything downstream of "a photo file path is available" (OCR ->
/// parse -> prefill -> confirm -> save) is implemented and tested against
/// [TextRecognitionService]/[ExpiryDateParser] directly and via a fake
/// [TextRecognitionService] in the widget tests.
class ScanExpiryBody extends ConsumerWidget {
  /// Creates the expiry-flow body.
  const ScanExpiryBody({
    required this.scanner,
    Future<String?> Function()? capturePhoto,
    super.key,
  }) : capturePhoto = capturePhoto ?? defaultCapturePhoto;

  /// The camera abstraction shared with the rest of the scan shell, used
  /// here to resolve the barcode of the product to update.
  final BarcodeScanner scanner;

  /// Captures a still photo and returns its file path, or `null` if no photo
  /// could be captured (cancelled, refused, or failed — all equivalent here).
  /// Defaults to [defaultCapturePhoto]; callers with a camera available pass
  /// [createExpiryPhotoCapture] instead. See the class doc comment.
  final Future<String?> Function() capturePhoto;

  /// Fallback capture function: always reports "no photo captured", so a
  /// caller without a camera (widget tests, or any host that has not injected
  /// a real capture) degrades to manual date entry instead of failing.
  /// Exposed so tests can assert that default behaviour explicitly.
  static Future<String?> defaultCapturePhoto() async => null;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controllerAsync = ref.watch(scanExpiryControllerProvider);

    return controllerAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => Center(child: Text('$error')),
      data: (controller) {
        return _ExpiryBarcodeListener(
          scanner: scanner,
          controller: controller,
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              return ScanCameraSection(
                scanner: scanner,
                collapsed: controller.state.barcode != null,
                panel: _ScanExpiryPanel(
                  controller: controller,
                  capturePhoto: capturePhoto,
                ),
              );
            },
          ),
        );
      },
    );
  }
}

/// Subscribes to [BarcodeScanner.detections] for its lifetime, forwarding
/// every decoded barcode to [controller] while no product has been resolved
/// yet (once a product is resolved, further barcode reads are ignored: the
/// user is now expected to interact with the capture/date UI, not rescan).
class _ExpiryBarcodeListener extends StatefulWidget {
  const _ExpiryBarcodeListener({
    required this.scanner,
    required this.controller,
    required this.child,
  });

  final BarcodeScanner scanner;
  final ScanExpiryController controller;
  final Widget child;

  @override
  State<_ExpiryBarcodeListener> createState() => _ExpiryBarcodeListenerState();
}

class _ExpiryBarcodeListenerState extends State<_ExpiryBarcodeListener> {
  @override
  void initState() {
    super.initState();
    widget.scanner.status.addListener(_onStatusChanged);
    _subscribeToDetections();
  }

  void _subscribeToDetections() {
    widget.scanner.detections.listen((detection) {
      if (mounted) {
        _onBarcode(detection.rawValue);
      }
    });
  }

  void _onBarcode(String barcode) {
    final state = widget.controller.state;
    if (state.hasProduct || state.isResolvingProduct) {
      return;
    }
    widget.controller.onBarcodeDetected(barcode);
  }

  void _onStatusChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    widget.scanner.status.removeListener(_onStatusChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The bottom half of [ScanExpiryBody]: renders the current
/// [ScanExpiryState] (awaiting-barcode hint / not-found-or-ambiguous notice /
/// capture + datepicker), and drives the save.
class _ScanExpiryPanel extends StatelessWidget {
  const _ScanExpiryPanel({
    required this.controller,
    required this.capturePhoto,
  });

  final ScanExpiryController controller;
  final Future<String?> Function() capturePhoto;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = controller.state;

    if (state.barcode == null) {
      return Center(
        key: const Key('scan_expiry_awaiting_barcode'),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            l10n.scanExpiryScanBarcodeHint,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    if (state.isResolvingProduct) {
      return const Center(child: CircularProgressIndicator());
    }

    if (!state.hasProduct) {
      final message = switch (state.productNotice) {
        ScanExpiryProductNotice.productNotFound =>
          l10n.scanExpiryProductNotFound,
        ScanExpiryProductNotice.ambiguousProduct =>
          l10n.scanExpiryAmbiguousProduct,
        null => l10n.scanExpiryProductNotFound,
      };
      return Center(
        key: const Key('scan_expiry_product_notice'),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(message, textAlign: TextAlign.center),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text(
            state.product!.name,
            key: const Key('scan_expiry_product_name'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const Key('scan_expiry_capture_button'),
            onPressed: (state.isRecognizingText ?? false)
                ? null
                : () => _capture(context),
            icon: const Icon(Icons.camera_alt),
            label: Text(l10n.scanExpiryCaptureAction),
          ),
          if (state.isRecognizingText ?? false) ...[
            const SizedBox(height: 12),
            const CircularProgressIndicator(),
          ],
          if (state.ocrNotice == ScanExpiryOcrNotice.noDateRecognized) ...[
            const SizedBox(height: 12),
            Text(
              l10n.scanExpiryNoDateRecognized,
              key: const Key('scan_expiry_no_date_notice'),
            ),
          ],
          if (state.ocrNotice == ScanExpiryOcrNotice.captureFailed) ...[
            const SizedBox(height: 12),
            Text(
              l10n.scanExpiryCaptureFailed,
              key: const Key('scan_expiry_capture_failed_notice'),
            ),
          ],
          const SizedBox(height: 16),
          _ExpiryDatePicker(controller: controller, state: state),
          const SizedBox(height: 16),
          if (state.saveError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                l10n.scanSaveFailed(state.saveError!),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          FilledButton(
            key: const Key('scan_expiry_save_button'),
            onPressed: state.isSaving ? null : () => _save(context),
            child: Text(l10n.scanSaveAction),
          ),
        ],
      ),
    );
  }

  Future<void> _capture(BuildContext context) async {
    final imagePath = await capturePhoto();
    if (imagePath == null) {
      return;
    }
    await controller.recognizeExpiryDate(imagePath);
  }

  Future<void> _save(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final saved = await controller.save();
    if (!context.mounted) {
      return;
    }
    if (saved != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.scanSaveSuccess(saved.name))));
      Navigator.of(context).pop();
    }
  }
}

class _ExpiryDatePicker extends StatelessWidget {
  const _ExpiryDatePicker({required this.controller, required this.state});

  final ScanExpiryController controller;
  final ScanExpiryState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final expiryDate = state.expiryDate;
    final dateText = expiryDate == null
        ? l10n.scanExpiryDateNotSet
        : DateFormat.yMMMd().format(expiryDate);

    return Card(
      key: const Key('scan_expiry_date_card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '${l10n.scanExpiryDateLabel}: $dateText',
                key: const Key('scan_expiry_date_text'),
              ),
            ),
            // Typed entry sits next to (not instead of) the calendar: see
            // [showManualDateDialog]. Same pairing in `ScanExpiryCard` and the
            // detail page.
            TextButton(
              key: const Key('scan_expiry_type_date_button'),
              onPressed: () => _typeDate(context),
              child: Text(l10n.manualDateAction),
            ),
            TextButton(
              key: const Key('scan_expiry_pick_date_button'),
              onPressed: () => _pickDate(context),
              child: Text(l10n.scanPickDate),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _typeDate(BuildContext context) async {
    final typed = await showManualDateDialog(
      context,
      initialDate: state.expiryDate,
    );
    if (typed != null) {
      controller.setExpiryDate(typed);
    }
  }

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: state.expiryDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
    );
    if (picked != null) {
      controller.setExpiryDate(picked);
    }
  }
}
