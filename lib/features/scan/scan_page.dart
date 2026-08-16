import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/router/scan_mode.dart';
import '../../domain/entities/entities.dart';
import '../../l10n/generated/app_localizations.dart';
import '../settings/settings_providers.dart';
import 'camera/barcode_scanner.dart';
import 'camera/expiry_photo_capture.dart';
import 'scan_add_controller.dart';
import 'scan_providers.dart';
import 'widgets/scan_camera_section.dart';
import 'widgets/scan_expiry_body.dart';
import 'widgets/scan_expiry_card.dart';
import 'widgets/scan_product_card.dart';
import 'widgets/scan_remove_body.dart';

/// Scan page, started from one of the FABs present on every page.
///
/// Layout: the top half is the camera preview with a focus rectangle (see
/// [ScanCameraPreview]); the bottom half shows the product/expiry cards for
/// the recognized (or manually entered) product.
///
/// # Mode support
///
/// This shell hosts all three [ScanMode]s. T7 wired up [ScanMode.add] end to
/// end (barcode -> OFF lookup -> product/expiry cards ->
/// [InventoryActions.add]); T9 wires up [ScanMode.remove] (barcode ->
/// inventory match -> confirm/disambiguate -> [InventoryActions.remove], see
/// [ScanRemoveBody]); T8 wires up [ScanMode.expiry] (barcode -> inventory
/// match -> OCR capture -> parsed date -> confirm/correct ->
/// [InventoryActions.setExpiry], see [ScanExpiryBody]).
///
/// [ScanMode.remove] and [ScanMode.expiry] each own their barcode
/// subscription/debounce inside their body widget (see those widgets' doc
/// comments for why they cannot reuse [_ScanPageState._onBarcodeDetected]'s
/// "last handled barcode" check as-is, which only applies to
/// [ScanMode.add]).
class ScanPage extends ConsumerStatefulWidget {
  const ScanPage({required this.mode, super.key});

  /// Which scan flow was requested (add / expiry / remove).
  final ScanMode mode;

  @override
  ConsumerState<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends ConsumerState<ScanPage>
    with WidgetsBindingObserver {
  /// Barcode currently locked onto, to debounce repeat reads of the same
  /// code while it stays in frame. Reset whenever the user unlocks the card
  /// again (a deliberate "rescan"), so scanning the same product twice in a
  /// row after editing still triggers a fresh lookup.
  String? _lastHandledBarcode;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(barcodeScannerProvider).start();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final scanner = ref.read(barcodeScannerProvider);
    switch (state) {
      case AppLifecycleState.resumed:
        scanner.resume();
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        scanner.pause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onBarcodeDetected(String barcode, ScanAddController controller) {
    if (widget.mode != ScanMode.add) {
      // `remove` and `expiry` are handled by their own body widgets, which
      // own their own barcode subscription/debounce (see their doc comments
      // for why they cannot reuse this "last handled barcode" check as-is).
      return;
    }
    if (barcode == _lastHandledBarcode) {
      return;
    }
    _lastHandledBarcode = barcode;
    controller.onBarcodeDetected(barcode);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scanner = ref.watch(barcodeScannerProvider);
    // `scanner` is stable across rebuilds (it comes from a provider), and
    // `createExpiryPhotoCapture` is purely a function of `scanner`: it holds
    // no state of its own beyond a throwaway `ImagePicker()`, so rebuilding it
    // on every build is safe (see its doc comment).
    final capturePhoto = createExpiryPhotoCapture(scanner: scanner);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navScan)),
      body: switch (widget.mode) {
        ScanMode.add => _AddScanBody(
          scanner: scanner,
          capturePhoto: capturePhoto,
          onBarcodeDetected: (barcode, controller) =>
              _onBarcodeDetected(barcode, controller),
        ),
        ScanMode.remove => ScanRemoveBody(scanner: scanner),
        ScanMode.expiry => ScanExpiryBody(
          scanner: scanner,
          capturePhoto: capturePhoto,
        ),
      },
    );
  }
}

class _AddScanBody extends ConsumerWidget {
  const _AddScanBody({
    required this.scanner,
    required this.capturePhoto,
    required this.onBarcodeDetected,
  });

  final BarcodeScanner scanner;

  /// Captures a still photo of the package's expiry print for OCR; passed
  /// through to [ScanExpiryCard]. Built once per build by [_ScanPageState]
  /// (see its doc comment for why rebuilding it is safe).
  final Future<String?> Function() capturePhoto;

  final void Function(String barcode, ScanAddController controller)
  onBarcodeDetected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controllerAsync = ref.watch(scanAddControllerProvider);
    final categoriesAsync = ref.watch(watchCategoriesProvider);
    final locationsAsync = ref.watch(watchLocationsProvider);

    return controllerAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => Center(child: Text('$error')),
      data: (controller) {
        // Subscribe to newly detected barcodes exactly once per controller
        // instance, forwarding them to the page for debouncing.
        return _BarcodeListener(
          scanner: scanner,
          onBarcode: (barcode) => onBarcodeDetected(barcode, controller),
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              return ScanCameraSection(
                scanner: scanner,
                collapsed: controller.state.barcode != null,
                panel: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      ScanProductCard(
                        controller: controller,
                        state: controller.state,
                        categories:
                            categoriesAsync.value ?? const <ProductCategory>[],
                        locations:
                            locationsAsync.value ?? const <StorageLocation>[],
                      ),
                      const SizedBox(height: 12),
                      ScanExpiryCard(
                        controller: controller,
                        state: controller.state,
                        capturePhoto: capturePhoto,
                      ),
                      const SizedBox(height: 12),
                      if (controller.state.saveError != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            AppLocalizations.of(
                              context,
                            )!.scanSaveFailed(controller.state.saveError!),
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      FilledButton(
                        key: const Key('scan_save_button'),
                        onPressed: controller.state.isSaving
                            ? null
                            : () => _save(context, controller),
                        child: Text(AppLocalizations.of(context)!.scanSaveAction),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _save(BuildContext context, ScanAddController controller) async {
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

/// Subscribes to [BarcodeScanner.status] and [BarcodeScanner.detections] for
/// its lifetime, so [ScanCameraPreview] rebuilds on status changes and
/// [onBarcode] fires for every decoded barcode.
class _BarcodeListener extends StatefulWidget {
  const _BarcodeListener({
    required this.scanner,
    required this.onBarcode,
    required this.child,
  });

  final BarcodeScanner scanner;
  final ValueChanged<String> onBarcode;
  final Widget child;

  @override
  State<_BarcodeListener> createState() => _BarcodeListenerState();
}

class _BarcodeListenerState extends State<_BarcodeListener> {
  @override
  void initState() {
    super.initState();
    widget.scanner.status.addListener(_onStatusChanged);
    _subscribeToDetections();
  }

  void _subscribeToDetections() {
    widget.scanner.detections.listen((detection) {
      if (mounted) {
        widget.onBarcode(detection.rawValue);
      }
    });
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
