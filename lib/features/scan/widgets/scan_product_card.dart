import 'package:flutter/material.dart';

import '../../../domain/entities/entities.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../scan_add_controller.dart';
import '../scan_add_state.dart';

/// Card with the product description text box and category/location combos.
///
/// Locked (view-only) by default when the barcode was recognized
/// ([ScanAddState.isLocked]); tapping anywhere on a locked card switches it
/// to edit mode via [ScanAddController.unlock]. When the product is not
/// recognized the card starts already unlocked (see
/// `ScanAddController._applyLookupFailure`), so the user can type the details
/// straight away without an extra tap.
class ScanProductCard extends StatefulWidget {
  /// Creates the product card, reading/writing through [controller].
  const ScanProductCard({
    required this.controller,
    required this.state,
    required this.categories,
    required this.locations,
    super.key,
  });

  /// The controller owning the form state.
  final ScanAddController controller;

  /// The current form state (passed in rather than read from [controller]
  /// directly so this widget rebuilds only when the owning
  /// `AnimatedBuilder`/`ListenableBuilder` says so, matching the rest of the
  /// scan page).
  final ScanAddState state;

  /// Available categories for the category combo.
  final List<ProductCategory> categories;

  /// Available storage locations for the location combo.
  final List<StorageLocation> locations;

  @override
  State<ScanProductCard> createState() => _ScanProductCardState();
}

class _ScanProductCardState extends State<ScanProductCard> {
  late final TextEditingController _nameController = TextEditingController(
    text: widget.state.name,
  );
  late final TextEditingController _brandController = TextEditingController(
    text: widget.state.brand ?? '',
  );
  late final TextEditingController _quantityController = TextEditingController(
    text: widget.state.quantity.toString(),
  );
  late final TextEditingController _unitController = TextEditingController(
    text: widget.state.unit,
  );

  @override
  void didUpdateWidget(covariant ScanProductCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The lookup result (or an unlock/relock toggle) replaces `state`
    // wholesale rather than mutating these controllers directly (see the
    // class doc comment on `ScanAddState`), so the text actually shown by
    // each field must be re-synced here: a `TextEditingController` is not
    // reset by rebuilding the `TextFormField` that owns it, unlike
    // `initialValue`, which the framework only honours on the very first
    // build of a given element/key.
    _syncController(_nameController, widget.state.name);
    _syncController(_brandController, widget.state.brand ?? '');
    _syncController(_quantityController, widget.state.quantity.toString());
    _syncController(_unitController, widget.state.unit);
  }

  void _syncController(TextEditingController controller, String value) {
    if (controller.text != value) {
      controller.text = value;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _quantityController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final controller = widget.controller;
    final state = widget.state;
    final categories = widget.categories;
    final locations = widget.locations;
    final locked = state.isLocked;

    return Card(
      key: const Key('scan_product_card'),
      child: InkWell(
        key: const Key('scan_product_card_tap'),
        onTap: locked ? controller.unlock : null,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.scanProductCardTitle,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (locked)
                    Text(
                      l10n.scanTapToEdit,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
              if (state.notice != null) ...[
                const SizedBox(height: 8),
                _NoticeBanner(notice: state.notice!, barcode: state.barcode),
              ],
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('scan_name_field'),
                controller: _nameController,
                enabled: !locked,
                decoration: InputDecoration(labelText: l10n.scanNameLabel),
                onChanged: controller.updateName,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('scan_brand_field'),
                controller: _brandController,
                enabled: !locked,
                decoration: InputDecoration(labelText: l10n.scanBrandLabel),
                onChanged: controller.updateBrand,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: const Key('scan_category_field'),
                initialValue: state.categoryId,
                decoration: InputDecoration(labelText: l10n.scanCategoryLabel),
                items: [
                  for (final category in categories)
                    DropdownMenuItem(
                      value: category.id,
                      child: Text(category.name),
                    ),
                ],
                onChanged: locked
                    ? null
                    : (value) {
                        if (value != null) {
                          controller.selectCategory(value);
                        }
                      },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: const Key('scan_location_field'),
                initialValue: state.locationId,
                decoration: InputDecoration(labelText: l10n.scanLocationLabel),
                items: [
                  for (final location in locations)
                    DropdownMenuItem(
                      value: location.id,
                      child: Text(location.name),
                    ),
                ],
                // The location is never prefilled by the OFF lookup: even a
                // recognized product still needs the user to say where they
                // put it, so this field stays editable regardless of `locked`.
                onChanged: (value) {
                  if (value != null) {
                    controller.selectLocation(value);
                  }
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      key: const Key('scan_quantity_field'),
                      controller: _quantityController,
                      enabled: !locked,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: l10n.scanQuantityLabel,
                      ),
                      onChanged: (value) {
                        final parsed = double.tryParse(value);
                        if (parsed != null) {
                          controller.updateQuantity(parsed);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      key: const Key('scan_unit_field'),
                      controller: _unitController,
                      enabled: !locked,
                      decoration: InputDecoration(
                        labelText: l10n.scanUnitLabel,
                      ),
                      onChanged: controller.updateUnit,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  const _NoticeBanner({required this.notice, required this.barcode});

  final ScanLookupNotice notice;
  final String? barcode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final message = switch (notice) {
      ScanLookupNotice.notFound => l10n.scanNotFound,
      ScanLookupNotice.stale => l10n.scanStaleData,
      ScanLookupNotice.offlineNoCache => l10n.scanOfflineNoCache,
      ScanLookupNotice.lookupFailed => l10n.scanLookupFailed,
    };
    final theme = Theme.of(context);
    return Container(
      key: const Key('scan_notice_banner'),
      width: double.infinity,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message, style: theme.textTheme.bodySmall),
          if (barcode != null)
            Text(
              l10n.scanBarcodeLabel(barcode!),
              style: theme.textTheme.bodySmall,
            ),
        ],
      ),
    );
  }
}
