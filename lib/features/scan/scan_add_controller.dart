import 'package:flutter/foundation.dart';

import '../../core/result.dart';
import '../../data/off/off_failure_reason.dart';
import '../../data/off/off_lookup_result.dart';
import '../../data/off/off_lookup_service.dart';
import '../../data/ocr/expiry_date_parser.dart';
import '../../data/ocr/text_recognition_service.dart';
import '../../domain/entities/entities.dart';
import '../../domain/repositories/product_items_repository.dart';
import '../../domain/services/inventory_actions.dart';
import 'scan_add_state.dart';
import 'scan_expiry_state.dart' show ScanExpiryOcrNotice;

/// Drives the "add" scan flow: resolves a scanned barcode through
/// [OffLookupService], exposes the resulting form as a [ScanAddState], and
/// saves it via [InventoryActions.add].
///
/// A plain [ChangeNotifier] (rather than a `@riverpod` `Notifier`) because its
/// dependencies ([OffLookupService], [InventoryActions]) are themselves
/// resolved asynchronously by other providers; the scan page builds this
/// controller once both are available and disposes it with the page, instead
/// of adding another async provider layer for what is inherently
/// screen-scoped, discardable state (there is nothing to keep alive once the
/// user leaves the scan page).
class ScanAddController extends ChangeNotifier {
  /// Creates a controller backed by [_lookupService], [_inventoryActions],
  /// [_textRecognitionService] and [_parser].
  ScanAddController({
    required this._lookupService,
    required this._inventoryActions,
    required this._textRecognitionService,
    this._parser = const ExpiryDateParser(),
  });

  final OffLookupService _lookupService;
  final InventoryActions _inventoryActions;
  final TextRecognitionService _textRecognitionService;
  final ExpiryDateParser _parser;

  ScanAddState _state = const ScanAddState();

  /// The current form state.
  ScanAddState get state => _state;

  void _update(ScanAddState Function(ScanAddState) transform) {
    _state = transform(_state);
    notifyListeners();
  }

  /// Resolves [barcode] and updates [state] accordingly.
  ///
  /// Ignored while a lookup is already in flight, so a second detection of
  /// the same/another code while the first lookup is still pending cannot
  /// race and overwrite a result with a stale one out of order.
  ///
  /// [now] is forwarded to [OffLookupService.lookup] to decide cache
  /// freshness; it defaults to the real clock and only exists so tests can
  /// deterministically exercise the "expired cache, offline" (stale) path
  /// without waiting for a TTL to actually elapse.
  Future<void> onBarcodeDetected(String barcode, {DateTime? now}) async {
    if (_state.isLookingUp) {
      return;
    }
    _update(
      (s) => s.copyWith(
        barcode: barcode,
        isLookingUp: true,
        clearNotice: true,
        clearSaveError: true,
      ),
    );

    final result = await _lookupService.lookup(barcode, now: now);
    switch (result) {
      case Success<OffLookupResult>(:final value):
        _applyLookupSuccess(barcode, value);
      case FailureResult<OffLookupResult>(:final failure):
        _applyLookupFailure(barcode, failure);
    }
  }

  void _applyLookupSuccess(String barcode, OffLookupResult result) {
    final product = result.product;
    final categoryId = product.offCategoryTag != null
        ? _categoryIdForOffTag(product.offCategoryTag!)
        : null;
    _update(
      (s) => s.copyWith(
        barcode: barcode,
        name: product.name,
        brand: product.brand ?? '',
        categoryId: categoryId,
        locationId: (s.locationId == null && categoryId != null)
            ? _defaultLocationIdForCategory(categoryId)
            : null,
        isLocked: true,
        notice: result.isStale ? ScanLookupNotice.stale : null,
        clearNotice: !result.isStale,
        isLookingUp: false,
      ),
    );
  }

  /// Resolves an OFF category tag to this app's built-in category id.
  ///
  /// Overridable by tests/callers that need a different mapping; defaults to
  /// `null` (no category preselected) since [ScanAddController] itself has no
  /// dependency on the categories repository. The scan page supplies the
  /// real mapping via [categoryIdForOffTag].
  String? Function(String offTag) categoryIdForOffTag = (_) => null;

  String? _categoryIdForOffTag(String offTag) => categoryIdForOffTag(offTag);

  /// Resolves a category id to its default storage location, if any.
  ///
  /// Overridable by tests/callers, same pattern as [categoryIdForOffTag];
  /// defaults to `null` (no location preselected). The scan page supplies the
  /// real mapping via [defaultLocationIdForCategory].
  String? Function(String categoryId) defaultLocationIdForCategory = (_) =>
      null;

  String? _defaultLocationIdForCategory(String categoryId) =>
      defaultLocationIdForCategory(categoryId);

  void _applyLookupFailure(String barcode, Failure failure) {
    final reason = failure.cause;
    final notice = reason is OffFailureReason
        ? ScanLookupNotice.fromFailure(reason)
        : ScanLookupNotice.lookupFailed;
    _update(
      (s) => s.copyWith(
        barcode: barcode,
        isLocked: false,
        notice: notice,
        isLookingUp: false,
      ),
    );
  }

  /// Unlocks the product/expiry cards for manual editing.
  ///
  /// A no-op if the card is already unlocked, so a tap while editing does not
  /// spuriously notify listeners.
  void unlock() {
    if (!_state.isLocked) {
      return;
    }
    _update((s) => s.copyWith(isLocked: false));
  }

  /// Applies an in-place edit to the form fields.
  void updateName(String name) => _update((s) => s.copyWith(name: name));

  /// Applies an in-place edit to the brand field.
  void updateBrand(String brand) => _update((s) => s.copyWith(brand: brand));

  /// Selects the category.
  ///
  /// Also preselects the category's default storage location, but only when
  /// no location has been chosen yet — manually picking a location (here or
  /// via a previous category) is never overwritten by this.
  void selectCategory(String categoryId) => _update(
    (s) => s.copyWith(
      categoryId: categoryId,
      locationId: s.locationId == null
          ? _defaultLocationIdForCategory(categoryId)
          : null,
    ),
  );

  /// Selects the storage location.
  void selectLocation(String locationId) =>
      _update((s) => s.copyWith(locationId: locationId));

  /// Applies an in-place edit to the quantity field.
  void updateQuantity(double quantity) =>
      _update((s) => s.copyWith(quantity: quantity));

  /// Applies an in-place edit to the unit field.
  void updateUnit(String unit) => _update((s) => s.copyWith(unit: unit));

  /// Sets the expiry date.
  void setExpiryDate(DateTime date) =>
      _update((s) => s.copyWith(expiryDate: date));

  /// Clears the expiry date.
  void clearExpiryDate() => _update((s) => s.copyWith(clearExpiryDate: true));

  /// Runs OCR + [ExpiryDateParser] on the photo at [imagePath] and, if a
  /// plausible date is found, prefills [ScanAddState.expiryDate] with it.
  ///
  /// Never throws and never leaves the datepicker in an inconsistent state:
  /// a capture/recognition failure or "no date found" both simply report a
  /// [ScanExpiryOcrNotice] and leave [ScanAddState.expiryDate] as it was
  /// (`null` on a first attempt), for the user to fill in manually.
  Future<void> recognizeExpiryDate(String imagePath, {DateTime? now}) async {
    _update((s) => s.copyWith(isRecognizingText: true, clearOcrNotice: true));

    final result = await _textRecognitionService.recognizeText(imagePath);
    switch (result) {
      case Success<String>(:final value):
        _applyRecognizedText(value, now: now);
      case FailureResult<String>():
        _update(
          (s) => s.copyWith(
            isRecognizingText: false,
            ocrNotice: ScanExpiryOcrNotice.captureFailed,
          ),
        );
    }
  }

  void _applyRecognizedText(String text, {DateTime? now}) {
    final match = _parser.parse(text, now: now);
    if (match == null) {
      _update(
        (s) => s.copyWith(
          isRecognizingText: false,
          ocrNotice: ScanExpiryOcrNotice.noDateRecognized,
        ),
      );
      return;
    }
    _update(
      (s) => s.copyWith(
        isRecognizingText: false,
        recognizedDate: match.date,
        recognizedGranularity: match.granularity,
        expiryDate: match.date,
      ),
    );
  }

  /// Validates the current form for a minimal set of required fields before
  /// attempting a save, returning a localized-message key the caller maps to
  /// user-facing text, or `null` when the form is valid.
  ///
  /// Kept separate from [InventoryActions.add]'s own validation (which also
  /// runs, redundantly but harmlessly, when [save] is called) so the scan
  /// page can show field-level errors without waiting for a round trip.
  ScanValidationError? validate() {
    if (_state.name.trim().isEmpty) {
      return ScanValidationError.nameRequired;
    }
    if (_state.categoryId == null || _state.categoryId!.trim().isEmpty) {
      return ScanValidationError.categoryRequired;
    }
    if (_state.locationId == null || _state.locationId!.trim().isEmpty) {
      return ScanValidationError.locationRequired;
    }
    if (_state.quantity <= 0) {
      return ScanValidationError.quantityInvalid;
    }
    if (_state.unit.trim().isEmpty) {
      return ScanValidationError.unitRequired;
    }
    return null;
  }

  /// Saves the current form via [InventoryActions.add].
  ///
  /// Returns the created [ProductItem] on success. On failure, updates
  /// [state].saveError with [Failure.message] and returns `null`; the message
  /// comes straight from [InventoryActions], which already produces
  /// user-presentable text for every validation/persistence failure it
  /// reports (see its doc comments), so no further mapping is needed here.
  Future<ProductItem?> save() async {
    final validationError = validate();
    if (validationError != null) {
      return null;
    }

    _update((s) => s.copyWith(isSaving: true, clearSaveError: true));
    final result = await _inventoryActions.add(
      NewProductItem(
        name: _state.name.trim(),
        brand: (_state.brand?.trim().isEmpty ?? true)
            ? null
            : _state.brand!.trim(),
        barcode: _state.barcode,
        categoryId: _state.categoryId!,
        locationId: _state.locationId!,
        quantity: _state.quantity,
        unit: _state.unit.trim(),
        expiryDate: _state.expiryDate,
      ),
    );

    switch (result) {
      case Success<ProductItem>(:final value):
        _update((s) => s.copyWith(isSaving: false));
        return value;
      case FailureResult<ProductItem>(:final failure):
        _update((s) => s.copyWith(isSaving: false, saveError: failure.message));
        return null;
    }
  }
}

/// Field-level validation failures for the "add" scan form, mapped to
/// localized text by the scan page (`ScanPage`/`ProductCard`).
enum ScanValidationError {
  /// The product name is empty.
  nameRequired,

  /// No category was selected.
  categoryRequired,

  /// No storage location was selected.
  locationRequired,

  /// The quantity is not a positive number.
  quantityInvalid,

  /// The unit is empty.
  unitRequired,
}
