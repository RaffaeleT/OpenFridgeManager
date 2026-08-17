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

/// Builds the [ScanSessionController] for the mode-less scan screen (ADR-10),
/// wired to the same barcode scanner the preview renders and to the category
/// mappings the auto-add needs.
///
/// Parameterized by [intent] — the `intent=add|remove` query parameter — which
/// is an **orientation, not a mode**: it only decides which verb the panel
/// leads with. A separate provider instance per intent is therefore harmless
/// and, more importantly, correct: navigating from the `−` FAB while a
/// session opened from the main FAB is still alive must not silently reuse
/// the other one's focus.
///
/// A fresh instance per read (never `keepAlive`), created and disposed with
/// the scan page, exactly like the three controllers it replaces. Disposing
/// it is what cancels its barcode subscription, so the `ref.onDispose` below
/// is load-bearing rather than tidiness.

@ProviderFor(scanSessionController)
final scanSessionControllerProvider = ScanSessionControllerFamily._();

/// Builds the [ScanSessionController] for the mode-less scan screen (ADR-10),
/// wired to the same barcode scanner the preview renders and to the category
/// mappings the auto-add needs.
///
/// Parameterized by [intent] — the `intent=add|remove` query parameter — which
/// is an **orientation, not a mode**: it only decides which verb the panel
/// leads with. A separate provider instance per intent is therefore harmless
/// and, more importantly, correct: navigating from the `−` FAB while a
/// session opened from the main FAB is still alive must not silently reuse
/// the other one's focus.
///
/// A fresh instance per read (never `keepAlive`), created and disposed with
/// the scan page, exactly like the three controllers it replaces. Disposing
/// it is what cancels its barcode subscription, so the `ref.onDispose` below
/// is load-bearing rather than tidiness.

final class ScanSessionControllerProvider
    extends
        $FunctionalProvider<
          AsyncValue<ScanSessionController>,
          ScanSessionController,
          FutureOr<ScanSessionController>
        >
    with
        $FutureModifier<ScanSessionController>,
        $FutureProvider<ScanSessionController> {
  /// Builds the [ScanSessionController] for the mode-less scan screen (ADR-10),
  /// wired to the same barcode scanner the preview renders and to the category
  /// mappings the auto-add needs.
  ///
  /// Parameterized by [intent] — the `intent=add|remove` query parameter — which
  /// is an **orientation, not a mode**: it only decides which verb the panel
  /// leads with. A separate provider instance per intent is therefore harmless
  /// and, more importantly, correct: navigating from the `−` FAB while a
  /// session opened from the main FAB is still alive must not silently reuse
  /// the other one's focus.
  ///
  /// A fresh instance per read (never `keepAlive`), created and disposed with
  /// the scan page, exactly like the three controllers it replaces. Disposing
  /// it is what cancels its barcode subscription, so the `ref.onDispose` below
  /// is load-bearing rather than tidiness.
  ScanSessionControllerProvider._({
    required ScanSessionControllerFamily super.from,
    required ScanIntent super.argument,
  }) : super(
         retry: null,
         name: r'scanSessionControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$scanSessionControllerHash();

  @override
  String toString() {
    return r'scanSessionControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<ScanSessionController> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ScanSessionController> create(Ref ref) {
    final argument = this.argument as ScanIntent;
    return scanSessionController(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ScanSessionControllerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$scanSessionControllerHash() =>
    r'366cd90360f61714387a864261a2b5d1a08fab96';

/// Builds the [ScanSessionController] for the mode-less scan screen (ADR-10),
/// wired to the same barcode scanner the preview renders and to the category
/// mappings the auto-add needs.
///
/// Parameterized by [intent] — the `intent=add|remove` query parameter — which
/// is an **orientation, not a mode**: it only decides which verb the panel
/// leads with. A separate provider instance per intent is therefore harmless
/// and, more importantly, correct: navigating from the `−` FAB while a
/// session opened from the main FAB is still alive must not silently reuse
/// the other one's focus.
///
/// A fresh instance per read (never `keepAlive`), created and disposed with
/// the scan page, exactly like the three controllers it replaces. Disposing
/// it is what cancels its barcode subscription, so the `ref.onDispose` below
/// is load-bearing rather than tidiness.

final class ScanSessionControllerFamily extends $Family
    with
        $FunctionalFamilyOverride<FutureOr<ScanSessionController>, ScanIntent> {
  ScanSessionControllerFamily._()
    : super(
        retry: null,
        name: r'scanSessionControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Builds the [ScanSessionController] for the mode-less scan screen (ADR-10),
  /// wired to the same barcode scanner the preview renders and to the category
  /// mappings the auto-add needs.
  ///
  /// Parameterized by [intent] — the `intent=add|remove` query parameter — which
  /// is an **orientation, not a mode**: it only decides which verb the panel
  /// leads with. A separate provider instance per intent is therefore harmless
  /// and, more importantly, correct: navigating from the `−` FAB while a
  /// session opened from the main FAB is still alive must not silently reuse
  /// the other one's focus.
  ///
  /// A fresh instance per read (never `keepAlive`), created and disposed with
  /// the scan page, exactly like the three controllers it replaces. Disposing
  /// it is what cancels its barcode subscription, so the `ref.onDispose` below
  /// is load-bearing rather than tidiness.

  ScanSessionControllerProvider call(ScanIntent intent) =>
      ScanSessionControllerProvider._(argument: intent, from: this);

  @override
  String toString() => r'scanSessionControllerProvider';
}
