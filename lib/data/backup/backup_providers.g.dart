// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'backup_providers.dart';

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
/// `null` when no folder has been chosen.
///
/// Returns `null` rather than throwing so callers can distinguish "not
/// configured" (a normal state the UI renders as *Not connected*) from a
/// genuine failure. Whether the persisted grant is *still* valid is not
/// checked here — that is [BackupStorageClient.hasWritePermission]'s job,
/// asked by `BackupService` immediately before it acts, closer to the
/// operation that would otherwise fail.

@ProviderFor(backupStorageClient)
final backupStorageClientProvider = BackupStorageClientProvider._();

/// A [BackupStorageClient] bound to the user's chosen backup folder, or
/// `null` when no folder has been chosen.
///
/// Returns `null` rather than throwing so callers can distinguish "not
/// configured" (a normal state the UI renders as *Not connected*) from a
/// genuine failure. Whether the persisted grant is *still* valid is not
/// checked here — that is [BackupStorageClient.hasWritePermission]'s job,
/// asked by `BackupService` immediately before it acts, closer to the
/// operation that would otherwise fail.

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
  /// `null` when no folder has been chosen.
  ///
  /// Returns `null` rather than throwing so callers can distinguish "not
  /// configured" (a normal state the UI renders as *Not connected*) from a
  /// genuine failure. Whether the persisted grant is *still* valid is not
  /// checked here — that is [BackupStorageClient.hasWritePermission]'s job,
  /// asked by `BackupService` immediately before it acts, closer to the
  /// operation that would otherwise fail.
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
    r'4923fd41950dc310bf3aff090cddd86ce4c257d8';

/// The backup service, or `null` when no backup folder is configured.
///
/// Depends on [databaseProvider], so invalidating the database (which is what
/// a restore does) also rebuilds the service against the reopened connection —
/// a service holding a closed `AppDatabase` would fail the *next* backup with
/// an error nobody would connect to the restore that caused it.

@ProviderFor(backupService)
final backupServiceProvider = BackupServiceProvider._();

/// The backup service, or `null` when no backup folder is configured.
///
/// Depends on [databaseProvider], so invalidating the database (which is what
/// a restore does) also rebuilds the service against the reopened connection —
/// a service holding a closed `AppDatabase` would fail the *next* backup with
/// an error nobody would connect to the restore that caused it.

final class BackupServiceProvider
    extends
        $FunctionalProvider<
          AsyncValue<BackupService?>,
          BackupService?,
          FutureOr<BackupService?>
        >
    with $FutureModifier<BackupService?>, $FutureProvider<BackupService?> {
  /// The backup service, or `null` when no backup folder is configured.
  ///
  /// Depends on [databaseProvider], so invalidating the database (which is what
  /// a restore does) also rebuilds the service against the reopened connection —
  /// a service holding a closed `AppDatabase` would fail the *next* backup with
  /// an error nobody would connect to the restore that caused it.
  BackupServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backupServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backupServiceHash();

  @$internal
  @override
  $FutureProviderElement<BackupService?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<BackupService?> create(Ref ref) {
    return backupService(ref);
  }
}

String _$backupServiceHash() => r'3309531ff8311a33e445f888dc879d772428df23';
