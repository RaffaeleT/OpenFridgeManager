// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'drive_account_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The [DriveAccountController] used by the app.

@ProviderFor(driveAccountController)
final driveAccountControllerProvider = DriveAccountControllerProvider._();

/// The [DriveAccountController] used by the app.

final class DriveAccountControllerProvider
    extends
        $FunctionalProvider<
          DriveAccountController,
          DriveAccountController,
          DriveAccountController
        >
    with $Provider<DriveAccountController> {
  /// The [DriveAccountController] used by the app.
  DriveAccountControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'driveAccountControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$driveAccountControllerHash();

  @$internal
  @override
  $ProviderElement<DriveAccountController> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DriveAccountController create(Ref ref) {
    return driveAccountController(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DriveAccountController value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DriveAccountController>(value),
    );
  }
}

String _$driveAccountControllerHash() =>
    r'da68b05035f35145c10e2799d6f9eea6199cb0ae';
