import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../db/app_database.dart';
import '../db/database_providers.dart';
import '../repositories/device_id_provider.dart';
import 'drive_api_client.dart';
import 'drive_auth.dart';
import 'drive_backup_service.dart';
import 'googleapis_drive_client.dart';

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

/// Google authentication for Drive.
@Riverpod(keepAlive: true)
DriveAuth driveAuth(Ref ref) => GoogleSignInDriveAuth();

/// A [DriveApiClient] bound to the currently authorized account, or `null`
/// when the user is not connected.
///
/// Returns `null` rather than throwing so callers can distinguish "not signed
/// in" (a normal state the UI renders as *Not connected*) from a genuine
/// failure.
@Riverpod(keepAlive: true)
Future<DriveApiClient?> driveApiClient(Ref ref) async {
  final auth = ref.watch(driveAuthProvider);
  final client = await auth.authorizedClient();
  if (client == null) {
    return null;
  }
  ref.onDispose(client.close);
  return GoogleApisDriveClient(client);
}

/// The backup service, or `null` when no Drive account is connected.
///
/// Depends on [databaseProvider], so invalidating the database (which is what
/// a restore does) also rebuilds the service against the reopened connection —
/// a service holding a closed `AppDatabase` would fail the *next* backup with
/// an error nobody would connect to the restore that caused it.
@Riverpod(keepAlive: true)
Future<DriveBackupService?> driveBackupService(Ref ref) async {
  final client = await ref.watch(driveApiClientProvider.future);
  if (client == null) {
    return null;
  }
  final database = ref.watch(databaseProvider);
  final deviceId = await ref.watch(deviceIdProvider.future);
  final databasePath = await ref.watch(databaseFilePathProvider.future);

  return DriveBackupService(
    database: database,
    client: client,
    databasePath: databasePath,
    // Staged in the database's own directory: the restore swap uses
    // `File.rename`, which is only atomic within one filesystem.
    workingDirectory: File(databasePath).parent.path,
    deviceId: deviceId,
  );
}
