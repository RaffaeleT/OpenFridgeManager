// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'scan_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The [BarcodeScanner] used by the scan page in production.
///
/// A new instance per provider read, since the scanner owns a real camera
/// controller/session that must be created and disposed alongside the
/// [ScanPage] that reads this provider; kept out of `keepAlive: true` for
/// exactly that reason (see `ScanPage`'s `ref.dispose` hook).

@ProviderFor(barcodeScanner)
final barcodeScannerProvider = BarcodeScannerProvider._();

/// The [BarcodeScanner] used by the scan page in production.
///
/// A new instance per provider read, since the scanner owns a real camera
/// controller/session that must be created and disposed alongside the
/// [ScanPage] that reads this provider; kept out of `keepAlive: true` for
/// exactly that reason (see `ScanPage`'s `ref.dispose` hook).

final class BarcodeScannerProvider
    extends $FunctionalProvider<BarcodeScanner, BarcodeScanner, BarcodeScanner>
    with $Provider<BarcodeScanner> {
  /// The [BarcodeScanner] used by the scan page in production.
  ///
  /// A new instance per provider read, since the scanner owns a real camera
  /// controller/session that must be created and disposed alongside the
  /// [ScanPage] that reads this provider; kept out of `keepAlive: true` for
  /// exactly that reason (see `ScanPage`'s `ref.dispose` hook).
  BarcodeScannerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'barcodeScannerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$barcodeScannerHash();

  @$internal
  @override
  $ProviderElement<BarcodeScanner> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  BarcodeScanner create(Ref ref) {
    return barcodeScanner(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BarcodeScanner value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BarcodeScanner>(value),
    );
  }
}

String _$barcodeScannerHash() => r'eea4447ed5e5c16e2cdc97e28ff52b9f4fc075db';

/// Builds a [ScanAddController] once [OffLookupService] and
/// [InventoryActions] are available, wired with the category mapper used to
/// resolve a scanned product's OFF category tag onto this app's built-in
/// category id.

@ProviderFor(scanAddController)
final scanAddControllerProvider = ScanAddControllerProvider._();

/// Builds a [ScanAddController] once [OffLookupService] and
/// [InventoryActions] are available, wired with the category mapper used to
/// resolve a scanned product's OFF category tag onto this app's built-in
/// category id.

final class ScanAddControllerProvider
    extends
        $FunctionalProvider<
          AsyncValue<ScanAddController>,
          ScanAddController,
          FutureOr<ScanAddController>
        >
    with
        $FutureModifier<ScanAddController>,
        $FutureProvider<ScanAddController> {
  /// Builds a [ScanAddController] once [OffLookupService] and
  /// [InventoryActions] are available, wired with the category mapper used to
  /// resolve a scanned product's OFF category tag onto this app's built-in
  /// category id.
  ScanAddControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'scanAddControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$scanAddControllerHash();

  @$internal
  @override
  $FutureProviderElement<ScanAddController> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ScanAddController> create(Ref ref) {
    return scanAddController(ref);
  }
}

String _$scanAddControllerHash() => r'baadf9a83e889c9146a49c230ba41b0a18157f75';
