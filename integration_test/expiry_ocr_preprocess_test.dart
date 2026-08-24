// Measurement (T2) of `ExpiryImagePreprocessor`'s variants against the
// real-world corpus in `test/ocr/` (see `test/ocr/manifest.json`), reusing
// the same corpus-loading structure and conventions as the T0 baseline
// (`integration_test/expiry_ocr_corpus_test.dart`) — do not change that
// file or the manifest, they are the instrument the baseline was produced
// with and altering them would invalidate every comparison against it.
//
// For every photo, this generates the four pre-processing variants defined
// by production code (`ExpiryImagePreprocessor` /
// `ExpiryImagePreprocessVariant`, under `lib/data/ocr/`) — not a copy of
// that logic in the test — runs `MlkitTextRecognitionService.recognizeText`
// on each, and classifies the result with `ExpiryDateParser.parse` using the
// same buckets as T0 (`ok`, `wrongDate`, `wrongGranularity`, `noDate`,
// `noText`).
//
// IMPORTANT — THIS IS A MEASUREMENT, NOT A SELECTION MECHANISM.
// This file does not decide which variant "wins" when they disagree on a
// photo. Choosing among several OCR outputs for the same photo is a policy
// over candidate dates, and a wrong choice would write a wrong expiry date
// into a user's inventory — that decision belongs above this layer, once a
// human has looked at the numbers this test prints. Do not add logic here
// (or in `lib/data/ocr/expiry_image_preprocessor.dart`) that picks a
// "winning" variant automatically.
//
// IMPORTANT — THIS TEST IS A MEASUREMENT, NOT A QUALITY GATE, exactly like
// T0: it never fails because a success rate is low. The only failures it
// raises are structural: a missing `--dart-define`, an unreadable manifest,
// a missing photo, or a pre-processing step reporting a `Failure` (which
// would mean `ExpiryImagePreprocessor` itself is broken, not that OCR did
// poorly).
//
// IMPORTANT — `ExpiryDateParser.now`. Pinned to a fixed `2026-08-18` (the
// corpus capture date), exactly like T0, so the plausibility-window
// classification does not silently drift/break as real time passes. See T0
// for the full rationale.
//
// IMPORTANT — cost. Generating all four variants for every corpus photo is
// slow (see `ExpiryImagePreprocessor`'s doc comment: ~78s/photo on desktop,
// dominated by the cubic `copyResize` upscale in V1, not the blur step for
// V2). A 23-photo corpus therefore takes on the order of 30 minutes; a
// larger corpus will take proportionally longer. This is a deliberate
// trade-off for a measurement run, not something this test tries to
// optimize.
//
// HOW TO RUN (mirrors T0, see integration_test/README.md for the baseline
// walkthrough):
//   1. `adb push <corpus-dir> <device-path>` (must include manifest.json and
//      every photo it references). This test works with ANY corpus laid out
//      like `test/ocr/` (manifest.json + referenced photos in the same
//      folder), not just the checked-in one — it is meant to be pointed at
//      cropped/curated corpora too, with no path hardcoded here.
//   2. `flutter test integration_test/expiry_ocr_preprocess_test.dart \
//        --dart-define=OCR_CORPUS_DIR=<device-path>`
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:open_fridge_manager/data/ocr/expiry_date_parser.dart';
import 'package:open_fridge_manager/data/ocr/expiry_image_preprocessor.dart';
import 'package:open_fridge_manager/data/ocr/mlkit_text_recognition_service.dart';
import 'package:path_provider/path_provider.dart';

/// Fixed "now" for deterministic plausibility-window checks (see file
/// header). Matches the corpus's actual capture date, same as T0.
final _fixedNow = DateTime(2026, 8, 18);

/// How a single (photo, variant) measurement compared to the manifest's
/// expectation. Identical buckets to T0, so the two reports read the same
/// way.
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

  /// OCR returned no text at all (or recognition itself failed).
  noText,
}

class _Entry {
  _Entry({
    required this.file,
    required this.expectedDate,
    required this.expectedGranularity,
    required this.printed,
    required this.difficulty,
    required this.tags,
  });

  factory _Entry.fromJson(Map<String, dynamic> json) {
    return _Entry(
      file: json['file'] as String,
      expectedDate: DateTime.parse(json['expectedDate'] as String),
      expectedGranularity:
          (json['expectedGranularity'] as String) == 'month'
          ? ExpiryDateGranularity.month
          : ExpiryDateGranularity.day,
      printed: json['printed'] as String,
      difficulty: json['difficulty'] as String,
      tags: (json['tags'] as List<dynamic>).map((e) => e as String).toList(),
    );
  }

  final String file;
  final DateTime expectedDate;
  final ExpiryDateGranularity expectedGranularity;
  final String printed;
  final String difficulty;
  final List<String> tags;
}

/// One (entry, variant) measurement, kept around for the final report.
class _Measurement {
  _Measurement({
    required this.entry,
    required this.variant,
    required this.outcome,
    required this.recognizedText,
    required this.recognizedMatch,
  });

  final _Entry entry;
  final ExpiryImagePreprocessVariant variant;
  final _Outcome outcome;
  final String recognizedText;
  final ExpiryDateMatch? recognizedMatch;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const corpusDirPath = String.fromEnvironment('OCR_CORPUS_DIR');

  testWidgets('expiry OCR pre-processing variants over the real-world corpus', (
    tester,
  ) async {
    if (corpusDirPath.isEmpty) {
      fail(
        'OCR_CORPUS_DIR is not set. Push the corpus to the device (e.g. '
        '`adb push test/ocr /sdcard/Download/ocr_corpus`) and run this test '
        'with `flutter test integration_test/expiry_ocr_preprocess_test.dart '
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
    const preprocessor = ExpiryImagePreprocessor();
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

        for (final variant in ExpiryImagePreprocessVariant.values) {
          final preprocessResult = await preprocessor.process(
            sourcePath: photoPath,
            variant: variant,
            outputDir: tempDir.path,
          );
          if (preprocessResult.isFailure) {
            // Not an OCR outcome to bucket: the pre-processor itself failing
            // on a real corpus photo is a structural problem worth failing
            // loudly for, same spirit as a missing photo/manifest above.
            fail(
              'Pre-processing failed for ${entry.file} ($variant): '
              '${preprocessResult.failureOrNull}',
            );
          }

          final variantPath = preprocessResult.valueOrNull!;
          try {
            measurements.add(
              await _measure(
                entry: entry,
                variant: variant,
                imagePath: variantPath,
                service: service,
                parser: parser,
              ),
            );
          } finally {
            // Each variant writes its own temp JPEG (see
            // `ExpiryImagePreprocessor`); clean it up immediately rather
            // than letting 23 photos x 4 variants of temp files accumulate
            // for the rest of the run.
            final variantFile = File(variantPath);
            if (variantFile.existsSync()) {
              variantFile.deleteSync();
            }
          }
        }
      }
    } finally {
      await service.close();
    }

    _printReport(measurements);
  });
}

Future<_Measurement> _measure({
  required _Entry entry,
  required ExpiryImagePreprocessVariant variant,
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
      variant: variant,
      outcome: _Outcome.noText,
      recognizedText: '<recognition failed: ${textResult.failureOrNull}>',
      recognizedMatch: null,
    );
  }

  if (text == null || text.trim().isEmpty) {
    return _Measurement(
      entry: entry,
      variant: variant,
      outcome: _Outcome.noText,
      recognizedText: text ?? '',
      recognizedMatch: null,
    );
  }

  final match = parser.parse(text, now: _fixedNow);
  if (match == null) {
    return _Measurement(
      entry: entry,
      variant: variant,
      outcome: _Outcome.noDate,
      recognizedText: text,
      recognizedMatch: null,
    );
  }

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
    variant: variant,
    outcome: outcome,
    recognizedText: text,
    recognizedMatch: match,
  );
}

void _printReport(List<_Measurement> measurements) {
  final byVariant = <ExpiryImagePreprocessVariant, List<_Measurement>>{};
  for (final m in measurements) {
    byVariant.putIfAbsent(m.variant, () => []).add(m);
  }

  final totalPhotos =
      byVariant[ExpiryImagePreprocessVariant.v0Original]?.length ?? 0;

  debugPrint('');
  debugPrint(
    '==================== OCR PRE-PROCESSING REPORT (T2) ====================',
  );
  debugPrint('now (pinned for the parser): $_fixedNow');
  debugPrint('total photos: $totalPhotos');
  debugPrint(
    'blur radius: ${ExpiryImagePreprocessParams.binarizeBlurRadius}, '
    'threshold: ${ExpiryImagePreprocessParams.binarizeThreshold} '
    '(see ExpiryImagePreprocessParams to change)',
  );
  debugPrint('');

  for (final variant in ExpiryImagePreprocessVariant.values) {
    final list = byVariant[variant] ?? const <_Measurement>[];
    if (list.isEmpty) continue;

    final total = list.length;
    final okCount = list.where((m) => m.outcome == _Outcome.ok).length;
    final rate = total == 0 ? 0.0 : okCount / total * 100;

    debugPrint('--- variant: ${variant.name} ---');
    debugPrint('success rate: $okCount/$total (${rate.toStringAsFixed(1)}%)');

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
      debugPrint('    $difficulty: $subsetOk/${subset.length}');
    }

    final wrongDates = list.where((m) => m.outcome == _Outcome.wrongDate);
    debugPrint('  wrongDate cases (${wrongDates.length}):');
    for (final m in wrongDates) {
      debugPrint(
        '    ${m.entry.file}: expected '
        '${m.entry.expectedDate.toIso8601String().split('T').first} '
        '(printed "${m.entry.printed}") -> got '
        '${m.recognizedMatch?.date.toIso8601String().split('T').first} '
        '(${m.recognizedMatch?.granularity.name})',
      );
    }

    // Raw text is only printed for the cases that matter most for this
    // measurement: photos still stuck at `noDate` after pre-processing, to
    // see whether the variant improved the digits OCR read even though it
    // did not (yet) resolve to a parseable date.
    final noDateCases = list.where((m) => m.outcome == _Outcome.noDate);
    debugPrint('  raw recognized text for noDate cases (${noDateCases.length}):');
    for (final m in noDateCases) {
      final oneLine = m.recognizedText.replaceAll('\n', ' \\n ');
      debugPrint('    ${m.entry.file}: "$oneLine"');
    }
    debugPrint('');
  }

  // Cross-variant view: for every photo, which variant(s) reached `ok`. This
  // is the data that answers "does one variant dominate, or are they
  // complementary" — a photo solved by several variants suggests redundancy,
  // one solved by only a single variant suggests that variant is pulling its
  // own weight.
  debugPrint('--- per-photo: which variant(s) resolved it ---');
  final byFile = <String, List<_Measurement>>{};
  for (final m in measurements) {
    byFile.putIfAbsent(m.entry.file, () => []).add(m);
  }
  final sortedFiles = byFile.keys.toList()..sort();
  for (final file in sortedFiles) {
    final list = byFile[file]!;
    final solvedBy = list
        .where((m) => m.outcome == _Outcome.ok)
        .map((m) => m.variant.name)
        .toList();
    debugPrint(
      '  $file: ${solvedBy.isEmpty ? "none" : solvedBy.join(", ")}',
    );
  }

  debugPrint('==================== END OF REPORT ====================');
}
