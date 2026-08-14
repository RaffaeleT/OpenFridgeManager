# google_mlkit_text_recognition supports optional, separately-published script
# recognizers (Chinese, Devanagari, Japanese, Korean) that this app never
# requests — `MlkitTextRecognitionService` always builds its `TextRecognizer`
# with `TextRecognitionScript.latin` (see
# `lib/data/ocr/mlkit_text_recognition_service.dart`) — but the plugin's Dart
# method channel handler references all four script option classes
# unconditionally, so R8 sees the reference during release minification even
# though the code path is never reached. Without these rules `assembleRelease`
# fails outright with "Missing classes detected while running R8", not just a
# warning: the referenced classes belong to optional dependencies this app
# does not (and should not) pull in.
#
# These are exactly the rules the Android Gradle Plugin itself generates into
# build/app/outputs/mapping/release/missing_rules.txt for this failure; they
# are copied here rather than re-generated on every release build.
-dontwarn com.google.mlkit.vision.text.chinese.ChineseTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.chinese.ChineseTextRecognizerOptions
-dontwarn com.google.mlkit.vision.text.devanagari.DevanagariTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.devanagari.DevanagariTextRecognizerOptions
-dontwarn com.google.mlkit.vision.text.japanese.JapaneseTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.japanese.JapaneseTextRecognizerOptions
-dontwarn com.google.mlkit.vision.text.korean.KoreanTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.korean.KoreanTextRecognizerOptions
