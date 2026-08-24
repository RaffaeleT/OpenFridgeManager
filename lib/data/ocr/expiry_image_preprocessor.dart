import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

import '../../core/result.dart';

/// A pre-processing variant applied to a photo before handing it to
/// [TextRecognitionService], each a candidate for improving OCR accuracy on
/// the dot-matrix/inkjet expiry-date printing this app targets.
///
/// This is deliberately an enum of *fixed* recipes, not a set of composable
/// steps: [ExpiryImagePreprocessor] is a measurement tool (see its doc
/// comment) and the four recipes below are exactly what is being measured
/// against the real-world corpus. Adding a new recipe means adding a new
/// case here plus a branch in [ExpiryImagePreprocessor.process], not
/// composing existing ones at the call site.
enum ExpiryImagePreprocessVariant {
  /// The photo, decoded and re-encoded unchanged (beyond [img.bakeOrientation]
  /// normalization, applied to every variant — see [ExpiryImagePreprocessor]).
  /// The control condition, to quantify what the other variants add over
  /// doing nothing.
  v0Original,

  /// Grayscale, then 2x cubic upscale, then contrast-stretched with
  /// [img.normalize]. The base every other non-control variant builds on.
  v1GrayscaleUpscaleContrast,

  /// [v1GrayscaleUpscaleContrast], then a small Gaussian blur to rejoin the
  /// dots of dot-matrix printing into continuous strokes, then thresholded to
  /// pure black/white.
  v2Binarized,

  /// [v1GrayscaleUpscaleContrast], then inverted (light print on a dark
  /// background instead of dark print on light).
  v3Inverted,
}

/// Tunable parameters for [ExpiryImagePreprocessVariant.v2Binarized].
///
/// Kept as named constants in this one place, rather than scattered through
/// [ExpiryImagePreprocessor], because they are actively being tuned against
/// the real-world corpus (see `integration_test/expiry_ocr_preprocess_test.dart`)
/// and are expected to change before this pre-processing is wired into
/// production. When the winning values are known, update these two constants
/// only.
class ExpiryImagePreprocessParams {
  const ExpiryImagePreprocessParams._();

  /// Radius (in pixels) of the [img.gaussianBlur] applied before
  /// binarization. Candidates under measurement: 1, 2.
  static const int binarizeBlurRadius = 1;

  /// Threshold (0..1 luminance) passed to [img.luminanceThreshold]. Candidates
  /// under measurement: 0.35, 0.50, 0.65.
  static const double binarizeThreshold = 0.5;
}

/// The uniform scale factor applied by
/// [ExpiryImagePreprocessVariant.v1GrayscaleUpscaleContrast] and everything
/// built on top of it.
const int _upscaleFactor = 2;

/// JPEG quality used to re-encode every variant.
///
/// Verified (see T2 measurement notes) that encoding an already-binarized
/// image at quality 100 introduces no visible artifacts — 0% of pixels land
/// on an intermediate level, only the 4 distinct levels binarization itself
/// produces — so there is no need for a lossless format (PNG) here.
const int _jpegQuality = 100;

/// Produces alternative renderings of an expiry-label photo intended to help
/// OCR read dot-matrix/inkjet printed dates, for **measurement only**.
///
/// # This is not wired into the production scan flow
///
/// [TextRecognitionService.recognizeText] is unchanged and this class does
/// not call it. [process] takes an image path and returns a new image path;
/// nothing here decides which variant's OCR result "wins" when they
/// disagree — that is a policy over candidate dates that belongs above this
/// layer (see `integration_test/expiry_ocr_preprocess_test.dart`, itself only
/// a measurement harness, never a selector). Whether/how to integrate any of
/// these variants into the add/calendar scan flow is a decision for later,
/// once real corpus numbers are in.
///
/// # No date logic
///
/// This class only manipulates pixels. It has no notion of what a date looks
/// like, no dependency on [ExpiryDateParser], and must stay that way: date
/// logic belongs solely to `ExpiryDateParser`.
///
/// # Cost
///
/// Generating all four variants for a single ~1200x1600 photo takes roughly
/// 78 seconds on a mid-range desktop (a single variant is roughly 25
/// seconds). The dominant cost (~97% of it) is [img.copyResize] with
/// [img.Interpolation.cubic] inside `applyV1` — the 2x upscale that every
/// variant is built on — not [img.gaussianBlur], which is only around 1
/// second and is not the bottleneck. This is expected to be of the same
/// order on a phone. Any future integration into the live scan flow (where
/// this cost lands on the user immediately after taking the photo) must
/// budget for it explicitly — e.g. by only computing the variant(s) actually
/// decided on, not all four; by processing a cropped region instead of the
/// whole photo (measured ~100x cheaper on a small ROI crop); and/or by using
/// a cheaper interpolation or a smaller upscale factor. No attempt is made
/// to optimize this here; it is out of scope for the measurement task this
/// class was written for.
class ExpiryImagePreprocessor {
  const ExpiryImagePreprocessor();

  /// Produces the rendering of the photo at [sourcePath] described by
  /// [variant], writing it as a JPEG under [outputDir] (defaults to
  /// [getTemporaryDirectory] when omitted) and returning its path.
  ///
  /// [outputDir] is exposed mainly for tests; production/measurement callers
  /// can rely on the default.
  ///
  /// Every step starts from [img.bakeOrientation], which bakes any EXIF
  /// orientation tag into the pixels *before* any geometric transform runs
  /// (resize, blur, threshold): photos from `image_picker` can carry their
  /// rotation in EXIF rather than in the pixel grid depending on the device,
  /// and every later step here assumes "up" in the pixel grid is really up.
  ///
  /// Never throws. A source file that does not exist, cannot be read, or
  /// cannot be decoded as an image is reported as a [Failure], matching the
  /// contract [TextRecognitionService] follows for the same failure modes.
  Future<Result<String>> process({
    required String sourcePath,
    required ExpiryImagePreprocessVariant variant,
    String? outputDir,
  }) async {
    final sourceFile = File(sourcePath);
    if (!sourceFile.existsSync()) {
      return Result.failure(Failure('Image file not found: $sourcePath'));
    }

    final img.Image decoded;
    try {
      final bytes = await sourceFile.readAsBytes();
      final image = img.decodeImage(bytes);
      if (image == null) {
        return Result.failure(
          Failure('Could not decode image as a supported format: $sourcePath'),
        );
      }
      decoded = image;
    } catch (error) {
      return Result.failure(
        Failure('Failed to read/decode image: $sourcePath', cause: error),
      );
    }

    try {
      // Applied first, to every variant (including the v0 control), so
      // downstream operations always work on an already-upright image. See
      // the doc comment above for why this must run before any geometric
      // transform.
      final oriented = img.bakeOrientation(decoded);

      final img.Image processed;
      switch (variant) {
        case ExpiryImagePreprocessVariant.v0Original:
          processed = oriented;
        case ExpiryImagePreprocessVariant.v1GrayscaleUpscaleContrast:
          processed = applyV1(oriented);
        case ExpiryImagePreprocessVariant.v2Binarized:
          // Starts from a *copy* of the oriented image: v1's own
          // transformations mutate their argument's pixels in place (see
          // [applyV1]'s doc comment), and v3 below needs an unmutated
          // `oriented` too. Without `img.Image.from` here, running v2 then
          // v3 (or vice versa) on the same `oriented` instance in a single
          // `process` call would have the second variant silently start
          // from pixels already grayscaled/altered by the first variant's
          // [applyV1] call, instead of from the original photo. Covered by
          // `test/ocr/expiry_image_preprocessor_test.dart`, which exercises
          // [applyV1]'s mutation contract directly.
          processed = applyV2(applyV1(img.Image.from(oriented)));
        case ExpiryImagePreprocessVariant.v3Inverted:
          processed = applyV3(applyV1(img.Image.from(oriented)));
      }

      final resolvedOutputDir = outputDir ?? (await getTemporaryDirectory()).path;
      final outputPath = _outputPath(
        outputDir: resolvedOutputDir,
        sourcePath: sourcePath,
        variant: variant,
      );
      await File(outputPath).writeAsBytes(
        img.encodeJpg(processed, quality: _jpegQuality),
      );
      return Result.success(outputPath);
    } catch (error) {
      return Result.failure(
        Failure('Pre-processing failed for $sourcePath ($variant): $error', cause: error),
      );
    }
  }

  /// Grayscale, 2x cubic upscale, contrast stretch.
  ///
  /// **Mutates [image]'s pixels in place** via [img.grayscale] — this
  /// matters even though the *returned* object ends up a different,
  /// upscaled instance (from [img.copyResize]): [image] itself is left
  /// grayscaled, at its original size, no longer holding the untouched
  /// pixels it started with. A caller that needs those original pixels for
  /// a second, independent variant must pass in a copy (`img.Image.from`),
  /// not the same [image] instance a second time — see [process]'s v2/v3
  /// branches, and the mutation-contract test in
  /// `test/ocr/expiry_image_preprocessor_test.dart`.
  ///
  /// `@visibleForTesting`: exposed so that test can exercise this contract
  /// directly, without it this is otherwise an implementation detail of
  /// [process].
  @visibleForTesting
  img.Image applyV1(img.Image image) {
    final gray = img.grayscale(image);
    final resized = img.copyResize(
      gray,
      width: gray.width * _upscaleFactor,
      height: gray.height * _upscaleFactor,
      interpolation: img.Interpolation.cubic,
    );
    return img.normalize(resized, min: 0, max: 255);
  }

  /// Blur then threshold on top of an already-[applyV1]'d [image]. Mutates
  /// and returns [image] (see [applyV1]'s doc comment for why that matters).
  ///
  /// `@visibleForTesting`: see [applyV1].
  @visibleForTesting
  img.Image applyV2(img.Image image) {
    final blurred = img.gaussianBlur(
      image,
      radius: ExpiryImagePreprocessParams.binarizeBlurRadius,
    );
    return img.luminanceThreshold(
      blurred,
      threshold: ExpiryImagePreprocessParams.binarizeThreshold,
    );
  }

  /// Inverts an already-[applyV1]'d [image]. Mutates and returns [image]
  /// (see [applyV1]'s doc comment for why that matters).
  ///
  /// `@visibleForTesting`: see [applyV1].
  @visibleForTesting
  img.Image applyV3(img.Image image) => img.invert(image);

  /// Builds a deterministic, collision-resistant output path for a given
  /// (source, variant) pair: same source photo run through two different
  /// variants must not overwrite the same temp file.
  String _outputPath({
    required String outputDir,
    required String sourcePath,
    required ExpiryImagePreprocessVariant variant,
  }) {
    final baseName = sourcePath.split(RegExp(r'[\\/]')).last;
    return '$outputDir/${variant.name}_$baseName';
  }
}
