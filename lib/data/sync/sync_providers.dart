import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../backup/backup_providers.dart';
import '../db/database_providers.dart';
import '../google/google_auth_providers.dart';
import '../google/google_auth_service.dart';
import '../google/google_scopes.dart';
import 'drive_pantry_membership.dart';
import 'drive_sync_transport.dart';
import 'sync_engine.dart';
import 'sync_gate.dart';
import 'sync_transport.dart';

part 'sync_providers.g.dart';

/// The process-wide [SyncGate] (ADR-11, D7.1).
///
/// Deliberately **not** dependent on `databaseProvider`: the gate must
/// outlive the database instance a restore closes and reopens, so that no
/// sync operation runs on either side of the swap. The restore controller
/// suspends it before reading this device's state and resumes it after the
/// state has been written back on the restored database.
@Riverpod(keepAlive: true)
SyncGate syncGate(Ref ref) => SyncGate();

/// The OAuth scopes of the shared pantry: `drive.file`, or `drive` in builds
/// made with `--dart-define=SYNC_DRIVE_SCOPE=full` (see [pantryScopesFor]).
/// A provider so that tests can exercise both.
@Riverpod(keepAlive: true)
List<String> pantryScopes(Ref ref) => pantryScopesFor(syncDriveScopeOption);

/// The transport the shared pantry file is reached through, or `null` when
/// Google is not configured in this build, like the Drive backup destination.
/// With no transport there is no [syncEngineProvider] and nothing syncs.
@Riverpod(keepAlive: true)
SyncTransport? syncTransport(Ref ref) {
  final auth = ref.watch(googleAuthServiceProvider);
  if (!auth.isAvailable) {
    return null;
  }
  return DriveSyncTransport(
    tokens: ScopedAccessTokenSource(auth, ref.watch(pantryScopesProvider)),
    httpClientFactory: ref.watch(driveHttpClientFactoryProvider),
  );
}

/// The membership operations of the shared pantry (ADR-11, D6), or `null`
/// when Google is not configured in this build.
@Riverpod(keepAlive: true)
DrivePantryMembership? drivePantryMembership(Ref ref) {
  final auth = ref.watch(googleAuthServiceProvider);
  if (!auth.isAvailable) {
    return null;
  }
  return DrivePantryMembership(
    auth: auth,
    scopes: ref.watch(pantryScopesProvider),
    httpClientFactory: ref.watch(driveHttpClientFactoryProvider),
  );
}

/// The [SyncEngine] of the open database, or `null` without a transport.
///
/// Depends on `databaseProvider`, so a restore (which invalidates it) yields
/// a new engine on the reopened database; the old one is disposed. The
/// scheduler of task C5 drives it.
@Riverpod(keepAlive: true)
SyncEngine? syncEngine(Ref ref) {
  final transport = ref.watch(syncTransportProvider);
  if (transport == null) {
    return null;
  }
  final engine = SyncEngine(
    database: ref.watch(databaseProvider),
    transport: transport,
    gate: ref.watch(syncGateProvider),
  );
  ref.onDispose(engine.dispose);
  return engine;
}
