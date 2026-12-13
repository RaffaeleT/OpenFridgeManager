// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'google_auth_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The app's [GoogleAuthService].
///
/// Kept alive: the plugin is initialized once per process. Tests override it
/// with `FakeGoogleAuthService`. Consumers must check
/// [GoogleAuthService.isAvailable] before offering any Drive option.

@ProviderFor(googleAuthService)
final googleAuthServiceProvider = GoogleAuthServiceProvider._();

/// The app's [GoogleAuthService].
///
/// Kept alive: the plugin is initialized once per process. Tests override it
/// with `FakeGoogleAuthService`. Consumers must check
/// [GoogleAuthService.isAvailable] before offering any Drive option.

final class GoogleAuthServiceProvider
    extends
        $FunctionalProvider<
          GoogleAuthService,
          GoogleAuthService,
          GoogleAuthService
        >
    with $Provider<GoogleAuthService> {
  /// The app's [GoogleAuthService].
  ///
  /// Kept alive: the plugin is initialized once per process. Tests override it
  /// with `FakeGoogleAuthService`. Consumers must check
  /// [GoogleAuthService.isAvailable] before offering any Drive option.
  GoogleAuthServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'googleAuthServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$googleAuthServiceHash();

  @$internal
  @override
  $ProviderElement<GoogleAuthService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  GoogleAuthService create(Ref ref) {
    return googleAuthService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GoogleAuthService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GoogleAuthService>(value),
    );
  }
}

String _$googleAuthServiceHash() => r'23d285917b3953339607d4601051af59a83ab8c9';
