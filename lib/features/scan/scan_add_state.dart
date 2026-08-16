import '../../data/off/off_failure_reason.dart';
import '../../data/ocr/expiry_date_parser.dart';
import 'scan_expiry_state.dart' show ScanExpiryOcrNotice;

/// Non-fatal notice shown alongside the product card, explaining why the
/// prefilled data (or lack of it) looks the way it does.
enum ScanLookupNotice {
  /// The barcode was not found on Open Food Facts; the card starts empty
  /// (aside from the barcode itself) and in edit mode.
  notFound,

  /// The product data comes from a stale cache entry because the network was
  /// unavailable to confirm it is still accurate.
  stale,

  /// The network was unavailable (or timed out) and there was no cached copy
  /// to fall back to; the card starts empty and in edit mode.
  offlineNoCache,

  /// The lookup failed for a reason other than the above (server error,
  /// malformed response); the card starts empty and in edit mode.
  lookupFailed;

  /// Maps an [OffFailureReason] from a failed lookup with no usable cache
  /// fallback onto the matching notice.
  static ScanLookupNotice fromFailure(OffFailureReason reason) =>
      switch (reason) {
        OffFailureReason.notFound => ScanLookupNotice.notFound,
        OffFailureReason.offline ||
        OffFailureReason.timeout => ScanLookupNotice.offlineNoCache,
        OffFailureReason.serverError ||
        OffFailureReason.parsing => ScanLookupNotice.lookupFailed,
      };
}

/// Form data collected by the "add" scan flow's product/expiry cards.
///
/// Immutable; the scan page holds one of these in a [StateNotifier]-style
/// controller (`ScanAddController`) and replaces it wholesale on every edit
/// rather than mutating text controllers' owning state directly, so the
/// locked/edit transition and the save validation both read from a single
/// source of truth.
class ScanAddState {
  /// Creates the initial state for a freshly opened "add" scan session:
  /// no barcode read yet, an empty and already-editable form.
  const ScanAddState({
    this.barcode,
    this.name = '',
    this.brand,
    this.categoryId,
    this.locationId,
    this.quantity = 1,
    this.unit = 'pcs',
    this.expiryDate,
    this.isLocked = false,
    this.notice,
    this.isLookingUp = false,
    this.isRecognizingText,
    this.recognizedDate,
    this.recognizedGranularity,
    this.ocrNotice,
    this.isSaving = false,
    this.saveError,
  });

  /// Barcode last decoded by the camera, if any.
  final String? barcode;

  /// Product name, prefilled when recognized.
  final String name;

  /// Brand, prefilled when recognized and reported by Open Food Facts.
  final String? brand;

  /// Selected category id (a [ScanLookupNotice.notFound]/no-lookup-yet state
  /// leaves this `null` until the user picks one).
  final String? categoryId;

  /// Selected storage location id; never prefilled by the lookup (Open Food
  /// Facts has no notion of "where you keep it"), always chosen by the user.
  final String? locationId;

  /// Quantity to store.
  final double quantity;

  /// Unit of [quantity].
  final String unit;

  /// Expiry date picked by the user, prefilled from [recognizedDate] when OCR
  /// succeeds, otherwise edited/confirmed by the user.
  final DateTime? expiryDate;

  /// Whether the product/expiry cards are locked (view-only, recognized
  /// product) or in edit mode.
  final bool isLocked;

  /// Notice to show alongside the card, explaining a not-found/stale/offline
  /// outcome. `null` when the lookup found a fresh match, or no lookup has
  /// run yet.
  final ScanLookupNotice? notice;

  /// Whether a barcode lookup is in flight.
  final bool isLookingUp;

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

  /// Whether a save (`InventoryActions.add`) is in flight.
  final bool isSaving;

  /// Message describing why the last save attempt failed, if any. Cleared on
  /// the next edit or save attempt.
  final String? saveError;

  /// Returns a copy of this state with the given fields replaced.
  ///
  /// [notice] and [saveError] accept an explicit `null` via the `clearX`
  /// flags, mirroring the sentinel pattern used by the domain entities: a
  /// plain named parameter cannot distinguish "leave unchanged" from
  /// "clear it".
  ScanAddState copyWith({
    String? barcode,
    String? name,
    String? brand,
    String? categoryId,
    String? locationId,
    double? quantity,
    String? unit,
    DateTime? expiryDate,
    bool clearExpiryDate = false,
    bool? isLocked,
    ScanLookupNotice? notice,
    bool clearNotice = false,
    bool? isLookingUp,
    bool? isRecognizingText,
    DateTime? recognizedDate,
    bool clearRecognizedDate = false,
    ExpiryDateGranularity? recognizedGranularity,
    ScanExpiryOcrNotice? ocrNotice,
    bool clearOcrNotice = false,
    bool? isSaving,
    String? saveError,
    bool clearSaveError = false,
  }) {
    return ScanAddState(
      barcode: barcode ?? this.barcode,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      categoryId: categoryId ?? this.categoryId,
      locationId: locationId ?? this.locationId,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      expiryDate: clearExpiryDate ? null : (expiryDate ?? this.expiryDate),
      isLocked: isLocked ?? this.isLocked,
      notice: clearNotice ? null : (notice ?? this.notice),
      isLookingUp: isLookingUp ?? this.isLookingUp,
      isRecognizingText: isRecognizingText ?? this.isRecognizingText,
      recognizedDate: clearRecognizedDate
          ? null
          : (recognizedDate ?? this.recognizedDate),
      recognizedGranularity: clearRecognizedDate
          ? null
          : (recognizedGranularity ?? this.recognizedGranularity),
      ocrNotice: clearOcrNotice ? null : (ocrNotice ?? this.ocrNotice),
      isSaving: isSaving ?? this.isSaving,
      saveError: clearSaveError ? null : (saveError ?? this.saveError),
    );
  }
}
