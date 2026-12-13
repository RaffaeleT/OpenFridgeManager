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

/// The factory of plain `http.Client`s the Drive adapter runs on.
///
/// A provider only so that tests can substitute a fake Drive (`MockClient`)
/// for the whole stack — storage client, folder resolver, Settings — without
/// any of them knowing.

@ProviderFor(driveHttpClientFactory)
final driveHttpClientFactoryProvider = DriveHttpClientFactoryProvider._();

/// The factory of plain `http.Client`s the Drive adapter runs on.
///
/// A provider only so that tests can substitute a fake Drive (`MockClient`)
/// for the whole stack — storage client, folder resolver, Settings — without
/// any of them knowing.

final class DriveHttpClientFactoryProvider
    extends
        $FunctionalProvider<
          HttpClientFactory,
          HttpClientFactory,
          HttpClientFactory
        >
    with $Provider<HttpClientFactory> {
  /// The factory of plain `http.Client`s the Drive adapter runs on.
  ///
  /// A provider only so that tests can substitute a fake Drive (`MockClient`)
  /// for the whole stack — storage client, folder resolver, Settings — without
  /// any of them knowing.
  DriveHttpClientFactoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'driveHttpClientFactoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$driveHttpClientFactoryHash();

  @$internal
  @override
  $ProviderElement<HttpClientFactory> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  HttpClientFactory create(Ref ref) {
    return driveHttpClientFactory(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HttpClientFactory value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HttpClientFactory>(value),
    );
  }
}

String _$driveHttpClientFactoryHash() =>
    r'b293b4ebb513b7ae8693d451f274f2b0615e6e71';

/// A [BackupStorageClient] bound to the active backup destination, or `null`
/// when none is configured.
///
/// The implementation follows `app_settings.backup_destination` (ADR-11, D1):
/// [SafStorageClient] for a SAF folder, [DriveBackupStorageClient] for the
/// Drive folder. A Drive destination in a build without Google configured
/// ([GoogleAuthService.isAvailable] `false`, see `docs/drive-setup.md`) is
/// treated as not configured: nothing in such a build can reach Drive, and
/// Settings offers SAF in its place.
///
/// Returns `null` rather than throwing so callers can distinguish "not
/// configured" (a normal state the UI renders as *Not connected*) from a
/// genuine failure. Whether the destination is *still* usable is not checked
/// here — that is [BackupStorageClient.hasWritePermission]'s job, asked by
/// `BackupService` immediately before it acts, closer to the operation that
/// would otherwise fail.

@ProviderFor(backupStorageClient)
final backupStorageClientProvider = BackupStorageClientProvider._();

/// A [BackupStorageClient] bound to the active backup destination, or `null`
/// when none is configured.
///
/// The implementation follows `app_settings.backup_destination` (ADR-11, D1):
/// [SafStorageClient] for a SAF folder, [DriveBackupStorageClient] for the
/// Drive folder. A Drive destination in a build without Google configured
/// ([GoogleAuthService.isAvailable] `false`, see `docs/drive-setup.md`) is
/// treated as not configured: nothing in such a build can reach Drive, and
/// Settings offers SAF in its place.
///
/// Returns `null` rather than throwing so callers can distinguish "not
/// configured" (a normal state the UI renders as *Not connected*) from a
/// genuine failure. Whether the destination is *still* usable is not checked
/// here — that is [BackupStorageClient.hasWritePermission]'s job, asked by
/// `BackupService` immediately before it acts, closer to the operation that
/// would otherwise fail.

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
  /// A [BackupStorageClient] bound to the active backup destination, or `null`
  /// when none is configured.
  ///
  /// The implementation follows `app_settings.backup_destination` (ADR-11, D1):
  /// [SafStorageClient] for a SAF folder, [DriveBackupStorageClient] for the
  /// Drive folder. A Drive destination in a build without Google configured
  /// ([GoogleAuthService.isAvailable] `false`, see `docs/drive-setup.md`) is
  /// treated as not configured: nothing in such a build can reach Drive, and
  /// Settings offers SAF in its place.
  ///
  /// Returns `null` rather than throwing so callers can distinguish "not
  /// configured" (a normal state the UI renders as *Not connected*) from a
  /// genuine failure. Whether the destination is *still* usable is not checked
  /// here — that is [BackupStorageClient.hasWritePermission]'s job, asked by
  /// `BackupService` immediately before it acts, closer to the operation that
  /// would otherwise fail.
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
    r'ac886e6d40da7a9b256d39c218480ffee8c2704c';

/// Whether the last backup attempt found that Google Drive must be
/// reconnected ([BackupFailureReason.authorizationRequired]).
///
/// The record ADR-11 (D1) asks for: an automatic backup never prompts, so when
/// it hits a missing authorization it can only leave this flag behind, and
/// Settings turns it into a "Reconnect Google Drive" notice. In memory on
/// purpose: after a restart the next attempt finds out again, and a stale
/// persisted flag could keep nagging about a problem already solved.

@ProviderFor(BackupAuthorizationRequired)
final backupAuthorizationRequiredProvider =
    BackupAuthorizationRequiredProvider._();

/// Whether the last backup attempt found that Google Drive must be
/// reconnected ([BackupFailureReason.authorizationRequired]).
///
/// The record ADR-11 (D1) asks for: an automatic backup never prompts, so when
/// it hits a missing authorization it can only leave this flag behind, and
/// Settings turns it into a "Reconnect Google Drive" notice. In memory on
/// purpose: after a restart the next attempt finds out again, and a stale
/// persisted flag could keep nagging about a problem already solved.
final class BackupAuthorizationRequiredProvider
    extends $NotifierProvider<BackupAuthorizationRequired, bool> {
  /// Whether the last backup attempt found that Google Drive must be
  /// reconnected ([BackupFailureReason.authorizationRequired]).
  ///
  /// The record ADR-11 (D1) asks for: an automatic backup never prompts, so when
  /// it hits a missing authorization it can only leave this flag behind, and
  /// Settings turns it into a "Reconnect Google Drive" notice. In memory on
  /// purpose: after a restart the next attempt finds out again, and a stale
  /// persisted flag could keep nagging about a problem already solved.
  BackupAuthorizationRequiredProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backupAuthorizationRequiredProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backupAuthorizationRequiredHash();

  @$internal
  @override
  BackupAuthorizationRequired create() => BackupAuthorizationRequired();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$backupAuthorizationRequiredHash() =>
    r'ec86219cc9a842ee9a491e7e08e7e8400fd0625d';

/// Whether the last backup attempt found that Google Drive must be
/// reconnected ([BackupFailureReason.authorizationRequired]).
///
/// The record ADR-11 (D1) asks for: an automatic backup never prompts, so when
/// it hits a missing authorization it can only leave this flag behind, and
/// Settings turns it into a "Reconnect Google Drive" notice. In memory on
/// purpose: after a restart the next attempt finds out again, and a stale
/// persisted flag could keep nagging about a problem already solved.

abstract class _$BackupAuthorizationRequired extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The backup service, or `null` when no backup destination is configured.
///
/// Depends on [databaseProvider], so invalidating the database (which is what
/// a restore does) also rebuilds the service against the reopened connection —
/// a service holding a closed `AppDatabase` would fail the *next* backup with
/// an error nobody would connect to the restore that caused it.

@ProviderFor(backupService)
final backupServiceProvider = BackupServiceProvider._();

/// The backup service, or `null` when no backup destination is configured.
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
  /// The backup service, or `null` when no backup destination is configured.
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
