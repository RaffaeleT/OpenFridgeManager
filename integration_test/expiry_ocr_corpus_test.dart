// Baseline measurement (T0) of the CURRENT expiry-date OCR pipeline against
// the real-world corpus in `test/ocr/` (see `test/ocr/manifest.json`).
//
// This exercises the pipeline exactly as the app uses it today:
// `MlkitTextRecognitionService.recognizeText` (needs a real platform
// channel, hence `integration_test`, not `flutter test`) followed by
// `ExpiryDateParser.parse`, with NO pre-processing. Two conditions are
// measured per photo so the value of cropping (T1) can be estimated ahead of
// time, without depending on any UI:
//   - `full`: the whole photo, unmodified — what the app does today.
//   - `roi`:  the photo cropped to the manifest's annotated ROI (using
//             `package:image`, pure crop + re-encode, no grayscale/upscale/
//             threshold — those belong to T2 and must stay out of this
//             baseline).
//
// IMPORTANT — THIS TEST IS A MEASUREMENT, NOT A QUALITY GATE.
// It intentionally does not assert on recognition accuracy: a low hit rate
// is an expected, useful finding for T0, not a failure. Do NOT add
// `expect(...)` calls that turn this into a pass/fail gate on OCR quality;
// that would defeat its purpose and likely be flaky against real-world
// photos. The only failures this test raises are structural: a missing
// `--dart-define`, an unreadable manifest, or a missing photo file.
//
// IMPORTANT — `ExpiryDateParser.now`.
// `ExpiryDateParser.parse` accepts an optional `now` for deterministic
// testing (see `lib/data/ocr/expiry_date_parser.dart`). The corpus's
// `expectedDate`s are in 2026-2030, so this test pins `now` to a fixed
// `2026-08-18` (the corpus capture date) rather than `DateTime.now()`: the
// parser's plausibility window is relative to `now`, and using the real
// clock would make this test's classification silently drift/break as real
// time passes beyond the window bounds.
//
// HOW TO RUN (see integration_test/README.md for the full walkthrough):
//   1. `adb push test/ocr <device-path>` (must include manifest.json and all
//      photos referenced by it).
//   2. `flutter test integration_test/expiry_ocr_corpus_test.dart \
//        --dart-define=OCR_CORPUS_DIR=<device-path>`
//
// The corpus directory is passed in via `--dart-define` (read with
// `String.fromEnvironment`) rather than bundled as a Flutter asset: these
// are real, sizeable JPEGs meant to live only on the test device, not to be
// shipped inside the app's asset bundle.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:integration_test/integration_test.dart';
import 'package:open_fridge_manager/data/ocr/expiry_date_parser.dart';
import 'package:open_fridge_manager/data/ocr/mlkit_text_recognition_service.dart';
import 'package:path_provider/path_provider.dart';

/// Fixed "now" for deterministic plausibility-window checks (see file
/// header). Matches the corpus's actual capture date.
final _fixedNow = DateTime(2026, 8, 18);

/// How a single (photo, condition) measurement compared to the manifest's
/// expectation.
enum _Outcome {
  /// Recognized date and granularity both match [_Entry.expectedDate] /
  /// [_Entry.expectedGranularity].
  ok,

  /// A date was recognized, but it does not match the expected one. The
  /// dangerous case: this is a false positive that would write a wrong date
  /// into inventory.
  wrongDate,

  /// The recognized date matches, but the granularity (day vs month) does
  /// not.
  wrongGranularity,

  /// OCR returned text, but the parser found no plausible date in it. A
  /// "safe" failure (nothing gets written).
  noDate,

  /// OCR returned no text at all.
  noText,
}

class _Entry {
  _Entry({
    required this.file,
    required this.expectedDate,
    required this.expectedGranularity,
    required this.printed,
    required this.roi,
    required this.distractors,
    required this.difficulty,
    required this.tags,
  });

  factory _Entry.fromJson(Map<String, dynamic> json) {
    final roiList = (json['roi'] as List<dynamic>)
        .map((e) => (e as num).toDouble())
        .toList();
    return _Entry(
      file: json['file'] as String,
      expectedDate: DateTime.parse(json['expectedDate'] as String),
      expectedGranularity:
          (json['expectedGranularity'] as String) == 'month'
          ? ExpiryDateGranularity.month
          : ExpiryDateGranularity.day,
      printed: json['printed'] as String,
      roi: roiList,
      distractors: (json['distractors'] as List<dynamic>)
          .map((e) => e as String)
          .toList(),
      difficulty: json['difficulty'] as String,
      tags: (json['tags'] as List<dynamic>).map((e) => e as String).toList(),
    );
  }

  final String file;
  final DateTime expectedDate;
  final ExpiryDateGranularity expectedGranularity;
  final String printed;
  final List<double> roi; // [x, y, w, h], normalized 0..1.
  final List<String> distractors;
  final String difficulty;
  final List<String> tags;
}

/// One (entry, condition) measurement, kept around for the final report.
class _Measurement {
  _Measurement({
    required this.entry,
    required this.condition,
    required this.outcome,
    required this.recognizedText,
    required this.recognizedMatch,
    this.matchedDistractor,
  });

  final _Entry entry;
  final String condition; // 'full' or 'roi'.
  final _Outcome outcome;
  final String recognizedText;
  final ExpiryDateMatch? recognizedMatch;
  final String? matchedDistractor;
}

/// Keeps only digits, for comparing a recognized date against distractor
/// strings that may use different separators/spacing than the date itself
/// (e.g. a lot number or a time of day that happens to share some digits).
String _digitsOnly(String s) => s.replaceAll(RegExp(r'\D'), '');

/// Whether [match]'s date, rendered as its most common numeric forms, shows
/// up (digit-for-digit) inside [distractor]. This is deliberately loose (see
/// manifest.json's `distractors` field doc): it exists to catch the
/// dangerous case of the parser locking onto a lot number/production
/// date/timestamp instead of the real expiry date, not to be a precise
/// string match.
bool _looksLikeDistractor(ExpiryDateMatch match, String distractor) {
  final d = match.date;
  final dd = d.day.toString().padLeft(2, '0');
  final mm = d.month.toString().padLeft(2, '0');
  final yyyy = d.year.toString();
  final yy = yyyy.substring(2);
  final distractorDigits = _digitsOnly(distractor);
  if (distractorDigits.isEmpty) {
    return false;
  }
  // Both 4- and 2-digit-year orderings matter here. The corpus's worst
  // false-positive risk is `260717F2` (the lot printed directly above the
  // date on PXL_20260818_102954649.jpg): read as `ddmmyy` it yields a
  // perfectly plausible 17/07/2026, and only the 2-digit-year permutations
  // below catch that.
  //
  // KNOWN LIMITATION: this only spots a distractor whose digits contain the
  // date as a CONTIGUOUS run. A parser that assembles a date from digits
  // scattered across a distractor is not detected — e.g. the lot `26/41353`
  // on PXL_20260818_102903258.jpg yielding 26/01/2027. Such cases still show
  // up as `wrongDate`, just without the `distractorMatch` annotation, so
  // read the two counts together rather than treating `distractorMatch` as
  // the complete tally of lot-derived false positives.
  final candidates = <String>[
    '$dd$mm$yyyy',
    '$mm$dd$yyyy',
    '$yyyy$mm$dd',
    '$dd$mm$yy',
    '$yy$mm$dd',
    '$mm$dd$yy',
    '$mm$yyyy',
    '$mm$yy',
    '$dd$yy',
    '$yy$mm',
  ];
  return candidates.any((c) => distractorDigits.contains(c));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const corpusDirPath = String.fromEnvironment('OCR_CORPUS_DIR');

  testWidgets('expiry OCR baseline over the real-world corpus', (
    tester,
  ) async {
    if (corpusDirPath.isEmpty) {
      fail(
        'OCR_CORPUS_DIR is not set. Push the corpus to the device (e.g. '
        '`adb push test/ocr /sdcard/Download/ocr_corpus`) and run this test '
        'with `flutter test integration_test/expiry_ocr_corpus_test.dart '
        '--dart-define=OCR_CORPUS_DIR=/sdcard/Download/ocr_corpus`. See '
        'integration_test/README.md.',
      );
    }

    final corpusDir = Directory(corpusDirPath);
    if (!corpusDir.existsSync()) {
      fail('OCR_CORPUS_DIR does not exist on the device: $corpusDirPath');
    }

    final manifestFile = File('$corpusDirPath/manifest.json');
    if (!manifestFile.existsSync()) {
      fail('manifest.json not found under OCR_CORPUS_DIR: $corpusDirPath');
    }

    final Map<String, dynamic> manifest;
    try {
      manifest =
          jsonDecode(manifestFile.readAsStringSync()) as Map<String, dynamic>;
    } catch (error) {
      fail('manifest.json could not be parsed as JSON: $error');
    }

    final entries = (manifest['entries'] as List<dynamic>)
        .map((e) => _Entry.fromJson(e as Map<String, dynamic>))
        .toList();
    if (entries.isEmpty) {
      fail('manifest.json has no entries: nothing to measure.');
    }

    const parser = ExpiryDateParser();
    final service = MlkitTextRecognitionService();
    final tempDir = await getTemporaryDirectory();
    final measurements = <_Measurement>[];

    try {
      for (final entry in entries) {
        final photoPath = '$corpusDirPath/${entry.file}';
        final photoFile = File(photoPath);
        if (!photoFile.existsSync()) {
          fail(
            'Photo listed in manifest.json is missing on device: $photoPath',
          );
        }

        // Condition 1: full photo, unmodified — what the app does today.
        measurements.add(
          await _measure(
            entry: entry,
            condition: 'full',
            imagePath: photoPath,
            service: service,
            parser: parser,
          ),
        );

        // Condition 2: photo cropped to the manifest's ROI, to quantify
        // ahead of time (T1) how much cropping alone would help. Pure crop +
        // re-encode only: no grayscale/upscale/threshold (T2's territory).
        final croppedPath = await _cropToRoi(
          sourcePath: photoPath,
          roi: entry.roi,
          outputDir: tempDir.path,
          outputName: entry.file,
        );
        measurements.add(
          await _measure(
            entry: entry,
            condition: 'roi',
            imagePath: croppedPath,
            service: service,
            parser: parser,
          ),
        );
      }
    } finally {
      await service.close();
    }

    _printReport(measurements);
  });
}

Future<_Measurement> _measure({
  required _Entry entry,
  required String condition,
  required String imagePath,
  required MlkitTextRecognitionService service,
  required ExpiryDateParser parser,
}) async {
  final textResult = await service.recognizeText(imagePath);
  final text = textResult.valueOrNull;

  if (textResult.isFailure) {
    // Structural OCR failure (unreadable file, platform error): surfaced in
    // the report as noText with the failure message so it is visible, but
    // does not fail the test (see file header: this is a measurement).
    return _Measurement(
      entry: entry,
      condition: condition,
      outcome: _Outcome.noText,
      recognizedText: '<recognition failed: ${textResult.failureOrNull}>',
      recognizedMatch: null,
    );
  }

  if (text == null || text.trim().isEmpty) {
    return _Measurement(
      entry: entry,
      condition: condition,
      outcome: _Outcome.noText,
      recognizedText: text ?? '',
      recognizedMatch: null,
    );
  }

  final match = parser.parse(text, now: _fixedNow);
  if (match == null) {
    return _Measurement(
      entry: entry,
      condition: condition,
      outcome: _Outcome.noDate,
      recognizedText: text,
      recognizedMatch: null,
    );
  }

  final matchedDistractor = entry.distractors
      .where((d) => _looksLikeDistractor(match, d))
      .cast<String?>()
      .firstWhere((_) => true, orElse: () => null);

  final _Outcome outcome;
  if (match.date == entry.expectedDate) {
    outcome = match.granularity == entry.expectedGranularity
        ? _Outcome.ok
        : _Outcome.wrongGranularity;
  } else {
    outcome = _Outcome.wrongDate;
  }

  return _Measurement(
    entry: entry,
    condition: condition,
    outcome: outcome,
    recognizedText: text,
    recognizedMatch: match,
    matchedDistractor: matchedDistractor,
  );
}

/// Crops the image at [sourcePath] to the normalized [roi] (`[x, y, w, h]`,
/// 0..1) and writes the result as a JPEG under [outputDir], returning its
/// path. Pure crop + re-encode: no other pre-processing (see file header).
Future<String> _cropToRoi({
  required String sourcePath,
  required List<double> roi,
  required String outputDir,
  required String outputName,
}) async {
  final bytes = await File(sourcePath).readAsBytes();
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    fail('Could not decode image for ROI cropping: $sourcePath');
  }

  final x = (roi[0] * decoded.width).round().clamp(0, decoded.width - 1);
  final y = (roi[1] * decoded.height).round().clamp(0, decoded.height - 1);
  final w = (roi[2] * decoded.width).round().clamp(1, decoded.width - x);
  final h = (roi[3] * decoded.height).round().clamp(1, decoded.height - y);

  final cropped = img.copyCrop(decoded, x: x, y: y, width: w, height: h);
  final outputPath = '$outputDir/roi_$outputName';
  await File(outputPath).writeAsBytes(img.encodeJpg(cropped));
  return outputPath;
}

void _printReport(List<_Measurement> measurements) {
  final byCondition = <String, List<_Measurement>>{};
  for (final m in measurements) {
    byCondition.putIfAbsent(m.condition, () => []).add(m);
  }

  debugPrint('');
  debugPrint('==================== OCR BASELINE REPORT (T0) ====================');
  debugPrint('now (pinned for the parser): $_fixedNow');
  debugPrint('total photos: ${byCondition['full']?.length ?? 0}');
  debugPrint('');

  for (final condition in ['full', 'roi']) {
    final list = byCondition[condition] ?? const <_Measurement>[];
    if (list.isEmpty) continue;

    final total = list.length;
    final okCount = list.where((m) => m.outcome == _Outcome.ok).length;
    final rate = total == 0 ? 0.0 : okCount / total * 100;

    debugPrint('--- condition: $condition ---');
    debugPrint(
      'success rate: $okCount/$total (${rate.toStringAsFixed(1)}%)',
    );

    for (final outcome in _Outcome.values) {
      final count = list.where((m) => m.outcome == outcome).length;
      debugPrint('  ${outcome.name}: $count');
    }

    debugPrint('  by difficulty:');
    final difficulties = list.map((m) => m.entry.difficulty).toSet().toList()
      ..sort();
    for (final difficulty in difficulties) {
      final subset = list.where((m) => m.entry.difficulty == difficulty);
      final subsetOk = subset.where((m) => m.outcome == _Outcome.ok).length;
      debugPrint(
        '    $difficulty: $subsetOk/${subset.length}',
      );
    }

    debugPrint('  by expected granularity:');
    for (final granularity in ExpiryDateGranularity.values) {
      final subset = list.where(
        (m) => m.entry.expectedGranularity == granularity,
      );
      if (subset.isEmpty) continue;
      final subsetOk = subset.where((m) => m.outcome == _Outcome.ok).length;
      debugPrint(
        '    ${granularity.name}: $subsetOk/${subset.length}',
      );
    }

    final wrongDates = list.where((m) => m.outcome == _Outcome.wrongDate);
    debugPrint('  wrongDate cases (${wrongDates.length}):');
    for (final m in wrongDates) {
      debugPrint(
        '    ${m.entry.file}: expected ${m.entry.expectedDate.toIso8601String().split('T').first} '
        '(printed "${m.entry.printed}") -> got '
        '${m.recognizedMatch?.date.toIso8601String().split('T').first} '
        '(${m.recognizedMatch?.granularity.name})',
      );
    }

    final distractorMatches = list.where(
      (m) => m.matchedDistractor != null,
    );
    debugPrint('  distractorMatch cases (${distractorMatches.length}):');
    for (final m in distractorMatches) {
      debugPrint(
        '    ${m.entry.file}: recognized date '
        '${m.recognizedMatch?.date.toIso8601String().split('T').first} '
        'matches distractor "${m.matchedDistractor}" '
        '(expected ${m.entry.expectedDate.toIso8601String().split('T').first})',
      );
    }

    debugPrint('  raw recognized text per photo:');
    for (final m in list) {
      final oneLine = m.recognizedText.replaceAll('\n', ' \\n ');
      debugPrint('    ${m.entry.file}: "$oneLine"');
    }
    debugPrint('');
  }

  debugPrint('==================== END OF REPORT ====================');
}
