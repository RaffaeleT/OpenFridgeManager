import '../../core/result.dart';

/// Recognizes text in a photo.
///
/// Deliberately generic ("give me the text you can read in this image"),
/// **not** "give me an expiry date": this is the seam a future receipt-scan
/// flow (see `docs/housekeeping.md`'s "Future development" section) plugs
/// into without needing a different service, since receipts and expiry
/// labels alike start from "recognize the text in this photo". Turning raw
/// text into an expiry date is [ExpiryDateParser]'s job, a separate, pure
/// function with no OCR/camera dependency of its own.
///
/// Implementations must never throw: every failure mode (camera/file access,
/// an unprocessable image, the recognizer itself failing) is reported
/// through [Result.failure].
abstract interface class TextRecognitionService {
  /// Recognizes and returns all text found in the image at [imagePath].
  ///
  /// Returns the empty string (wrapped in a successful [Result]) when the
  /// image is readable but no text is found in it — this is a normal
  /// outcome, not a failure. [Result.failure] is reserved for cases where
  /// recognition itself could not be attempted or completed (file missing or
  /// unreadable, unsupported image format, recognizer/platform error).
  Future<Result<String>> recognizeText(String imagePath);
}
