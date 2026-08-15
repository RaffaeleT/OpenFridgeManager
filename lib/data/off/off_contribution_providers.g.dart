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

/// The credentials used to *send* contributions: the user's own Open Food
/// Facts account when configured, otherwise the developer fallback account
/// compiled into this build (see [OffCredentialsResolver]).
///
/// # Why this is not the store the Settings UI uses
///
/// This provider must stay strictly separate from [offCredentialsStoreProvider]
/// and must never replace it in the Settings section. The settings form
/// pre-fills its fields from `store.read()` and writes them back verbatim on
/// "Save": handed the resolver, it would pre-fill the *fallback* password into
/// the password field and the next save would copy it into the user's
/// keystore, silently turning the shared developer account into the user's
/// "own" permanent credentials — which would then survive a build without the
/// fallback and keep being sent under the user's name. Settings therefore
/// reads and writes the raw user store; only the send path resolves a
/// fallback.
///
/// `keepAlive: true` to match the lifetime of the queue that depends on it,
/// so reading credentials never rebuilds the queue.

@ProviderFor(offCredentialsResolver)
final offCredentialsResolverProvider = OffCredentialsResolverProvider._();

/// The credentials used to *send* contributions: the user's own Open Food
/// Facts account when configured, otherwise the developer fallback account
/// compiled into this build (see [OffCredentialsResolver]).
///
/// # Why this is not the store the Settings UI uses
///
/// This provider must stay strictly separate from [offCredentialsStoreProvider]
/// and must never replace it in the Settings section. The settings form
/// pre-fills its fields from `store.read()` and writes them back verbatim on
/// "Save": handed the resolver, it would pre-fill the *fallback* password into
/// the password field and the next save would copy it into the user's
/// keystore, silently turning the shared developer account into the user's
/// "own" permanent credentials — which would then survive a build without the
/// fallback and keep being sent under the user's name. Settings therefore
/// reads and writes the raw user store; only the send path resolves a
/// fallback.
///
/// `keepAlive: true` to match the lifetime of the queue that depends on it,
/// so reading credentials never rebuilds the queue.

final class OffCredentialsResolverProvider
    extends
        $FunctionalProvider<
          OffCredentialsResolver,
          OffCredentialsResolver,
          OffCredentialsResolver
        >
    with $Provider<OffCredentialsResolver> {
  /// The credentials used to *send* contributions: the user's own Open Food
  /// Facts account when configured, otherwise the developer fallback account
  /// compiled into this build (see [OffCredentialsResolver]).
  ///
  /// # Why this is not the store the Settings UI uses
  ///
  /// This provider must stay strictly separate from [offCredentialsStoreProvider]
  /// and must never replace it in the Settings section. The settings form
  /// pre-fills its fields from `store.read()` and writes them back verbatim on
  /// "Save": handed the resolver, it would pre-fill the *fallback* password into
  /// the password field and the next save would copy it into the user's
  /// keystore, silently turning the shared developer account into the user's
  /// "own" permanent credentials — which would then survive a build without the
  /// fallback and keep being sent under the user's name. Settings therefore
  /// reads and writes the raw user store; only the send path resolves a
  /// fallback.
  ///
  /// `keepAlive: true` to match the lifetime of the queue that depends on it,
  /// so reading credentials never rebuilds the queue.
  OffCredentialsResolverProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'offCredentialsResolverProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$offCredentialsResolverHash();

  @$internal
  @override
  $ProviderElement<OffCredentialsResolver> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  OffCredentialsResolver create(Ref ref) {
    return offCredentialsResolver(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OffCredentialsResolver value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OffCredentialsResolver>(value),
    );
  }
}

String _$offCredentialsResolverHash() =>
    r'b74cc38d90d102b598835de336270217d87c96f3';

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
    r'c05cd964fd4e1aa5920aab3096600c7c0891afdf';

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
