import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/result.dart';
import '../../domain/entities/entities.dart';
import '../db/app_database.dart';
import '../db/database_providers.dart';
import '../google/google_auth_providers.dart';
import '../google/google_auth_service.dart';
import '../repositories/device_id_provider.dart';
import '../repositories/repository_providers.dart';
import 'backup_failure_reason.dart';
import 'backup_service.dart';
import 'backup_storage_client.dart';
import 'drive_backup_storage_client.dart';
import 'saf_storage_client.dart';

part 'backup_providers.g.dart';

/// Absolute path of the live database file.
///
/// Reproduces what `drift_flutter` resolves `driftDatabase(name: …)` to —
/// `<applicationDocuments>/<name>.sqlite`, see `drift_flutter/src/native.dart`
/// — because the restore has to move that exact file and drift does not expose
/// the path it picked. The name itself is read from
/// [AppDatabase.databaseName] rather than repeated here, so the two cannot
/// drift apart.
@Riverpod(keepAlive: true)
Future<String> databaseFilePath(Ref ref) async {
  final directory = await getApplicationDocumentsDirectory();
  return p.join(directory.path, '${AppDatabase.databaseName}.sqlite');
}

/// The factory of plain `http.Client`s the Drive adapter runs on.
///
/// A provider only so that tests can substitute a fake Drive (`MockClient`)
/// for the whole stack — storage client, folder resolver, Settings — without
/// any of them knowing.
@Riverpod(keepAlive: true)
HttpClientFactory driveHttpClientFactory(Ref ref) => http.Client.new;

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
@Riverpod(keepAlive: true)
Future<BackupStorageClient?> backupStorageClient(Ref ref) async {
  final repository = ref.watch(appSettingsRepositoryProvider);
  final settings = await repository.ensureSettings();
  switch (settings.backupDestination) {
    case null:
      return null;
    case SafBackupDestination(:final folderUri):
      return SafStorageClient(folderUri);
    case DriveBackupDestination(:final folderId):
      final auth = ref.watch(googleAuthServiceProvider);
      if (!auth.isAvailable) {
        return null;
      }
      return DriveBackupStorageClient(
        tokens: auth,
        folderId: folderId,
        httpClientFactory: ref.watch(driveHttpClientFactoryProvider),
      );
  }
}

/// Whether the last backup attempt found that Google Drive must be
/// reconnected ([BackupFailureReason.authorizationRequired]).
///
/// The record ADR-11 (D1) asks for: an automatic backup never prompts, so when
/// it hits a missing authorization it can only leave this flag behind, and
/// Settings turns it into a "Reconnect Google Drive" notice. In memory on
/// purpose: after a restart the next attempt finds out again, and a stale
/// persisted flag could keep nagging about a problem already solved.
@Riverpod(keepAlive: true)
class BackupAuthorizationRequired extends _$BackupAuthorizationRequired {
  @override
  bool build() => false;

  /// Updates the flag from the outcome of a backup operation: set by an
  /// [BackupFailureReason.authorizationRequired] failure, cleared by a
  /// success, left alone by any other failure (which says nothing about the
  /// authorization).
  void recordOutcome(Result<Object?> result) {
    switch (result) {
      case Success<Object?>():
        state = false;
      case FailureResult<Object?>(:final failure)
          when failure.cause == BackupFailureReason.authorizationRequired:
        state = true;
      case FailureResult<Object?>():
        break;
    }
  }

  /// Clears the flag, after the user reconnected or changed destination.
  void clear() => state = false;
}

/// The backup service, or `null` when no backup destination is configured.
///
/// Depends on [databaseProvider], so invalidating the database (which is what
/// a restore does) also rebuilds the service against the reopened connection —
/// a service holding a closed `AppDatabase` would fail the *next* backup with
/// an error nobody would connect to the restore that caused it.
@Riverpod(keepAlive: true)
Future<BackupService?> backupService(Ref ref) async {
  final client = await ref.watch(backupStorageClientProvider.future);
  if (client == null) {
    return null;
  }
  final database = ref.watch(databaseProvider);
  final deviceId = await ref.watch(deviceIdProvider.future);
  final databasePath = await ref.watch(databaseFilePathProvider.future);

  // Retention is whatever the user configured, not a constant. `0` means "keep
  // every snapshot" — the sentinel documented on the column and honoured by
  // `BackupService`; it must reach the service unchanged rather than being
  // normalized into a count here.
  final settings = await database.appSettingsDao.ensureSettings();

  return BackupService(
    database: database,
    client: client,
    databasePath: databasePath,
    // Staged in the database's own directory: the restore swap uses
    // `File.rename`, which is only atomic within one filesystem.
    workingDirectory: File(databasePath).parent.path,
    deviceId: deviceId,
    retainedSnapshots: settings.retainedSnapshots,
  );
}
