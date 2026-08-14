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

/// A [BackupStorageClient] bound to the user's chosen backup folder, or
/// `null` when no folder has been chosen (or the persisted grant is no longer
/// valid).
///
/// Returns `null` rather than throwing so callers can distinguish "not
/// configured" (a normal state the UI renders as *Not connected*) from a
/// genuine failure.
///
/// TODO(S4): this is a placeholder. `google_sign_in`/`googleapis` no longer
/// back this provider (removed by S2), but the SAF replacement — reading
/// `app_settings.backup_folder_uri`, constructing a `SafStorageClient` for it
/// and checking `hasWritePermission()` — belongs to S4's provider/controller
/// rewrite, not to this storage-layer refactor. Until S4 lands, this always
/// reports "no folder chosen".

@ProviderFor(backupStorageClient)
final backupStorageClientProvider = BackupStorageClientProvider._();

/// A [BackupStorageClient] bound to the user's chosen backup folder, or
/// `null` when no folder has been chosen (or the persisted grant is no longer
/// valid).
///
/// Returns `null` rather than throwing so callers can distinguish "not
/// configured" (a normal state the UI renders as *Not connected*) from a
/// genuine failure.
///
/// TODO(S4): this is a placeholder. `google_sign_in`/`googleapis` no longer
/// back this provider (removed by S2), but the SAF replacement — reading
/// `app_settings.backup_folder_uri`, constructing a `SafStorageClient` for it
/// and checking `hasWritePermission()` — belongs to S4's provider/controller
/// rewrite, not to this storage-layer refactor. Until S4 lands, this always
/// reports "no folder chosen".

final class BackupStorageClientProvider
    extends
        $FunctionalProvider<
          AsyncValue<BackupStorageClient?>,
          BackupStorageClient?,
          FutureOr<BackupStorageClient?>
        >
    with
        $FutureModifier<BackupStorageClient?>,
        $FutureProvider<BackupStorageClient?> {
  /// A [BackupStorageClient] bound to the user's chosen backup folder, or
  /// `null` when no folder has been chosen (or the persisted grant is no longer
  /// valid).
  ///
  /// Returns `null` rather than throwing so callers can distinguish "not
  /// configured" (a normal state the UI renders as *Not connected*) from a
  /// genuine failure.
  ///
  /// TODO(S4): this is a placeholder. `google_sign_in`/`googleapis` no longer
  /// back this provider (removed by S2), but the SAF replacement — reading
  /// `app_settings.backup_folder_uri`, constructing a `SafStorageClient` for it
  /// and checking `hasWritePermission()` — belongs to S4's provider/controller
  /// rewrite, not to this storage-layer refactor. Until S4 lands, this always
  /// reports "no folder chosen".
  BackupStorageClientProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backupStorageClientProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backupStorageClientHash();

  @$internal
  @override
  $FutureProviderElement<BackupStorageClient?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<BackupStorageClient?> create(Ref ref) {
    return backupStorageClient(ref);
  }
}

String _$backupStorageClientHash() =>
    r'426ecb38864356c35a5a7d3eda603cc8b645ee0b';

/// The backup service, or `null` when no backup folder is configured.
///
/// Depends on [databaseProvider], so invalidating the database (which is what
/// a restore does) also rebuilds the service against the reopened connection —
/// a service holding a closed `AppDatabase` would fail the *next* backup with
/// an error nobody would connect to the restore that caused it.

@ProviderFor(driveBackupService)
final driveBackupServiceProvider = DriveBackupServiceProvider._();

/// The backup service, or `null` when no backup folder is configured.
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
  /// The backup service, or `null` when no backup folder is configured.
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
    r'982711cd15db884840fa0328d1539edc5970402d';
