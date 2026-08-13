// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'drive_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Absolute path of the live database file.
///
/// Reproduces what `drift_flutter` resolves `driftDatabase(name: …)` to —
/// `<applicationDocuments>/<name>.sqlite`, see `drift_flutter/src/native.dart`
/// — because the restore has to move that exact file and drift does not expose
/// the path it picked. The name itself is read from
/// [AppDatabase.databaseName] rather than repeated here, so the two cannot
/// drift apart.

@ProviderFor(databaseFilePath)
final databaseFilePathProvider = DatabaseFilePathProvider._();

/// Absolute path of the live database file.
///
/// Reproduces what `drift_flutter` resolves `driftDatabase(name: …)` to —
/// `<applicationDocuments>/<name>.sqlite`, see `drift_flutter/src/native.dart`
/// — because the restore has to move that exact file and drift does not expose
/// the path it picked. The name itself is read from
/// [AppDatabase.databaseName] rather than repeated here, so the two cannot
/// drift apart.

final class DatabaseFilePathProvider
    extends $FunctionalProvider<AsyncValue<String>, String, FutureOr<String>>
    with $FutureModifier<String>, $FutureProvider<String> {
  /// Absolute path of the live database file.
  ///
  /// Reproduces what `drift_flutter` resolves `driftDatabase(name: …)` to —
  /// `<applicationDocuments>/<name>.sqlite`, see `drift_flutter/src/native.dart`
  /// — because the restore has to move that exact file and drift does not expose
  /// the path it picked. The name itself is read from
  /// [AppDatabase.databaseName] rather than repeated here, so the two cannot
  /// drift apart.
  DatabaseFilePathProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'databaseFilePathProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$databaseFilePathHash();

  @$internal
  @override
  $FutureProviderElement<String> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<String> create(Ref ref) {
    return databaseFilePath(ref);
  }
}

String _$databaseFilePathHash() => r'e3456da4916d440dff5b33be2a11221f80a57c8d';

/// Google authentication for Drive.

@ProviderFor(driveAuth)
final driveAuthProvider = DriveAuthProvider._();

/// Google authentication for Drive.

final class DriveAuthProvider
    extends $FunctionalProvider<DriveAuth, DriveAuth, DriveAuth>
    with $Provider<DriveAuth> {
  /// Google authentication for Drive.
  DriveAuthProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'driveAuthProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$driveAuthHash();

  @$internal
  @override
  $ProviderElement<DriveAuth> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DriveAuth create(Ref ref) {
    return driveAuth(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DriveAuth value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DriveAuth>(value),
    );
  }
}

String _$driveAuthHash() => r'f8cc02dd28737a4f0d6eef425471f018917743ce';

/// A [DriveApiClient] bound to the currently authorized account, or `null`
/// when the user is not connected.
///
/// Returns `null` rather than throwing so callers can distinguish "not signed
/// in" (a normal state the UI renders as *Not connected*) from a genuine
/// failure.

@ProviderFor(driveApiClient)
final driveApiClientProvider = DriveApiClientProvider._();

/// A [DriveApiClient] bound to the currently authorized account, or `null`
/// when the user is not connected.
///
/// Returns `null` rather than throwing so callers can distinguish "not signed
/// in" (a normal state the UI renders as *Not connected*) from a genuine
/// failure.

final class DriveApiClientProvider
    extends
        $FunctionalProvider<
          AsyncValue<DriveApiClient?>,
          DriveApiClient?,
          FutureOr<DriveApiClient?>
        >
    with $FutureModifier<DriveApiClient?>, $FutureProvider<DriveApiClient?> {
  /// A [DriveApiClient] bound to the currently authorized account, or `null`
  /// when the user is not connected.
  ///
  /// Returns `null` rather than throwing so callers can distinguish "not signed
  /// in" (a normal state the UI renders as *Not connected*) from a genuine
  /// failure.
  DriveApiClientProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'driveApiClientProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$driveApiClientHash();

  @$internal
  @override
  $FutureProviderElement<DriveApiClient?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<DriveApiClient?> create(Ref ref) {
    return driveApiClient(ref);
  }
}

String _$driveApiClientHash() => r'3c3b80f3f69fdc73df5c50c58f41b53912d0aa04';

/// The backup service, or `null` when no Drive account is connected.
///
/// Depends on [databaseProvider], so invalidating the database (which is what
/// a restore does) also rebuilds the service against the reopened connection —
/// a service holding a closed `AppDatabase` would fail the *next* backup with
/// an error nobody would connect to the restore that caused it.

@ProviderFor(driveBackupService)
final driveBackupServiceProvider = DriveBackupServiceProvider._();

/// The backup service, or `null` when no Drive account is connected.
///
/// Depends on [databaseProvider], so invalidating the database (which is what
/// a restore does) also rebuilds the service against the reopened connection —
/// a service holding a closed `AppDatabase` would fail the *next* backup with
/// an error nobody would connect to the restore that caused it.

final class DriveBackupServiceProvider
    extends
        $FunctionalProvider<
          AsyncValue<DriveBackupService?>,
          DriveBackupService?,
          FutureOr<DriveBackupService?>
        >
    with
        $FutureModifier<DriveBackupService?>,
        $FutureProvider<DriveBackupService?> {
  /// The backup service, or `null` when no Drive account is connected.
  ///
  /// Depends on [databaseProvider], so invalidating the database (which is what
  /// a restore does) also rebuilds the service against the reopened connection —
  /// a service holding a closed `AppDatabase` would fail the *next* backup with
  /// an error nobody would connect to the restore that caused it.
  DriveBackupServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'driveBackupServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$driveBackupServiceHash();

  @$internal
  @override
  $FutureProviderElement<DriveBackupService?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<DriveBackupService?> create(Ref ref) {
    return driveBackupService(ref);
  }
}

String _$driveBackupServiceHash() =>
    r'e76d56e9fdc76790ffa93eb7933d314fac71e82f';
