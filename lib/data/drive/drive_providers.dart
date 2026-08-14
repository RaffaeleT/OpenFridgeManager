import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../db/app_database.dart';
import '../db/database_providers.dart';
import '../repositories/device_id_provider.dart';
import 'backup_service.dart';
import 'backup_storage_client.dart';

part 'drive_providers.g.dart';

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
@Riverpod(keepAlive: true)
Future<BackupStorageClient?> backupStorageClient(Ref ref) async {
  return null;
}

/// The backup service, or `null` when no backup folder is configured.
///
/// Depends on [databaseProvider], so invalidating the database (which is what
/// a restore does) also rebuilds the service against the reopened connection —
/// a service holding a closed `AppDatabase` would fail the *next* backup with
/// an error nobody would connect to the restore that caused it.
@Riverpod(keepAlive: true)
Future<BackupService?> driveBackupService(Ref ref) async {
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
