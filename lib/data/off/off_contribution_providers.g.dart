// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'off_contribution_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The client used to publish contributions to Open Food Facts.
///
/// Not overridden in production; tests exercising [OffContributionQueue]
/// inject a fake [OffWriteClient] directly instead of going through this
/// provider, so no test ever performs a real write against OFF.

@ProviderFor(offWriteClient)
final offWriteClientProvider = OffWriteClientProvider._();

/// The client used to publish contributions to Open Food Facts.
///
/// Not overridden in production; tests exercising [OffContributionQueue]
/// inject a fake [OffWriteClient] directly instead of going through this
/// provider, so no test ever performs a real write against OFF.

final class OffWriteClientProvider
    extends $FunctionalProvider<OffWriteClient, OffWriteClient, OffWriteClient>
    with $Provider<OffWriteClient> {
  /// The client used to publish contributions to Open Food Facts.
  ///
  /// Not overridden in production; tests exercising [OffContributionQueue]
  /// inject a fake [OffWriteClient] directly instead of going through this
  /// provider, so no test ever performs a real write against OFF.
  OffWriteClientProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'offWriteClientProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$offWriteClientHash();

  @$internal
  @override
  $ProviderElement<OffWriteClient> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  OffWriteClient create(Ref ref) {
    return offWriteClient(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OffWriteClient value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OffWriteClient>(value),
    );
  }
}

String _$offWriteClientHash() => r'e6d6136fedea16fd9980f435bef925f5098b06f4';

/// The single, app-wide contribution queue.
///
/// `keepAlive: true` because the queue holds in-memory state (pending
/// contributions, retry counters — see [OffContributionQueue] for why this
/// queue is not persisted) that must survive across widget rebuilds and
/// navigation for as long as the app process is alive.

@ProviderFor(offContributionQueue)
final offContributionQueueProvider = OffContributionQueueProvider._();

/// The single, app-wide contribution queue.
///
/// `keepAlive: true` because the queue holds in-memory state (pending
/// contributions, retry counters — see [OffContributionQueue] for why this
/// queue is not persisted) that must survive across widget rebuilds and
/// navigation for as long as the app process is alive.

final class OffContributionQueueProvider
    extends
        $FunctionalProvider<
          OffContributionQueue,
          OffContributionQueue,
          OffContributionQueue
        >
    with $Provider<OffContributionQueue> {
  /// The single, app-wide contribution queue.
  ///
  /// `keepAlive: true` because the queue holds in-memory state (pending
  /// contributions, retry counters — see [OffContributionQueue] for why this
  /// queue is not persisted) that must survive across widget rebuilds and
  /// navigation for as long as the app process is alive.
  OffContributionQueueProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'offContributionQueueProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$offContributionQueueHash();

  @$internal
  @override
  $ProviderElement<OffContributionQueue> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  OffContributionQueue create(Ref ref) {
    return offContributionQueue(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OffContributionQueue value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OffContributionQueue>(value),
    );
  }
}

String _$offContributionQueueHash() =>
    r'33fe8c05634f45786b20a637163d12646cc20ddb';

/// Resolves [ProductItem]s to Open Food Facts contributions and enqueues
/// them (see [OffContributionService] for the opt-in contract and exactly
/// which fields are sent).

@ProviderFor(offContributionService)
final offContributionServiceProvider = OffContributionServiceProvider._();

/// Resolves [ProductItem]s to Open Food Facts contributions and enqueues
/// them (see [OffContributionService] for the opt-in contract and exactly
/// which fields are sent).

final class OffContributionServiceProvider
    extends
        $FunctionalProvider<
          OffContributionService,
          OffContributionService,
          OffContributionService
        >
    with $Provider<OffContributionService> {
  /// Resolves [ProductItem]s to Open Food Facts contributions and enqueues
  /// them (see [OffContributionService] for the opt-in contract and exactly
  /// which fields are sent).
  OffContributionServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'offContributionServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$offContributionServiceHash();

  @$internal
  @override
  $ProviderElement<OffContributionService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  OffContributionService create(Ref ref) {
    return offContributionService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OffContributionService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OffContributionService>(value),
    );
  }
}

String _$offContributionServiceHash() =>
    r'b0a5258ca8280c481115fd8bb3c9b8293f0ba4d1';
