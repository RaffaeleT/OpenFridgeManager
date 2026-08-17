import '../../data/off/off_failure_reason.dart';

/// Non-fatal notice shown alongside the product card/panel, explaining why
/// the prefilled data (or lack of it) looks the way it does.
///
/// Shared by [ScanSessionController] (ADR-10) and `ScanProductCard`, which the
/// `needsInfo` step of the mode-less scan screen still reuses.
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

/// Outcome of running OCR + `ExpiryDateParser` on a captured photo.
///
/// Shared by [ScanSessionController] (ADR-10) and [ScanExpirySlot]/the
/// expiry card.
enum ScanExpiryOcrNotice {
  /// The photo could not be captured or processed (permission, camera
  /// error, or the recognizer itself failing).
  captureFailed,

  /// The photo was processed but no plausible expiry date was found in it.
  noDateRecognized,
}
