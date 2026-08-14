import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../../core/result.dart';
import 'text_recognition_service.dart';

/// [TextRecognitionService] backed by `google_mlkit_text_recognition`.
///
/// # Lifecycle
///
/// [TextRecognizer] owns native (platform-side) resources and must be
/// released with [TextRecognizer.close] once it is no longer needed, or it
/// leaks native memory for the lifetime of the app. This class creates one
/// recognizer per instance and exposes [close] for callers to release it
/// when the owning screen/provider is disposed (mirroring
/// `MobileBarcodeScanner.dispose`); it is safe to call [close] more than
/// once.
///
/// # Camera / file access
/// This service only reads an already-captured image from [imagePath]; it
/// does not itself request the camera permission (that is the barcode
/// scanner's/camera capture flow's responsibility, same as for the OFF scan
/// flow). A missing/unreadable file, or one ML Kit cannot process, is
/// reported as a [Failure] rather than thrown.
class MlkitTextRecognitionService implements TextRecognitionService {
  /// Creates the service with its own [TextRecognizer].
  ///
  /// [script] defaults to Latin, which covers both English and Italian
  /// packaging text.
  MlkitTextRecognitionService({
    TextRecognitionScript script = TextRecognitionScript.latin,
  }) : _recognizer = TextRecognizer(script: script);

  final TextRecognizer _recognizer;
  bool _closed = false;

  @override
  Future<Result<String>> recognizeText(String imagePath) async {
    if (_closed) {
      return const Result.failure(
        Failure('Cannot recognize text: this recognizer has been closed.'),
      );
    }

    final file = File(imagePath);
    if (!file.existsSync()) {
      return Result.failure(Failure('Image file not found: $imagePath'));
    }

    try {
      final inputImage = InputImage.fromFilePath(imagePath);
      final result = await _recognizer.processImage(inputImage);
      return Result.success(result.text);
    } catch (error) {
      return Result.failure(
        Failure('Text recognition failed for $imagePath: $error', cause: error),
      );
    }
  }

  /// Releases the underlying [TextRecognizer]'s native resources.
  ///
  /// Must be called exactly once when this service is no longer needed (a
  /// second call is a harmless no-op). Failing to call this leaks native
  /// memory, since ML Kit's recognizer is not garbage collected like a plain
  /// Dart object.
  Future<void> close() async {
    if (_closed) {
      return;
    }
    _closed = true;
    await _recognizer.close();
  }
}
