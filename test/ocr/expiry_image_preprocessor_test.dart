// Unit tests for `ExpiryImagePreprocessor`, run under `flutter test` (no
// device needed): they generate synthetic images with `package:image`
// instead of depending on the real-world corpus, which only ever runs under
// `integration_test/expiry_ocr_preprocess_test.dart`.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:open_fridge_manager/data/ocr/expiry_image_preprocessor.dart';

void main() {
  const preprocessor = ExpiryImagePreprocessor();

  late Directory tempDir;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('expiry_preprocess_test_');
  });

  tearDown(() {
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  /// Writes a plain synthetic JPEG (no EXIF orientation) and returns its
  /// path.
  String writeSyntheticImage({int width = 40, int height = 30}) {
    final image = img.Image(width: width, height: height);
    img.fill(image, color: img.ColorRgb8(200, 200, 200));
    img.fillRect(
      image,
      x1: 5,
      y1: 5,
      x2: width - 5,
      y2: height - 5,
      color: img.ColorRgb8(10, 10, 10),
    );
    final path = '${tempDir.path}/source.jpg';
    File(path).writeAsBytesSync(img.encodeJpg(image, quality: 100));
    return path;
  }

  /// Writes a synthetic JPEG carrying an EXIF orientation tag (6 = rotated
  /// 90deg), so the pixel grid is "sideways" relative to how the photo
  /// should be viewed. Used to verify `bakeOrientation` is actually applied.
  String writeSyntheticImageWithExifOrientation({
    required int width,
    required int height,
    required int orientationTag,
  }) {
    final image = img.Image(width: width, height: height);
    img.fill(image, color: img.ColorRgb8(200, 200, 200));
    image.exif.imageIfd.orientation = orientationTag;
    final path = '${tempDir.path}/source_exif.jpg';
    File(path).writeAsBytesSync(img.encodeJpg(image, quality: 100));
    return path;
  }

  /// A 10x10 image whose pixel value varies with position (unlike a flat
  /// fill, where every pixel is identical).
  ///
  /// This matters specifically for the mutation-contract tests below: on a
  /// perfectly flat image, [img.normalize]'s contrast stretch has nothing to
  /// stretch (there is only one value to begin with), so running
  /// [ExpiryImagePreprocessor.applyV1] a second time on already-processed
  /// flat pixels happens to produce the exact same result as running it on
  /// the original flat pixels — which would make a test built on a flat
  /// image pass whether or not the mutation bug is present, i.e. exactly
  /// the vacuous-test trap this file is being fixed to avoid. A gradient
  /// has genuine contrast for [img.normalize] to stretch differently
  /// depending on whether it is seeing original or already-processed
  /// pixels, so the two paths are guaranteed to diverge.
  img.Image syntheticGradientImage() {
    final image = img.Image(width: 10, height: 10);
    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        image.setPixelRgb(x, y, (x * 25).clamp(0, 255), (y * 25).clamp(0, 255), 128);
      }
    }
    return image;
  }

  group('every variant produces a decodable file', () {
    for (final variant in ExpiryImagePreprocessVariant.values) {
      test(variant.name, () async {
        final sourcePath = writeSyntheticImage();

        final result = await preprocessor.process(
          sourcePath: sourcePath,
          variant: variant,
          outputDir: tempDir.path,
        );

        expect(result.isSuccess, isTrue);
        final outputPath = result.valueOrNull!;
        expect(File(outputPath).existsSync(), isTrue);

        final decoded = img.decodeImage(File(outputPath).readAsBytesSync());
        expect(decoded, isNotNull);
      });
    }
  });

  test('v0 leaves dimensions unchanged (control condition)', () async {
    final sourcePath = writeSyntheticImage(width: 40, height: 30);

    final result = await preprocessor.process(
      sourcePath: sourcePath,
      variant: ExpiryImagePreprocessVariant.v0Original,
      outputDir: tempDir.path,
    );

    final decoded = img.decodeImage(
      File(result.valueOrNull!).readAsBytesSync(),
    )!;
    expect(decoded.width, 40);
    expect(decoded.height, 30);
  });

  group('variants that upscale (v1/v2/v3) double both dimensions', () {
    for (final variant in [
      ExpiryImagePreprocessVariant.v1GrayscaleUpscaleContrast,
      ExpiryImagePreprocessVariant.v2Binarized,
      ExpiryImagePreprocessVariant.v3Inverted,
    ]) {
      test(variant.name, () async {
        final sourcePath = writeSyntheticImage(width: 40, height: 30);

        final result = await preprocessor.process(
          sourcePath: sourcePath,
          variant: variant,
          outputDir: tempDir.path,
        );

        final decoded = img.decodeImage(
          File(result.valueOrNull!).readAsBytesSync(),
        )!;
        expect(decoded.width, 80);
        expect(decoded.height, 60);
      });
    }
  });

  test('bakeOrientation is applied: an EXIF-rotated source is baked upright '
      'before any geometric transform', () async {
    // Orientation 6 = rotate 90deg CW to display correctly, i.e. the pixel
    // grid is stored on its side: a physically-portrait 30(w) x 40(h) grid
    // represents a photo that should display as 40x30. After baking, v0
    // (no resize) must report the *displayed* 40x30, not the raw 30x40 pixel
    // grid — that is only possible if `bakeOrientation` ran.
    final sourcePath = writeSyntheticImageWithExifOrientation(
      width: 30,
      height: 40,
      orientationTag: 6,
    );

    final result = await preprocessor.process(
      sourcePath: sourcePath,
      variant: ExpiryImagePreprocessVariant.v0Original,
      outputDir: tempDir.path,
    );

    expect(result.isSuccess, isTrue);
    final decoded = img.decodeImage(
      File(result.valueOrNull!).readAsBytesSync(),
    )!;
    expect(decoded.width, 40);
    expect(decoded.height, 30);
  });

  group('applyV1 mutation contract (regression for the in-place trap)', () {
    // These exercise `ExpiryImagePreprocessor.applyV1` directly (exposed
    // `@visibleForTesting`) rather than going through `process()`: the
    // defect this guards against — a second variant silently reusing pixels
    // already altered by a first variant's `applyV1` call — can only be
    // reproduced by calling `applyV1` twice on the *same* `img.Image`
    // instance. `process()` never does that (it always passes a fresh
    // `img.Image.from(oriented)` copy per variant branch), so a test that
    // drives two separate `process()` calls can never observe this failure
    // mode: each call decodes its own independent `oriented` object from
    // disk, so there is nothing to share in the first place. Testing
    // `applyV1` itself is what makes the mutation actually observable, and
    // is also what protects against this trap being reintroduced if
    // `process()` is ever changed to reuse one `oriented` object across
    // multiple variants within a single call (which the class-level
    // "no throwing" contract does not otherwise guard against).
    test(
      'applyV1 mutates its argument pixels in place, not just the object it '
      'returns',
      () {
        // A distinctly non-gray color (r != g != b), so grayscaling is
        // visible on the *input* object itself, not just on the resized
        // output `applyV1` returns.
        final source = img.Image(width: 10, height: 10);
        img.fill(source, color: img.ColorRgb8(200, 50, 10));

        preprocessor.applyV1(source);

        // The bug this guards against: assuming `applyV1` is "pure" because
        // it *returns* a new (resized) object, and therefore safe to call
        // twice on the same base image for two different variants. In
        // reality `img.grayscale` (used internally) mutates its argument's
        // pixels before `img.copyResize` produces the new object `applyV1`
        // returns, so `source` itself ends up grayscaled even though it
        // keeps its original 10x10 size.
        final pixel = source.getPixel(0, 0);
        expect(pixel.r, pixel.g);
        expect(pixel.g, pixel.b);
      },
    );

    test(
      'a second, independent applyV1 call must start from a fresh '
      'img.Image.from copy, not from the base object a first call already '
      'ran on — reusing it silently shifts the result',
      () {
        // Uses a gradient, not a flat fill, and is the reason why: on a
        // flat image every pixel starts equal, so `img.normalize`'s
        // contrast stretch has nothing to stretch either before or after a
        // first `applyV1` pass, and running `applyV1` again on the
        // already-processed flat pixels happens to land on the exact same
        // value as running it on the original ones — which would make this
        // test pass whether or not the mutation bug is present. A gradient
        // has real contrast, so the two paths are guaranteed to diverge:
        // verified directly (both with and without the bug reintroduced)
        // before relying on it here.
        final base = syntheticGradientImage();

        preprocessor.applyV1(base); // first "variant": mutates `base` itself.

        // The bug: passing `base` directly here would hand the second
        // variant pixels already grayscaled/resized/contrast-stretched by
        // the first call, instead of the original gradient.
        final buggySecondVariant = preprocessor.applyV1(base);

        // The fix `process()`'s v2/v3 branches actually apply: give the
        // second variant its own copy of the ORIGINAL, untouched pixels.
        final correctSecondVariant = preprocessor.applyV1(
          img.Image.from(syntheticGradientImage()),
        );

        // A representative interior pixel (not on the border, where cubic
        // upscaling's edge handling could coincidentally agree). The two
        // paths must NOT agree: if they did, `applyV1`'s second call would
        // have been unaffected by whether it started from `base` (already
        // mutated) or from a fresh copy of the original gradient — which is
        // only possible if the "mutates in place" premise this test (and
        // the doc comment on `process()`) relies on were false.
        final buggyPixel = buggySecondVariant.getPixel(6, 6);
        final correctPixel = correctSecondVariant.getPixel(6, 6);
        expect(
          buggyPixel == correctPixel,
          isFalse,
          reason:
              'reusing the already-mutated `base` for a second variant '
              'must NOT produce the same result as giving that variant its '
              'own copy of the original pixels — if it does, this test can '
              'no longer tell the buggy and correct code paths apart',
        );
      },
    );
  });

  group('failure reporting (never throws)', () {
    test('a source path that does not exist is reported as a failure', () async {
      final result = await preprocessor.process(
        sourcePath: '${tempDir.path}/does_not_exist.jpg',
        variant: ExpiryImagePreprocessVariant.v0Original,
        outputDir: tempDir.path,
      );

      expect(result.isFailure, isTrue);
      expect(result.failureOrNull, isNotNull);
    });

    test('a corrupt/non-image file is reported as a failure', () async {
      final path = '${tempDir.path}/not_an_image.jpg';
      File(path).writeAsBytesSync([1, 2, 3, 4, 5]);

      final result = await preprocessor.process(
        sourcePath: path,
        variant: ExpiryImagePreprocessVariant.v1GrayscaleUpscaleContrast,
        outputDir: tempDir.path,
      );

      expect(result.isFailure, isTrue);
      expect(result.failureOrNull, isNotNull);
    });
  });

  test('does not leave the source file behind / only writes its own output', () async {
    final sourcePath = writeSyntheticImage();
    final filesBefore = tempDir.listSync().length;

    final result = await preprocessor.process(
      sourcePath: sourcePath,
      variant: ExpiryImagePreprocessVariant.v1GrayscaleUpscaleContrast,
      outputDir: tempDir.path,
    );

    expect(result.isSuccess, isTrue);
    // Exactly one new file (the variant's output) was added; the source
    // itself is untouched and no stray temp file was left behind.
    expect(tempDir.listSync().length, filesBefore + 1);
  });
}
