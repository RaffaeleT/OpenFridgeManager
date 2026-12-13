import 'package:flutter/material.dart';

import '../../../domain/entities/entities.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../scan_notices.dart';
import '../scan_session_controller.dart';
import '../scan_session_state.dart';

/// Card with the product description text box and category/location combos.
///
/// Used behind `Dettagli ›` in [ScanStep.needsInfo] (ADR-10): the name field
/// itself is already shown inline by `ScanFocusPanel` with autofocus, so this
/// card's own name field and this one act on the same
/// [ScanSessionState.draftName] through [ScanSessionController.updateDraftName]
/// — there is no lock/edit toggle here, unlike the legacy "add" flow this
/// replaces, because `needsInfo` only exists when the product still needs
/// these fields filled in by hand.
class ScanProductCard extends StatefulWidget {
  /// Creates the product card, reading/writing through [controller].
  const ScanProductCard({
    required this.controller,
    required this.state,
    required this.categories,
    required this.locations,
    super.key,
  });

  /// The controller owning the session state.
  final ScanSessionController controller;

  /// The current session state (passed in rather than read from [controller]
  /// directly so this widget rebuilds only when the owning
  /// `ListenableBuilder` says so, matching the rest of the scan panel).
  final ScanSessionState state;

  /// Available categories for the category combo.
  final List<ProductCategory> categories;

  /// Available storage locations for the location combo.
  final List<StorageLocation> locations;

  @override
  State<ScanProductCard> createState() => _ScanProductCardState();
}

class _ScanProductCardState extends State<ScanProductCard> {
  late final TextEditingController _nameController = TextEditingController(
    text: widget.state.draftName,
  );
  late final TextEditingController _brandController = TextEditingController(
    text: widget.state.draftBrand ?? '',
  );

  @override
  void didUpdateWidget(covariant ScanProductCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The lookup result (or an edit elsewhere, e.g. the inline name field)
    // replaces `state` wholesale rather than mutating these controllers
    // directly (see `ScanSessionState`'s class doc comment), so the text
    // actually shown by each field must be re-synced here: a
    // `TextEditingController` is not reset by rebuilding the `TextFormField`
    // that owns it, unlike `initialValue`, which the framework only honours
    // on the very first build of a given element/key.
    _syncController(_nameController, widget.state.draftName);
    _syncController(_brandController, widget.state.draftBrand ?? '');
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final controller = widget.controller;
    final state = widget.state;
    final categories = widget.categories;
    final locations = widget.locations;

    return Card(
      key: const Key('scan_product_card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.scanProductCardTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (state.lookupNotice != null) ...[
              const SizedBox(height: 8),
              _NoticeBanner(
                notice: state.lookupNotice!,
                barcode: state.barcode,
              ),
            ],
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('scan_name_field'),
              controller: _nameController,
              decoration: InputDecoration(labelText: l10n.scanNameLabel),
              onChanged: controller.updateDraftName,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('scan_brand_field'),
              controller: _brandController,
              decoration: InputDecoration(labelText: l10n.scanBrandLabel),
              onChanged: controller.updateDraftBrand,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: const Key('scan_category_field'),
              // Only a value among the items (a dropdown whose value matches
              // no item asserts): the draft may name a category deleted by
              // another member of the shared pantry (ADR-11, D3).
              initialValue: categories.any((c) => c.id == state.draftCategoryId)
                  ? state.draftCategoryId
                  : null,
              decoration: InputDecoration(labelText: l10n.scanCategoryLabel),
              items: [
                for (final category in categories)
                  DropdownMenuItem(
                    value: category.id,
                    child: Text(category.name),
                  ),
              ],
              onChanged: (value) {
                if (value != null) {
                  controller.selectDraftCategory(value);
                }
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: const Key('scan_location_field'),
              initialValue: locations.any((l) => l.id == state.draftLocationId)
                  ? state.draftLocationId
                  : null,
              decoration: InputDecoration(labelText: l10n.scanLocationLabel),
              items: [
                for (final location in locations)
                  DropdownMenuItem(
                    value: location.id,
                    child: Text(location.name),
                  ),
              ],
              onChanged: (value) {
                if (value != null) {
                  controller.selectDraftLocation(value);
                }
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('scan_unit_field'),
              initialValue: state.draftUnit,
              decoration: InputDecoration(labelText: l10n.scanUnitLabel),
              onChanged: controller.updateDraftUnit,
            ),
          ],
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
