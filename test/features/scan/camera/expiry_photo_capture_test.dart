import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:open_fridge_manager/features/scan/camera/expiry_photo_capture.dart';
import 'package:open_fridge_manager/features/scan/camera/fake_barcode_scanner.dart';

/// Fake [ImagePickerPlatform] used to control what
/// `ImagePicker.pickImage(source: ImageSource.camera)` returns without a real
/// platform channel — `image_picker`'s `ImagePicker` delegates every call to
/// `ImagePickerPlatform.instance`, so overriding that singleton is the
/// standard seam this package exposes for tests.
class _FakeImagePickerPlatform extends ImagePickerPlatform {
  /// The path returned by the next [getImageFromSource] call, wrapped in an
  /// [XFile]. `null` mirrors a user-cancelled picker.
  String? pathToReturn;

  /// When set, [getImageFromSource] throws this instead of returning
  /// [pathToReturn], simulating a platform exception (permission refusal,
  /// `no_available_camera`, etc).
  Object? exceptionToThrow;

  /// Every [ImageSource] passed to [getImageFromSource], in call order.
  final List<ImageSource> requestedSources = [];

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async {
    requestedSources.add(source);
    final exception = exceptionToThrow;
    if (exception != null) {
      throw exception;
    }
    final path = pathToReturn;
    return path == null ? null : XFile(path);
  }
}

void main() {
  late _FakeImagePickerPlatform fakePlatform;
  late ImagePickerPlatform originalPlatform;

  setUp(() {
    originalPlatform = ImagePickerPlatform.instance;
    fakePlatform = _FakeImagePickerPlatform();
    ImagePickerPlatform.instance = fakePlatform;
  });

  tearDown(() {
    ImagePickerPlatform.instance = originalPlatform;
  });

  test('pauses the scanner before invoking the picker', () async {
    final scanner = FakeBarcodeScanner();
    fakePlatform.pathToReturn = '/tmp/expiry.jpg';
    final capture = createExpiryPhotoCapture(
      scanner: scanner,
      imagePicker: ImagePicker(),
    );

    await capture();

    expect(scanner.pauseCallCount, 1);
    expect(fakePlatform.requestedSources, [ImageSource.camera]);
  });

  test('propagates the path returned by the picker', () async {
    final scanner = FakeBarcodeScanner();
    fakePlatform.pathToReturn = '/tmp/expiry.jpg';
    final capture = createExpiryPhotoCapture(
      scanner: scanner,
      imagePicker: ImagePicker(),
    );

    final path = await capture();

    expect(path, '/tmp/expiry.jpg');
  });

  test('a cancelled picker (null) returns null without throwing', () async {
    final scanner = FakeBarcodeScanner();
    fakePlatform.pathToReturn = null;
    final capture = createExpiryPhotoCapture(
      scanner: scanner,
      imagePicker: ImagePicker(),
    );

    final path = await capture();

    expect(path, isNull);
  });

  test('a platform exception returns null without throwing', () async {
    final scanner = FakeBarcodeScanner();
    fakePlatform.exceptionToThrow = PlatformException(
      code: 'no_available_camera',
    );
    final capture = createExpiryPhotoCapture(
      scanner: scanner,
      imagePicker: ImagePicker(),
    );

    await expectLater(capture(), completion(isNull));
  });

  test(
    'never calls resume — that stays the lifecycle observer\'s job',
    () async {
      final scanner = FakeBarcodeScanner();
      fakePlatform.pathToReturn = '/tmp/expiry.jpg';
      final capture = createExpiryPhotoCapture(
        scanner: scanner,
        imagePicker: ImagePicker(),
      );

      await capture();

      expect(scanner.resumeCallCount, 0);
    },
  );
}
