// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'backup_destination_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The [BackupDestinationController] used by the app.

@ProviderFor(backupDestinationController)
final backupDestinationControllerProvider =
    BackupDestinationControllerProvider._();

/// The [BackupDestinationController] used by the app.

final class BackupDestinationControllerProvider
    extends
        $FunctionalProvider<
          BackupDestinationController,
          BackupDestinationController,
          BackupDestinationController
        >
    with $Provider<BackupDestinationController> {
  /// The [BackupDestinationController] used by the app.
  BackupDestinationControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backupDestinationControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backupDestinationControllerHash();

  @$internal
  @override
  $ProviderElement<BackupDestinationController> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BackupDestinationController create(Ref ref) {
    return backupDestinationController(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BackupDestinationController value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BackupDestinationController>(value),
    );
  }
}

String _$backupDestinationControllerHash() =>
    r'389d4571eff057a9706a799db35c5dad54dcaa18';
