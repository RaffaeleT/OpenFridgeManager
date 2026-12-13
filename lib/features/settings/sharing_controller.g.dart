// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sharing_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The [SharingController] of the app.

@ProviderFor(sharingController)
final sharingControllerProvider = SharingControllerProvider._();

/// The [SharingController] of the app.

final class SharingControllerProvider
    extends
        $FunctionalProvider<
          SharingController,
          SharingController,
          SharingController
        >
    with $Provider<SharingController> {
  /// The [SharingController] of the app.
  SharingControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sharingControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sharingControllerHash();

  @$internal
  @override
  $ProviderElement<SharingController> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SharingController create(Ref ref) {
    return sharingController(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SharingController value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SharingController>(value),
    );
  }
}

String _$sharingControllerHash() => r'5247e47dbc0bc8865ca02080c5f37305afddc47f';
