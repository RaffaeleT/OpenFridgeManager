import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../domain/entities/entities.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../scan_session_controller.dart';
import '../scan_session_state.dart';
import 'scan_expiry_slot.dart';
import 'scan_product_card.dart';
import 'scan_quantity_stepper.dart';

/// The bottom half of the single, mode-less scan screen (ADR-10): switches on
/// [ScanSessionState.step] and renders exactly the widget that step calls
/// for, so the page itself never has to know what any individual step looks
/// like.
///
/// An in-page panel throughout — there is deliberately no
/// `showModalBottomSheet` anywhere in this widget, matching every other panel
/// in this feature (`ScanRemoveBody`'s `_ScanRemovePanel`,
/// `ScanExpiryCard`): the camera stays visible above while the panel below
/// reacts to what it saw.
class ScanFocusPanel extends StatelessWidget {
  /// Creates the panel, reading from [controller].
  const ScanFocusPanel({
    required this.controller,
    required this.capturePhoto,
    this.categories = const <ProductCategory>[],
    this.locations = const <StorageLocation>[],
    super.key,
  });

  /// The controller driving the session.
  final ScanSessionController controller;

  /// Captures a still photo of the package's expiry print. Forwarded to
  /// [ScanExpirySlot]; see that class for the contract.
  final Future<String?> Function() capturePhoto;

  /// Categories available for [ScanProductCard] (shown when `needsInfo`
  /// expands to the full form) and for naming the focused lot's category in
  /// the `focused` header.
  final List<ProductCategory> categories;

  /// Storage locations available for [ScanProductCard] and for naming the
  /// focused lot's location in the `focused` header.
  final List<StorageLocation> locations;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    switch (state.step) {
      case ScanStep.hunting:
        return _HuntingPanel();
      case ScanStep.lookingUp:
        return _LookingUpPanel(barcode: state.barcode);
      case ScanStep.choosing:
        return _ChoosingPanel(controller: controller);
      case ScanStep.focused:
        return _FocusedPanel(
          controller: controller,
          capturePhoto: capturePhoto,
          categories: categories,
          locations: locations,
        );
      case ScanStep.needsInfo:
        return _NeedsInfoPanel(
          controller: controller,
          categories: categories,
          locations: locations,
        );
    }
  }
}

/// [ScanStep.hunting]: nothing recognized yet, just the hint.
class _HuntingPanel extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Center(child: Text(l10n.scanFocusHint));
  }
}

/// [ScanStep.lookingUp]: a spinner with the barcode read in clear, so the
/// user knows the OCR/lookup they are waiting on is for the code they just
/// scanned — the indicator missing from the three flows this replaces.
class _LookingUpPanel extends StatelessWidget {
  const _LookingUpPanel({required this.barcode});

  final String? barcode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          if (barcode != null) ...[
            const SizedBox(height: 12),
            Text(
              l10n.scanBarcodeLabel(barcode!),
              key: const Key('scan_looking_up_barcode'),
            ),
          ],
        ],
      ),
    );
  }
}

/// [ScanStep.choosing]: the barcode matches lots already in the inventory.
/// No form — name, category, location and unit are cloned from the existing
/// lot — just the count, the FEFO expiry, the stepper and the two verbs.
class _ChoosingPanel extends StatelessWidget {
  const _ChoosingPanel({required this.controller});

  final ScanSessionController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = controller.state;
    final fefoLot = state.fefoLot;
    final name = fefoLot?.name ?? '';
    final firstExpiry = state.firstExpiryDate;
    final expiryText = firstExpiry == null
        ? l10n.scanExpiryDateNotSet
        : DateFormat.yMMMd().format(firstExpiry);
    final isSaving = state.isSaving;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(name, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            l10n.scanChoosingSummary(state.totalQuantity.toString(), expiryText),
            key: const Key('scan_choosing_summary'),
          ),
          if (fefoLot != null)
            Row(
              children: [
                Text(l10n.scanFefoLotLabel(expiryText)),
                TextButton(
                  key: const Key('scan_choosing_change_lot'),
                  onPressed: () => controller.focusOnExisting(fefoLot),
                  child: Text(l10n.scanChangeLotAction),
                ),
              ],
            ),
          const SizedBox(height: 12),
          Center(
            child: ScanQuantityStepper(
              quantity: state.quantity,
              unit: fefoLot?.unit ?? '',
              enabled: !isSaving,
              onIncrement: controller.incrementQuantity,
              onDecrement: controller.decrementQuantity,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _VerbButton(
                key: const Key('scan_verb_remove'),
                label: l10n.scanRemoveVerb,
                filled: state.intent == ScanIntent.remove,
                enabled: !isSaving,
                onPressed: () => controller.removeOne(),
              ),
              const SizedBox(width: 12),
              _VerbButton(
                key: const Key('scan_verb_add'),
                label: l10n.scanAddVerb,
                filled: state.intent == ScanIntent.add,
                enabled: !isSaving,
                onPressed: () => controller.addOne(),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// One of the two verbs (`TOGLI`/`AGGIUNGI`). Both are always present and
/// pressable (ADR-10): [filled] only decides which one carries the visual
/// emphasis of [state.intent], never which one is available.
class _VerbButton extends StatelessWidget {
  const _VerbButton({
    required this.label,
    required this.filled,
    required this.enabled,
    required this.onPressed,
    super.key,
  });

  final String label;
  final bool filled;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return filled
        ? FilledButton(
            key: key,
            onPressed: enabled ? onPressed : null,
            child: Text(label),
          )
        : OutlinedButton(
            key: key,
            onPressed: enabled ? onPressed : null,
            child: Text(label),
          );
  }
}

/// [ScanStep.focused]: a single lot is in focus, either just committed
/// (auto-add or a verb) or picked out of `choosing`. The expiry slot is the
/// protagonist of the panel here (ADR-10), not an icon in a corner.
class _FocusedPanel extends StatelessWidget {
  const _FocusedPanel({
    required this.controller,
    required this.capturePhoto,
    required this.categories,
    required this.locations,
  });

  final ScanSessionController controller;
  final Future<String?> Function() capturePhoto;
  final List<ProductCategory> categories;
  final List<StorageLocation> locations;

  String? _categoryName(String? categoryId) {
    for (final category in categories) {
      if (category.id == categoryId) {
        return category.name;
      }
    }
    return null;
  }

  String? _locationName(String? locationId) {
    for (final location in locations) {
      if (location.id == locationId) {
        return location.name;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = controller.state;
    final focus = state.focus;
    if (focus == null) {
      // Should not happen (the controller only enters `focused` alongside a
      // focus), but a step/focus mismatch is not worth crashing the panel
      // over.
      return const SizedBox.shrink();
    }
    final item = focus.item;
    final categoryName = _categoryName(item.categoryId);
    final locationName = _locationName(item.locationId);
    final isSaving = state.isSaving;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.scanFocusedAddedTitle(item.name),
            key: const Key('scan_focused_title'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          if (categoryName != null || locationName != null) ...[
            const SizedBox(height: 4),
            Text(
              [?categoryName, ?locationName].join(' · '),
              key: const Key('scan_focused_subtitle'),
            ),
          ],
          const SizedBox(height: 16),
          ScanExpirySlot(
            expiryDate: item.expiryDate,
            capturePhoto: capturePhoto,
            isRecognizingText: state.isRecognizingText ?? false,
            ocrNotice: state.ocrNotice,
            onCapture: controller.recognizeExpiryDate,
            onDatePicked: (date) => controller.onDateRecognized(date),
          ),
          const SizedBox(height: 16),
          Center(
            child: ScanQuantityStepper(
              quantity: state.quantity,
              unit: item.unit,
              enabled: !isSaving,
              onIncrement: controller.incrementQuantity,
              onDecrement: controller.decrementQuantity,
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              key: const Key('scan_details_link'),
              onPressed: () => controller.focusOnExisting(item),
              child: Text(l10n.scanDetailsLink),
            ),
          ),
          if (state.errorMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              state.errorMessage!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
    );
  }
}

/// [ScanStep.needsInfo]: the barcode is unknown and Open Food Facts did not
/// return enough for the auto-add to complete. One inline field (the name,
/// autofocused) with the barcode in view; `Dettagli ›` expands the full form.
class _NeedsInfoPanel extends StatefulWidget {
  const _NeedsInfoPanel({
    required this.controller,
    required this.categories,
    required this.locations,
  });

  final ScanSessionController controller;
  final List<ProductCategory> categories;
  final List<StorageLocation> locations;

  @override
  State<_NeedsInfoPanel> createState() => _NeedsInfoPanelState();
}

class _NeedsInfoPanelState extends State<_NeedsInfoPanel> {
  bool _expanded = false;
  late final TextEditingController _nameController = TextEditingController(
    text: widget.controller.state.draftName,
  );

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final controller = widget.controller;
    final state = controller.state;

    if (_nameController.text != state.draftName) {
      _nameController.text = state.draftName;
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state.barcode != null)
            Text(
              l10n.scanBarcodeLabel(state.barcode!),
              key: const Key('scan_needs_info_barcode'),
            ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('scan_needs_info_name'),
            controller: _nameController,
            autofocus: true,
            decoration: InputDecoration(labelText: l10n.scanNameLabel),
            onChanged: controller.updateDraftName,
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              key: const Key('scan_details_link'),
              onPressed: () => setState(() => _expanded = !_expanded),
              child: Text(l10n.scanDetailsLink),
            ),
          ),
          if (_expanded) ...[
            const SizedBox(height: 12),
            // Reuses the full form from the legacy Add flow (ADR-10): the
            // draft fields on `ScanSessionState` line up with what
            // `ScanProductCard` reads, but the two controllers are not
            // interchangeable, so the card is fed adapter closures instead of
            // `controller` directly.
            _NeedsInfoDetails(
              controller: controller,
              categories: widget.categories,
              locations: widget.locations,
            ),
          ],
          if (state.errorMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              state.errorMessage!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 16),
          Center(
            child: FilledButton(
              key: const Key('scan_needs_info_commit'),
              onPressed: state.isSaving ? null : () => controller.commitDraft(),
              child: Text(l10n.scanAddVerb),
            ),
          ),
        ],
      ),
    );
  }
}

/// The expanded form behind `Dettagli ›`, built from the same fields
/// `ScanProductCard` shows, but driven by [ScanSessionController] rather than
/// `ScanAddController`.
///
/// `ScanProductCard` takes a `ScanAddController`/`ScanAddState` pair it does
/// not have here, so the fields are re-laid out directly instead of wrapping
/// that widget — reusing its *shape*, not its class, since T4 must not change
/// `ScanProductCard`'s contract for the legacy flows it still serves.
class _NeedsInfoDetails extends StatelessWidget {
  const _NeedsInfoDetails({
    required this.controller,
    required this.categories,
    required this.locations,
  });

  final ScanSessionController controller;
  final List<ProductCategory> categories;
  final List<StorageLocation> locations;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = controller.state;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          key: const Key('scan_needs_info_category'),
          initialValue: state.draftCategoryId,
          decoration: InputDecoration(labelText: l10n.scanCategoryLabel),
          items: [
            for (final category in categories)
              DropdownMenuItem(value: category.id, child: Text(category.name)),
          ],
          onChanged: (value) {
            if (value != null) {
              controller.selectDraftCategory(value);
            }
          },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          key: const Key('scan_needs_info_location'),
          initialValue: state.draftLocationId,
          decoration: InputDecoration(labelText: l10n.scanLocationLabel),
          items: [
            for (final location in locations)
              DropdownMenuItem(value: location.id, child: Text(location.name)),
          ],
          onChanged: (value) {
            if (value != null) {
              controller.selectDraftLocation(value);
            }
          },
        ),
        const SizedBox(height: 12),
        TextFormField(
          key: const Key('scan_needs_info_unit'),
          initialValue: state.draftUnit,
          decoration: InputDecoration(labelText: l10n.scanUnitLabel),
          onChanged: controller.updateDraftUnit,
        ),
      ],
    );
  }
}
