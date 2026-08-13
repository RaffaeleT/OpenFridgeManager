// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'drive_account_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The [DriveAccountController] used by the app.
///
/// This T10 placeholder only requires an active Google Drive account to
/// already be reflected in `app_settings`; [connect] therefore does nothing
/// beyond reporting failure, since no sign-in flow exists yet. T11 overrides
/// this provider with an implementation backed by `google_sign_in` and
/// `googleapis`.

@ProviderFor(driveAccountController)
final driveAccountControllerProvider = DriveAccountControllerProvider._();

/// The [DriveAccountController] used by the app.
///
/// This T10 placeholder only requires an active Google Drive account to
/// already be reflected in `app_settings`; [connect] therefore does nothing
/// beyond reporting failure, since no sign-in flow exists yet. T11 overrides
/// this provider with an implementation backed by `google_sign_in` and
/// `googleapis`.

final class DriveAccountControllerProvider
    extends
        $FunctionalProvider<
          DriveAccountController,
          DriveAccountController,
          DriveAccountController
        >
    with $Provider<DriveAccountController> {
  /// The [DriveAccountController] used by the app.
  ///
  /// This T10 placeholder only requires an active Google Drive account to
  /// already be reflected in `app_settings`; [connect] therefore does nothing
  /// beyond reporting failure, since no sign-in flow exists yet. T11 overrides
  /// this provider with an implementation backed by `google_sign_in` and
  /// `googleapis`.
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
    r'ad43c78de19c6415c11ff4229e203b4e638bfb8f';
