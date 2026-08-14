import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/entities/entities.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/widgets/expiry_text.dart';
import '../../../shared/widgets/product_list_tile.dart';
import '../../settings/settings_providers.dart';
import '../camera/barcode_scanner.dart';
import '../scan_remove_controller.dart';
import '../scan_remove_providers.dart';
import '../scan_remove_state.dart';
import 'scan_camera_preview.dart';

/// Body of [ScanPage] in [ScanMode.remove]: resolves a scanned barcode
/// against the active inventory (never Open Food Facts) and, once the user
/// confirms, removes the matched product via [ScanRemoveController].
///
/// Kept as its own widget (rather than folded into `scan_page.dart`) so T9
/// only needs a single, minimal insertion point in the shared scan shell —
/// see `ScanPage._onBarcodeDetected`'s `case ScanMode.remove` branch.
class ScanRemoveBody extends ConsumerWidget {
  const ScanRemoveBody({required this.scanner, super.key});

  /// The camera abstraction shared with the rest of the scan shell.
  final BarcodeScanner scanner;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controllerAsync = ref.watch(scanRemoveControllerProvider);
    final locationsAsync = ref.watch(watchLocationsProvider);

    return controllerAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => Center(child: Text('$error')),
      data: (controller) {
        return _RemoveBarcodeListener(
          scanner: scanner,
          controller: controller,
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              return Column(
                children: [
                  Expanded(
                    child: ScanCameraPreview(
                      scanner: scanner,
                      status: scanner.status.value,
                      onRetry: scanner.start,
                    ),
                  ),
                  Expanded(
                    child: _ScanRemovePanel(
                      controller: controller,
                      locations:
                          locationsAsync.value ?? const <StorageLocation>[],
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

/// Subscribes to [BarcodeScanner.detections] for its lifetime, forwarding
/// every decoded barcode to [controller].
///
/// Debouncing repeat reads of the same code while it stays in frame is
/// handled by [ScanRemoveController.onBarcodeDetected] itself (it ignores a
/// new detection while a lookup/removal is already in flight), so there is
/// no separate "last handled barcode" tracked here, unlike `ScanPage`'s add
/// flow: the remove flow's debounce also needs to hold while a confirmation
/// dialog is on screen, which "last handled barcode" alone would not cover
/// (a *different* barcode read while the dialog is up must also be ignored
/// until the user resolves it).
class _RemoveBarcodeListener extends StatefulWidget {
  const _RemoveBarcodeListener({
    required this.scanner,
    required this.controller,
    required this.child,
  });

  final BarcodeScanner scanner;
  final ScanRemoveController controller;
  final Widget child;

  @override
  State<_RemoveBarcodeListener> createState() => _RemoveBarcodeListenerState();
}

class _RemoveBarcodeListenerState extends State<_RemoveBarcodeListener> {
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
    // While a confirmation/disambiguation is on screen, a repeated or
    // different barcode read must not open a second one: only accept new
    // detections while idle (or after a no-match/removed outcome, where the
    // user is deliberately expected to scan again).
    final step = widget.controller.state.step;
    if (step != ScanRemoveStep.idle &&
        step != ScanRemoveStep.noMatch &&
        step != ScanRemoveStep.removed) {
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

/// The bottom half of [ScanRemoveBody]: renders the current
/// [ScanRemoveState.step] (idle hint / no-match message / disambiguation
/// list / confirmation), and drives the actual removal + Undo snackbar.
class _ScanRemovePanel extends StatelessWidget {
  const _ScanRemovePanel({required this.controller, required this.locations});

  final ScanRemoveController controller;
  final List<StorageLocation> locations;

  StorageLocation? _locationFor(String locationId) {
    for (final location in locations) {
      if (location.id == locationId) {
        return location;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = controller.state;

    switch (state.step) {
      case ScanRemoveStep.idle:
        return Center(child: Text(l10n.scanFocusHint));
      case ScanRemoveStep.lookingUp:
        return const Center(child: CircularProgressIndicator());
      case ScanRemoveStep.noMatch:
        return _NoMatch(controller: controller);
      case ScanRemoveStep.disambiguating:
        return _Disambiguation(
          controller: controller,
          locationFor: _locationFor,
        );
      case ScanRemoveStep.confirming:
        return _Confirmation(controller: controller, locationFor: _locationFor);
      case ScanRemoveStep.removed:
        // The page itself shows the Undo snackbar (`_Confirmation` triggers
        // it right when the removal succeeds); once here, offer to scan
        // again without leaving the page.
        return _ScanAnother(controller: controller);
    }
  }
}

class _NoMatch extends StatelessWidget {
  const _NoMatch({required this.controller});

  final ScanRemoveController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            l10n.scanRemoveNoMatchTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(l10n.scanRemoveNoMatch, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('scan_remove_scan_another'),
            onPressed: controller.reset,
            child: Text(l10n.scanRemoveScanAnother),
          ),
        ],
      ),
    );
  }
}

class _ScanAnother extends StatelessWidget {
  const _ScanAnother({required this.controller});

  final ScanRemoveController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: FilledButton(
        key: const Key('scan_remove_scan_another'),
        onPressed: controller.reset,
        child: Text(l10n.scanRemoveScanAnother),
      ),
    );
  }
}

class _Disambiguation extends StatelessWidget {
  const _Disambiguation({required this.controller, required this.locationFor});

  final ScanRemoveController controller;
  final StorageLocation? Function(String locationId) locationFor;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final candidates = controller.state.candidates;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.scanRemoveDisambiguationTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(l10n.scanRemoveDisambiguationHint),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            key: const Key('scan_remove_disambiguation_list'),
            itemCount: candidates.length,
            itemBuilder: (context, index) {
              final entry = candidates[index];
              final location = locationFor(entry.item.locationId);
              if (location == null) {
                // A location that no longer exists (or has not loaded yet):
                // never crash the disambiguation list over a display detail.
                return const SizedBox.shrink();
              }
              return ProductListTile(
                entry: entry,
                location: location,
                onTap: () => controller.selectCandidate(entry),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Confirmation extends StatefulWidget {
  const _Confirmation({required this.controller, required this.locationFor});

  final ScanRemoveController controller;
  final StorageLocation? Function(String locationId) locationFor;

  @override
  State<_Confirmation> createState() => _ConfirmationState();
}

class _ConfirmationState extends State<_Confirmation> {
  bool _isRemoving = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final selected = widget.controller.state.selected;
    if (selected == null) {
      return const SizedBox.shrink();
    }
    final location = widget.locationFor(selected.item.locationId);
    final expiry =
        expiryText(l10n, selected.daysUntilExpiry) ??
        l10n.detailFieldNoExpiryDate;
    final errorMessage = widget.controller.state.errorMessage;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.scanRemoveConfirmTitle,
            style: Theme.of(context).textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.scanRemoveConfirmBody(
              selected.item.name,
              location?.name ?? '',
              expiry,
            ),
            textAlign: TextAlign.center,
          ),
          if (errorMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              l10n.scanRemoveFailed(errorMessage),
              textAlign: TextAlign.center,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton(
                key: const Key('scan_remove_cancel_button'),
                onPressed: _isRemoving ? null : widget.controller.cancel,
                child: Text(l10n.scanRemoveCancelAction),
              ),
              const SizedBox(width: 8),
              FilledButton(
                key: const Key('scan_remove_confirm_button'),
                onPressed: _isRemoving ? null : () => _confirm(context),
                child: Text(l10n.scanRemoveConfirmAction),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _confirm(BuildContext context) async {
    // Captured before the mutation for the same lifecycle reason as
    // `DetailPage._remove`: a successful removal moves the controller to
    // `ScanRemoveStep.removed`, which can rebuild this widget out of the
    // tree (its `State` is keyed to the `selected` candidate) before the
    // snackbar is shown, let alone before "Undo" is tapped. Capturing the
    // root `ScaffoldMessenger`, `l10n` and the `ProviderContainer` up front
    // keeps both the snackbar and its Undo action working even if the user
    // has since navigated away from the scan page entirely.
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context)!;

    setState(() => _isRemoving = true);
    final removed = await widget.controller.confirmRemove();
    if (mounted) {
      setState(() => _isRemoving = false);
    }
    if (removed == null) {
      return;
    }

    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.scanRemoveSuccess(removed.name)),
        action: SnackBarAction(
          label: l10n.scanRemoveUndo,
          onPressed: () => _undo(messenger, l10n, removed.id),
        ),
      ),
    );
  }

  Future<void> _undo(
    ScaffoldMessengerState messenger,
    AppLocalizations l10n,
    String id,
  ) async {
    final succeeded = await widget.controller.undoRemove(id);
    if (!succeeded) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.scanRemoveUndoFailed)),
      );
    }
  }
}
