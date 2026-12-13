// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sync_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The process-wide [SyncGate] (ADR-11, D7.1).
///
/// Deliberately **not** dependent on `databaseProvider`: the gate must
/// outlive the database instance a restore closes and reopens, so that no
/// sync operation runs on either side of the swap. The restore controller
/// suspends it before reading this device's state and resumes it after the
/// state has been written back on the restored database.

@ProviderFor(syncGate)
final syncGateProvider = SyncGateProvider._();

/// The process-wide [SyncGate] (ADR-11, D7.1).
///
/// Deliberately **not** dependent on `databaseProvider`: the gate must
/// outlive the database instance a restore closes and reopens, so that no
/// sync operation runs on either side of the swap. The restore controller
/// suspends it before reading this device's state and resumes it after the
/// state has been written back on the restored database.

final class SyncGateProvider
    extends $FunctionalProvider<SyncGate, SyncGate, SyncGate>
    with $Provider<SyncGate> {
  /// The process-wide [SyncGate] (ADR-11, D7.1).
  ///
  /// Deliberately **not** dependent on `databaseProvider`: the gate must
  /// outlive the database instance a restore closes and reopens, so that no
  /// sync operation runs on either side of the swap. The restore controller
  /// suspends it before reading this device's state and resumes it after the
  /// state has been written back on the restored database.
  SyncGateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncGateProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncGateHash();

  @$internal
  @override
  $ProviderElement<SyncGate> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SyncGate create(Ref ref) {
    return syncGate(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SyncGate value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SyncGate>(value),
    );
  }
}

String _$syncGateHash() => r'768d1fd0cf0d264cb227bca2fcc79c5a331be5b2';

/// The OAuth scopes of the shared pantry: `drive`, or `drive.file` in builds
/// made with `--dart-define=SYNC_DRIVE_SCOPE=file` (see [pantryScopesFor]).
/// A provider so that tests can exercise both.

@ProviderFor(pantryScopes)
final pantryScopesProvider = PantryScopesProvider._();

/// The OAuth scopes of the shared pantry: `drive`, or `drive.file` in builds
/// made with `--dart-define=SYNC_DRIVE_SCOPE=file` (see [pantryScopesFor]).
/// A provider so that tests can exercise both.

final class PantryScopesProvider
    extends $FunctionalProvider<List<String>, List<String>, List<String>>
    with $Provider<List<String>> {
  /// The OAuth scopes of the shared pantry: `drive`, or `drive.file` in builds
  /// made with `--dart-define=SYNC_DRIVE_SCOPE=file` (see [pantryScopesFor]).
  /// A provider so that tests can exercise both.
  PantryScopesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pantryScopesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pantryScopesHash();

  @$internal
  @override
  $ProviderElement<List<String>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  List<String> create(Ref ref) {
    return pantryScopes(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<String>>(value),
    );
  }
}

String _$pantryScopesHash() => r'2bbc24b27454a15040ef3842093d54d073f25ea9';

/// The transport the shared pantry file is reached through, or `null` when
/// Google is not configured in this build, like the Drive backup destination.
/// With no transport there is no [syncEngineProvider] and nothing syncs.

@ProviderFor(syncTransport)
final syncTransportProvider = SyncTransportProvider._();

/// The transport the shared pantry file is reached through, or `null` when
/// Google is not configured in this build, like the Drive backup destination.
/// With no transport there is no [syncEngineProvider] and nothing syncs.

final class SyncTransportProvider
    extends $FunctionalProvider<SyncTransport?, SyncTransport?, SyncTransport?>
    with $Provider<SyncTransport?> {
  /// The transport the shared pantry file is reached through, or `null` when
  /// Google is not configured in this build, like the Drive backup destination.
  /// With no transport there is no [syncEngineProvider] and nothing syncs.
  SyncTransportProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncTransportProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncTransportHash();

  @$internal
  @override
  $ProviderElement<SyncTransport?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SyncTransport? create(Ref ref) {
    return syncTransport(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SyncTransport? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SyncTransport?>(value),
    );
  }
}

String _$syncTransportHash() => r'917fd0cea535d08e6ebae04830ad2b5c978661a7';

/// The membership operations of the shared pantry (ADR-11, D6), or `null`
/// when Google is not configured in this build.

@ProviderFor(drivePantryMembership)
final drivePantryMembershipProvider = DrivePantryMembershipProvider._();

/// The membership operations of the shared pantry (ADR-11, D6), or `null`
/// when Google is not configured in this build.

final class DrivePantryMembershipProvider
    extends
        $FunctionalProvider<
          DrivePantryMembership?,
          DrivePantryMembership?,
          DrivePantryMembership?
        >
    with $Provider<DrivePantryMembership?> {
  /// The membership operations of the shared pantry (ADR-11, D6), or `null`
  /// when Google is not configured in this build.
  DrivePantryMembershipProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'drivePantryMembershipProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$drivePantryMembershipHash();

  @$internal
  @override
  $ProviderElement<DrivePantryMembership?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DrivePantryMembership? create(Ref ref) {
    return drivePantryMembership(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DrivePantryMembership? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DrivePantryMembership?>(value),
    );
  }
}

String _$drivePantryMembershipHash() =>
    r'4921692d481ec38816376f7bd65c045187723207';

/// The [SyncEngine] of the open database, or `null` without a transport.
///
/// Depends on `databaseProvider`, so a restore (which invalidates it) yields
/// a new engine on the reopened database; the old one is disposed. The
/// scheduler of task C5 drives it.

@ProviderFor(syncEngine)
final syncEngineProvider = SyncEngineProvider._();

/// The [SyncEngine] of the open database, or `null` without a transport.
///
/// Depends on `databaseProvider`, so a restore (which invalidates it) yields
/// a new engine on the reopened database; the old one is disposed. The
/// scheduler of task C5 drives it.

final class SyncEngineProvider
    extends $FunctionalProvider<SyncEngine?, SyncEngine?, SyncEngine?>
    with $Provider<SyncEngine?> {
  /// The [SyncEngine] of the open database, or `null` without a transport.
  ///
  /// Depends on `databaseProvider`, so a restore (which invalidates it) yields
  /// a new engine on the reopened database; the old one is disposed. The
  /// scheduler of task C5 drives it.
  SyncEngineProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncEngineProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncEngineHash();

  @$internal
  @override
  $ProviderElement<SyncEngine?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SyncEngine? create(Ref ref) {
    return syncEngine(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SyncEngine? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SyncEngine?>(value),
    );
  }
}

String _$syncEngineHash() => r'41405f7377e0f5d3b5e19e11fbea6996480beb54';
