import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/result.dart';
import '../db/database_providers.dart';
import 'sync_engine.dart';
import 'sync_providers.dart';
import 'sync_scheduler.dart';

part 'sync_scheduler_provider.g.dart';

/// The app's [SyncScheduler].
///
/// It does not depend on the database: it survives a restore, and reads the
/// engine of the moment on every cycle.
@Riverpod(keepAlive: true)
SyncScheduler syncScheduler(Ref ref) {
  const suspended = Result<SyncReport>.failure(
    Failure('a restore is in progress', cause: SyncFailureReason.suspended),
  );
  final scheduler = SyncScheduler(
    onSync: (trigger) async {
      final gate = ref.read(syncGateProvider);
      // Checked before anything else: during a restore, reading the engine
      // would open a new database on the file being swapped.
      if (gate.isSuspended) {
        return suspended;
      }
      // Through the gate, so a restore cannot close the database under the
      // query. No engine or no membership means no Google call at all.
      final member = await gate.run(() async {
        final engine = ref.read(syncEngineProvider);
        return engine != null && await engine.readMembership() != null;
      });
      if (member == null || gate.isSuspended) {
        return suspended;
      }
      if (!member) {
        return null;
      }
      return ref.read(syncEngineProvider)?.sync(trigger: trigger);
    },
  );
  ref.onDispose(scheduler.dispose);
  return scheduler;
}

/// Tells the [syncScheduler] about inventory changes.
///
/// Watched once from the app shell, like `autoBackupTrigger`, and listening to
/// the same four tables. A remote apply notifies them too: the cycle it
/// schedules stops at the change counter, with no network (ADR-11, D4).
/// `sync_state` and `app_settings` are excluded, so neither a cycle nor a
/// backup schedules another cycle.
@Riverpod(keepAlive: true)
void syncChangeListener(Ref ref) {
  final database = ref.watch(databaseProvider);
  final scheduler = ref.watch(syncSchedulerProvider);
  final subscription = database
      .tableUpdates(
        TableUpdateQuery.onAllTables([
          database.productItems,
          database.locations,
          database.categories,
          database.statusRules,
        ]),
      )
      .listen((_) => scheduler.localChanged());
  ref.onDispose(subscription.cancel);
}
