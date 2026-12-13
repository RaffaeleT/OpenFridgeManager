import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/result.dart';
import '../../domain/entities/entities.dart';
import '../../domain/repositories/product_items_repository.dart';
import '../../domain/services/expiry_status_service.dart';
import '../../domain/services/service_providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/taxonomy_labels.dart';
import '../../shared/undo_snack_bar.dart';
import '../../shared/widgets/expiry_text.dart';
import '../../shared/widgets/fab_stack.dart';
import '../../shared/widgets/location_dot.dart';
import '../../shared/widgets/manual_date_dialog.dart';
import '../../shared/widgets/status_dot.dart';
import '../settings/settings_providers.dart';
import 'detail_providers.dart';

/// Product detail page, reached from the Home/Overview/Inventory lists.
///
/// Shows every relevant field (name, brand, category, location, quantity/
/// unit, expiry date, notes, barcode) and lets the user edit or remove the
/// product. Every mutation goes exclusively through [InventoryActions]:
/// this widget never touches a DAO or repository to write.
class DetailPage extends ConsumerWidget {
  const DetailPage({required this.itemId, super.key});

  /// The id of the [ProductItem] being displayed.
  final String itemId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final itemAsync = ref.watch(watchProductByIdProvider(itemId));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navDetail)),
      body: itemAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text(l10n.detailNotFound)),
        data: (item) {
          if (item == null) {
            return Center(child: Text(l10n.detailNotFound));
          }
          return _DetailBody(item: item);
        },
      ),
    );
  }
}

class _DetailBody extends ConsumerStatefulWidget {
  const _DetailBody({required this.item});

  final ProductItem item;

  @override
  ConsumerState<_DetailBody> createState() => _DetailBodyState();
}

class _DetailBodyState extends ConsumerState<_DetailBody> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _brandController;
  late final TextEditingController _quantityController;
  late final TextEditingController _unitController;
  late final TextEditingController _notesController;
  String? _categoryId;
  String? _locationId;
  DateTime? _expiryDate;
  bool _editing = false;

  @override
  void initState() {
    super.initState();
    _resetFromItem(widget.item);
  }

  void _resetFromItem(ProductItem item) {
    _nameController = TextEditingController(text: item.name);
    _brandController = TextEditingController(text: item.brand ?? '');
    _quantityController = TextEditingController(
      text: _formatQuantity(item.quantity),
    );
    _unitController = TextEditingController(text: item.unit);
    _notesController = TextEditingController(text: item.notes ?? '');
    _categoryId = item.categoryId;
    _locationId = item.locationId;
    _expiryDate = item.expiryDate;
  }

  String _formatQuantity(double quantity) {
    return quantity == quantity.roundToDouble()
        ? quantity.toInt().toString()
        : quantity.toString();
  }

  @override
  void didUpdateWidget(covariant _DetailBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_editing && oldWidget.item.id == widget.item.id) {
      // The stream re-emitted the same product (e.g. another device's
      // change): refresh the read-only display, but never clobber the
      // user's in-progress edits.
      _nameController.text = widget.item.name;
      _brandController.text = widget.item.brand ?? '';
      _quantityController.text = _formatQuantity(widget.item.quantity);
      _unitController.text = widget.item.unit;
      _notesController.text = widget.item.notes ?? '';
      _categoryId = widget.item.categoryId;
      _locationId = widget.item.locationId;
      _expiryDate = widget.item.expiryDate;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _quantityController.dispose();
    _unitController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    // Deleted rows included (ADR-11, D3): after a sync the product may sit in
    // a category or location another member deleted. It is shown under its
    // last name, marked as deleted; editing offers it only as the current,
    // disabled value, and saving requires choosing a live one.
    final locationsAsync = ref.watch(watchLocationsIncludingDeletedProvider);
    final categoriesAsync = ref.watch(watchCategoriesIncludingDeletedProvider);
    final rulesAsync = ref.watch(watchStatusRulesProvider);
    final locations = locationsAsync.value ?? const <StorageLocation>[];
    final categories = categoriesAsync.value ?? const <ProductCategory>[];
    final rules = rulesAsync.value ?? const <StatusRule>[];
    final item = widget.item;

    final currentLocation = locations
        .where((l) => l.id == item.locationId)
        .cast<StorageLocation?>()
        .firstOrNull;
    final currentCategory = categories
        .where((c) => c.id == item.categoryId)
        .cast<ProductCategory?>()
        .firstOrNull;
    final deletedLocationIds = {
      for (final location in locations)
        if (location.isDeleted) location.id,
    };
    final deletedCategoryIds = {
      for (final category in categories)
        if (category.isDeleted) category.id,
    };
    final categoryChoices = [
      for (final category in categories)
        if (!category.isDeleted || category.id == _categoryId) category,
    ];
    final locationChoices = [
      for (final location in locations)
        if (!location.isDeleted || location.id == _locationId) location,
    ];
    const expiryStatusService = ExpiryStatusService();
    final status = expiryStatusService.resolve(
      expiryDate: item.expiryDate,
      rules: rules,
    );

    return Form(
      key: _formKey,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          16 + FabStack.clearanceBelowContentOf(context),
        ),
        children: [
          Row(
            children: [
              if (currentLocation != null) ...[
                StatusDot(status: status),
                const SizedBox(width: 8),
                LocationDot(location: currentLocation),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: _editing
                    ? TextFormField(
                        key: const Key('detail_name'),
                        controller: _nameController,
                        decoration: InputDecoration(labelText: l10n.navDetail),
                        validator: (value) =>
                            (value == null || value.trim().isEmpty)
                            ? l10n.settingsNameRequired
                            : null,
                      )
                    : Text(
                        item.name,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _field(
            label: l10n.detailFieldBrand,
            editing: _editing,
            display: item.brand ?? '',
            child: TextFormField(
              key: const Key('detail_brand'),
              controller: _brandController,
            ),
          ),
          _field(
            label: l10n.detailFieldCategory,
            editing: _editing,
            display: currentCategory == null
                ? ''
                : categoryLabel(l10n, currentCategory),
            child: DropdownButtonFormField<String>(
              key: const Key('detail_category'),
              // Only a value among the items: a dropdown whose value matches
              // no item asserts.
              initialValue: categoryChoices.any((c) => c.id == _categoryId)
                  ? _categoryId
                  : null,
              items: [
                for (final category in categoryChoices)
                  DropdownMenuItem(
                    value: category.id,
                    enabled: !category.isDeleted,
                    child: Text(categoryLabel(l10n, category)),
                  ),
              ],
              onChanged: (value) => setState(() => _categoryId = value),
              // On the value that is saved, not on the field's.
              validator: (_) => deletedCategoryIds.contains(_categoryId)
                  ? l10n.detailCategoryDeleted
                  : null,
            ),
          ),
          _field(
            label: l10n.detailFieldLocation,
            editing: _editing,
            display: currentLocation == null
                ? ''
                : locationLabel(l10n, currentLocation),
            child: DropdownButtonFormField<String>(
              key: const Key('detail_location'),
              initialValue: locationChoices.any((l) => l.id == _locationId)
                  ? _locationId
                  : null,
              items: [
                for (final location in locationChoices)
                  DropdownMenuItem(
                    value: location.id,
                    enabled: !location.isDeleted,
                    child: Text(locationLabel(l10n, location)),
                  ),
              ],
              onChanged: (value) => setState(() => _locationId = value),
              validator: (_) => deletedLocationIds.contains(_locationId)
                  ? l10n.detailLocationDeleted
                  : null,
            ),
          ),
          _field(
            label: l10n.detailFieldQuantity,
            editing: _editing,
            display: '${_formatQuantity(item.quantity)} ${item.unit}',
            child: Row(
              children: [
                Expanded(
                  child: TextFormField(
                    key: const Key('detail_quantity'),
                    controller: _quantityController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: (value) {
                      final parsed = double.tryParse(value ?? '');
                      return (parsed == null || parsed <= 0)
                          ? l10n.scanQuantityInvalid
                          : null;
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    key: const Key('detail_unit'),
                    controller: _unitController,
                    validator: (value) =>
                        (value == null || value.trim().isEmpty)
                        ? l10n.scanUnitRequired
                        : null,
                  ),
                ),
              ],
            ),
          ),
          _field(
            label: l10n.detailFieldExpiryDate,
            editing: _editing,
            display:
                expiryText(
                  l10n,
                  expiryStatusService.daysUntilExpiry(
                    expiryDate: item.expiryDate,
                  ),
                ) ??
                l10n.detailFieldNoExpiryDate,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _expiryDate == null
                        ? l10n.detailFieldNoExpiryDate
                        : MaterialLocalizations.of(context)
                              .formatMediumDate(_expiryDate!),
                  ),
                ),
                // Typed entry sits next to (not instead of) the calendar:
                // see [showManualDateDialog]. Same pairing as the two scan
                // expiry call sites, rendered as icon buttons to match this
                // page's existing idiom.
                IconButton(
                  key: const Key('detail_type_expiry'),
                  icon: const Icon(Icons.keyboard),
                  tooltip: l10n.manualDateAction,
                  onPressed: () => _typeExpiryDate(context),
                ),
                IconButton(
                  key: const Key('detail_pick_expiry'),
                  icon: const Icon(Icons.calendar_today),
                  tooltip: l10n.scanPickDate,
                  onPressed: () => _pickExpiryDate(context),
                ),
                if (_expiryDate != null)
                  IconButton(
                    key: const Key('detail_clear_expiry'),
                    icon: const Icon(Icons.clear),
                    tooltip: l10n.scanClearDate,
                    onPressed: () => setState(() => _expiryDate = null),
                  ),
              ],
            ),
          ),
          _field(
            label: l10n.detailFieldNotes,
            editing: _editing,
            display: item.notes ?? '',
            child: TextFormField(
              key: const Key('detail_notes'),
              controller: _notesController,
              maxLines: 3,
            ),
          ),
          if (item.barcode != null)
            _field(
              label: l10n.detailFieldBarcode,
              editing: false,
              display: item.barcode!,
              child: Text(item.barcode!),
            ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (_editing) ...[
                TextButton(
                  key: const Key('detail_cancel'),
                  onPressed: () => setState(() {
                    _editing = false;
                    _resetFromItem(item);
                  }),
                  child: Text(l10n.actionCancel),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  key: const Key('detail_save'),
                  onPressed: _save,
                  child: Text(l10n.actionSave),
                ),
              ] else ...[
                OutlinedButton.icon(
                  key: const Key('detail_edit'),
                  onPressed: () => setState(() => _editing = true),
                  icon: const Icon(Icons.edit),
                  label: Text(l10n.actionEdit),
                ),
                const SizedBox(width: 8),
                FilledButton.tonalIcon(
                  key: const Key('detail_remove'),
                  onPressed: _remove,
                  icon: const Icon(Icons.delete_outline),
                  label: Text(l10n.detailRemove),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _field({
    required String label,
    required bool editing,
    required String display,
    required Widget child,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: editing
          ? child
          : Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 120,
                    child: Text(
                      label,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  Expanded(child: Text(display)),
                ],
              ),
            ),
    );
  }

  Future<void> _typeExpiryDate(BuildContext context) async {
    final typed = await showManualDateDialog(context, initialDate: _expiryDate);
    if (typed != null && mounted) {
      setState(() => _expiryDate = typed);
    }
  }

  Future<void> _pickExpiryDate(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiryDate ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 20),
    );
    if (picked != null) {
      setState(() => _expiryDate = picked);
    }
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final actions = await ref.read(inventoryActionsProvider.future);
    final quantity = double.parse(_quantityController.text);
    final result = await actions.update(
      widget.item.id,
      ProductItemChanges(
        name: _nameController.text.trim(),
        brand: _brandController.text.trim().isEmpty
            ? null
            : _brandController.text.trim(),
        categoryId: _categoryId,
        locationId: _locationId,
        quantity: quantity,
        unit: _unitController.text.trim(),
        expiryDate: _expiryDate,
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
      ),
    );

    if (!mounted) return;

    switch (result) {
      case Success<ProductItem>():
        setState(() => _editing = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.detailSaved)));
      case FailureResult<ProductItem>():
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.detailSaveFailed)));
    }
  }

  Future<void> _remove() async {
    // Captured before the mutation: a successful removal makes
    // `watchProductByIdProvider` emit `null`, which `DetailPage` reacts to by
    // swapping this widget out for the "not found" message — unmounting this
    // State before the snackbar (attached to the *root* `ScaffoldMessenger`,
    // which outlives this screen) is even shown, let alone before the user
    // gets a chance to tap "Undo". `messenger`, `l10n` and `container` are
    // captured up front so both the snackbar and its Undo action keep
    // working after that happens.
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context)!;
    final container = ProviderScope.containerOf(context);

    final actions = await container.read(inventoryActionsProvider.future);
    final result = await actions.remove(widget.item.id);

    switch (result) {
      case Success<ProductItem>(:final value):
        messenger.showSnackBar(
          SnackBar(
            content: Text(l10n.detailRemoved(value.name)),
            persist: false,
            duration: kUndoSnackBarDuration,
            action: SnackBarAction(
              label: l10n.detailUndo,
              onPressed: () =>
                  _undoRemove(container, messenger, l10n, value.id),
            ),
          ),
        );
      case FailureResult<ProductItem>():
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.detailRemoveFailed)),
        );
    }
  }

  Future<void> _undoRemove(
    ProviderContainer container,
    ScaffoldMessengerState messenger,
    AppLocalizations l10n,
    String id,
  ) async {
    final actions = await container.read(inventoryActionsProvider.future);
    final result = await actions.undoRemove(id);

    if (result.isFailure) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.detailRestoreFailed)));
    }
  }
}
