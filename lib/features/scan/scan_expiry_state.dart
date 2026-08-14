import '../../data/ocr/expiry_date_parser.dart';
import '../../domain/entities/entities.dart';

/// Outcome of resolving which product an expiry-date scan should update.
enum ScanExpiryProductNotice {
  /// The scanned barcode matches no product currently in the inventory.
  productNotFound,

  /// The scanned barcode matches more than one product; the flow cannot tell
  /// which one to update without more information from the user, so no
  /// product is preselected.
  ambiguousProduct,
}

/// Outcome of running OCR + [ExpiryDateParser] on a captured photo.
enum ScanExpiryOcrNotice {
  /// The photo could not be captured or processed (permission, camera
  /// error, or the recognizer itself failing).
  captureFailed,

  /// The photo was processed but no plausible expiry date was found in it.
  noDateRecognized,
}

/// State of the "recognize expiry date" scan flow (see [ScanExpiryController]).
///
/// Immutable; the controller replaces it wholesale on every step, matching
/// the pattern used by [ScanAddState] for the "add" flow.
class ScanExpiryState {
  /// Creates the initial state: no barcode scanned yet, nothing resolved.
  const ScanExpiryState({
    this.barcode,
    this.product,
    this.productNotice,
    this.isResolvingProduct = false,
    this.isRecognizingText,
    this.recognizedDate,
    this.recognizedGranularity,
    this.ocrNotice,
    this.expiryDate,
    this.isSaving = false,
    this.saveError,
    this.savedProduct,
  });

  /// Barcode last decoded by the camera, if any.
  final String? barcode;

  /// The existing product this flow will update, once resolved from
  /// [barcode] via `ProductItemsRepository.findByBarcode`. `null` until
  /// resolved (or if resolution failed, see [productNotice]).
  final ProductItem? product;

  /// Explains why [product] is `null` after a resolution attempt completed,
  /// or is `null` itself while no attempt has completed yet or resolution
  /// succeeded.
  final ScanExpiryProductNotice? productNotice;

  /// Whether a product-resolution lookup (`findByBarcode`) is in flight.
  final bool isResolvingProduct;

  /// Whether OCR + parsing is in flight. `null` before any capture has been
  /// attempted (as opposed to `false`, "attempted and finished"), so the UI
  /// can tell "never tried" apart from "tried and done".
  final bool? isRecognizingText;

  /// The date recognized by [ExpiryDateParser], if any. Kept alongside
  /// [expiryDate] (the value actually shown/edited in the datepicker) since
  /// [expiryDate] may since have been overridden by the user; this field
  /// only reflects what OCR found.
  final DateTime? recognizedDate;

  /// The granularity of [recognizedDate] (exact day vs. month-only,
  /// resolved to the last day of the month). `null` iff [recognizedDate] is.
  final ExpiryDateGranularity? recognizedGranularity;

  /// Explains why no date was prefilled after an OCR attempt completed.
  /// `null` while no attempt has completed, or a date was found.
  final ScanExpiryOcrNotice? ocrNotice;

  /// The date currently shown in the datepicker: prefilled from
  /// [recognizedDate] when OCR succeeds, otherwise edited/confirmed by the
  /// user.
  final DateTime? expiryDate;

  /// Whether a save (`InventoryActions.setExpiry`) is in flight.
  final bool isSaving;

  /// Message describing why the last save attempt failed, if any.
  final String? saveError;

  /// The product as it was just after a successful save, so the calling
  /// page can show a confirmation and pop.
  final ProductItem? savedProduct;

  /// Whether a product to update has been resolved.
  bool get hasProduct => product != null;

  /// Returns a copy of this state with the given fields replaced.
  ScanExpiryState copyWith({
    String? barcode,
    ProductItem? product,
    bool clearProduct = false,
    ScanExpiryProductNotice? productNotice,
    bool clearProductNotice = false,
    bool? isResolvingProduct,
    bool? isRecognizingText,
    DateTime? recognizedDate,
    bool clearRecognizedDate = false,
    ExpiryDateGranularity? recognizedGranularity,
    ScanExpiryOcrNotice? ocrNotice,
    bool clearOcrNotice = false,
    DateTime? expiryDate,
    bool clearExpiryDate = false,
    bool? isSaving,
    String? saveError,
    bool clearSaveError = false,
    ProductItem? savedProduct,
  }) {
    return ScanExpiryState(
      barcode: barcode ?? this.barcode,
      product: clearProduct ? null : (product ?? this.product),
      productNotice: clearProductNotice
          ? null
          : (productNotice ?? this.productNotice),
      isResolvingProduct: isResolvingProduct ?? this.isResolvingProduct,
      isRecognizingText: isRecognizingText ?? this.isRecognizingText,
      recognizedDate: clearRecognizedDate
          ? null
          : (recognizedDate ?? this.recognizedDate),
      recognizedGranularity: clearRecognizedDate
          ? null
          : (recognizedGranularity ?? this.recognizedGranularity),
      ocrNotice: clearOcrNotice ? null : (ocrNotice ?? this.ocrNotice),
      expiryDate: clearExpiryDate ? null : (expiryDate ?? this.expiryDate),
      isSaving: isSaving ?? this.isSaving,
      saveError: clearSaveError ? null : (saveError ?? this.saveError),
      savedProduct: savedProduct ?? this.savedProduct,
    );
  }
}
