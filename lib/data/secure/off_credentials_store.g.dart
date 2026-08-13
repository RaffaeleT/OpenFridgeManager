// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'off_credentials_store.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The [OffCredentialsStore] used by the app.
///
/// Overridden in widget/unit tests with a fake so that no test touches the
/// real keystore.

@ProviderFor(offCredentialsStore)
final offCredentialsStoreProvider = OffCredentialsStoreProvider._();

/// The [OffCredentialsStore] used by the app.
///
/// Overridden in widget/unit tests with a fake so that no test touches the
/// real keystore.

final class OffCredentialsStoreProvider
    extends
        $FunctionalProvider<
          OffCredentialsStore,
          OffCredentialsStore,
          OffCredentialsStore
        >
    with $Provider<OffCredentialsStore> {
  /// The [OffCredentialsStore] used by the app.
  ///
  /// Overridden in widget/unit tests with a fake so that no test touches the
  /// real keystore.
  OffCredentialsStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'offCredentialsStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$offCredentialsStoreHash();

  @$internal
  @override
  $ProviderElement<OffCredentialsStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  OffCredentialsStore create(Ref ref) {
    return offCredentialsStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OffCredentialsStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OffCredentialsStore>(value),
    );
  }
}

String _$offCredentialsStoreHash() =>
    r'7c91f3b816e1febe615b79040cf74fe64d19cb66';
