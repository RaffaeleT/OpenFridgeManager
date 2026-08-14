// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'scan_expiry_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The [TextRecognitionService] used by the scan page in production.
///
/// A new instance per provider read (not `keepAlive`), since
/// [MlkitTextRecognitionService] owns a native ML Kit [TextRecognizer] that
/// must be released with `close()` once the scan page using it is disposed,
/// mirroring `barcodeScannerProvider`'s lifecycle.

@ProviderFor(textRecognitionService)
final textRecognitionServiceProvider = TextRecognitionServiceProvider._();

/// The [TextRecognitionService] used by the scan page in production.
///
/// A new instance per provider read (not `keepAlive`), since
/// [MlkitTextRecognitionService] owns a native ML Kit [TextRecognizer] that
/// must be released with `close()` once the scan page using it is disposed,
/// mirroring `barcodeScannerProvider`'s lifecycle.

final class TextRecognitionServiceProvider
    extends
        $FunctionalProvider<
          TextRecognitionService,
          TextRecognitionService,
          TextRecognitionService
        >
    with $Provider<TextRecognitionService> {
  /// The [TextRecognitionService] used by the scan page in production.
  ///
  /// A new instance per provider read (not `keepAlive`), since
  /// [MlkitTextRecognitionService] owns a native ML Kit [TextRecognizer] that
  /// must be released with `close()` once the scan page using it is disposed,
  /// mirroring `barcodeScannerProvider`'s lifecycle.
  TextRecognitionServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'textRecognitionServiceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$textRecognitionServiceHash();

  @$internal
  @override
  $ProviderElement<TextRecognitionService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  TextRecognitionService create(Ref ref) {
    return textRecognitionService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TextRecognitionService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TextRecognitionService>(value),
    );
  }
}

String _$textRecognitionServiceHash() =>
    r'bc01f92c702028fbf7be253772ec9e25780b7d39';

/// Builds a [ScanExpiryController] once its repository/service dependencies
/// are available.
///
/// Mirrors `scan_remove_providers.dart`'s `scanRemoveControllerProvider`: a
/// fresh instance per provider read (never `keepAlive`), created/disposed
/// alongside the [ScanPage] in expiry mode.

@ProviderFor(scanExpiryController)
final scanExpiryControllerProvider = ScanExpiryControllerProvider._();

/// Builds a [ScanExpiryController] once its repository/service dependencies
/// are available.
///
/// Mirrors `scan_remove_providers.dart`'s `scanRemoveControllerProvider`: a
/// fresh instance per provider read (never `keepAlive`), created/disposed
/// alongside the [ScanPage] in expiry mode.

final class ScanExpiryControllerProvider
    extends
        $FunctionalProvider<
          AsyncValue<ScanExpiryController>,
          ScanExpiryController,
          FutureOr<ScanExpiryController>
        >
    with
        $FutureModifier<ScanExpiryController>,
        $FutureProvider<ScanExpiryController> {
  /// Builds a [ScanExpiryController] once its repository/service dependencies
  /// are available.
  ///
  /// Mirrors `scan_remove_providers.dart`'s `scanRemoveControllerProvider`: a
  /// fresh instance per provider read (never `keepAlive`), created/disposed
  /// alongside the [ScanPage] in expiry mode.
  ScanExpiryControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'scanExpiryControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$scanExpiryControllerHash();

  @$internal
  @override
  $FutureProviderElement<ScanExpiryController> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ScanExpiryController> create(Ref ref) {
    return scanExpiryController(ref);
  }
}

String _$scanExpiryControllerHash() =>
    r'03cecef780bbfcf14faeaac77641bc491bbf00de';
