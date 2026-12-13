import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../db/database_providers.dart';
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

/// The transport the shared pantry file is reached through, or `null` when
/// none is available in this build.
///
/// `null` until task C4 provides `DriveSyncTransport` (and, after it, in any
/// build without Google configured, like the Drive backup destination). With
/// no transport there is no [syncEngineProvider] and nothing syncs.
@Riverpod(keepAlive: true)
SyncTransport? syncTransport(Ref ref) => null;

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
