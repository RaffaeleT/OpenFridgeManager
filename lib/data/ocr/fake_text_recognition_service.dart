import '../../core/result.dart';
import 'text_recognition_service.dart';

/// In-memory [TextRecognitionService] used by tests, since ML Kit needs a
/// real platform channel it does not have in `flutter_test`.
///
/// Exposed from `lib/` (rather than under `test/`) so both this app's tests
/// and any future manual/demo harness can depend on it without reaching into
/// the test tree, matching the pattern used by `FakeBarcodeScanner`.
class FakeTextRecognitionService implements TextRecognitionService {
  /// The text returned by the next [recognizeText] call, if [failureToReturn]
  /// is not set.
  String textToReturn = '';

  /// When set, [recognizeText] returns this failure instead of
  /// [textToReturn].
  Failure? failureToReturn;

  /// Every image path passed to [recognizeText], in call order.
  final List<String> recognizedPaths = [];

  @override
  Future<Result<String>> recognizeText(String imagePath) async {
    recognizedPaths.add(imagePath);
    final failure = failureToReturn;
    if (failure != null) {
      return Result.failure(failure);
    }
    return Result.success(textToReturn);
  }
}
