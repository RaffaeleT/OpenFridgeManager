// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'off_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The client used to query Open Food Facts.
///
/// Not overridden in production; tests exercising [OffLookupService] inject a
/// fake [OffClient] directly into the service instead of going through this
/// provider, so no test ever performs a real network call.

@ProviderFor(offClient)
final offClientProvider = OffClientProvider._();

/// The client used to query Open Food Facts.
///
/// Not overridden in production; tests exercising [OffLookupService] inject a
/// fake [OffClient] directly into the service instead of going through this
/// provider, so no test ever performs a real network call.

final class OffClientProvider
    extends $FunctionalProvider<OffClient, OffClient, OffClient>
    with $Provider<OffClient> {
  /// The client used to query Open Food Facts.
  ///
  /// Not overridden in production; tests exercising [OffLookupService] inject a
  /// fake [OffClient] directly into the service instead of going through this
  /// provider, so no test ever performs a real network call.
  OffClientProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'offClientProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$offClientHash();

  @$internal
  @override
  $ProviderElement<OffClient> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  OffClient create(Ref ref) {
    return offClient(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OffClient value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OffClient>(value),
    );
  }
}

String _$offClientHash() => r'3961a46231ef0229c493cde12186d090cfd1d632';

/// Resolves a barcode to a product, combining the local cache with Open Food
/// Facts (see [OffLookupService] for the cache/TTL/offline strategy).

@ProviderFor(offLookupService)
final offLookupServiceProvider = OffLookupServiceProvider._();

/// Resolves a barcode to a product, combining the local cache with Open Food
/// Facts (see [OffLookupService] for the cache/TTL/offline strategy).

final class OffLookupServiceProvider
    extends
        $FunctionalProvider<
          OffLookupService,
          OffLookupService,
          OffLookupService
        >
    with $Provider<OffLookupService> {
  /// Resolves a barcode to a product, combining the local cache with Open Food
  /// Facts (see [OffLookupService] for the cache/TTL/offline strategy).
  OffLookupServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'offLookupServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$offLookupServiceHash();

  @$internal
  @override
  $ProviderElement<OffLookupService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  OffLookupService create(Ref ref) {
    return offLookupService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OffLookupService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OffLookupService>(value),
    );
  }
}

String _$offLookupServiceHash() => r'8bfcdaf3eb42261274b2f5acfc1103035da2d5e0';
