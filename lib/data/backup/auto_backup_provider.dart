import 'dart:async';

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../db/database_providers.dart';
import '../repositories/repository_providers.dart';
import 'backup_providers.dart';
import 'backup_scheduler.dart';

part 'auto_backup_provider.g.dart';

/// Schedules a debounced backup whenever the inventory changes and
/// automatic backup is enabled.
///
/// # Why the trigger is a table stream and not the write paths
///
/// The alternative is to call `schedule()` from every mutating repository
/// method. That spreads a cross-cutting concern over a dozen call sites and,
/// more importantly, silently misses any write added later — a backup feature
/// that quietly stops covering new kinds of change is worse than one that
/// visibly does not work. Watching drift's update stream for the user-data
/// tables means *every* write to them is covered by construction, including
/// ones written after this code.
///
/// # Which tables, and why not all of them
///
/// Only `product_items`, `locations`, `categories` and `status_rules` (the
/// tables carrying user data) schedule a backup. `app_settings` MUST stay
/// excluded: every successful backup ends with `setLastBackupAt`, an UPDATE on
/// `app_settings`. Reacting to it would schedule another backup after each
/// one, forever (a self-feeding loop: 15 backups in 30 idle minutes). For the
/// same reason a manual backup must not restart it. `off_product_cache` is
/// excluded too: scan lookups write it and it is a disposable cache, not user
/// data.
///
/// The stream is a `tableUpdates` notification, not a query: it costs nothing
/// per event and carries no rows, so listening to it does not add a query to
/// the app's hot path.
@Riverpod(keepAlive: true)
BackupScheduler autoBackupScheduler(Ref ref) {
  final scheduler = BackupScheduler(
    onBackup: () async {
      // Re-read on every run rather than capturing: `autoBackup` may have been
      // switched off during the quiet period, and a backup the user just
      // disabled must not fire.
      final settings = await ref
          .read(appSettingsRepositoryProvider)
          .ensureSettings();
      // "Is backup configured" is `backup_destination` since schema v4
      // (ADR-11, D1): SAF folder or Drive folder, one at a time.
      if (!settings.autoBackup || settings.backupDestination == null) {
        return;
      }
      final service = await ref.read(backupServiceProvider.future);
      if (service == null) {
        return;
      }
      // Never any UI from here (ADR-11, D1). With Drive and no token
      // obtainable silently, `backupNow` fails with `authorizationRequired`
      // before doing any work; the outcome is recorded so Settings can ask the
      // user to reconnect, and the scheduler simply waits for the next change.
      final result = await service.backupNow();
      ref
          .read(backupAuthorizationRequiredProvider.notifier)
          .recordOutcome(result);
      if (result.isSuccess) {
        await ref
            .read(appSettingsRepositoryProvider)
            .setLastBackupAt(DateTime.now());
      }
    },
  );
  ref.onDispose(scheduler.dispose);
  return scheduler;
}

/// Subscribes the [autoBackupScheduler] to inventory changes.
///
/// Watched once from the app shell. Kept separate from the scheduler provider
/// so that owning the timer and owning the subscription are disposed
/// independently — a rebuild of the subscription must not drop a backup that
/// is already pending.
@Riverpod(keepAlive: true)
Future<void> autoBackupTrigger(Ref ref) async {
  final database = ref.watch(databaseProvider);
  final scheduler = ref.watch(autoBackupSchedulerProvider);

  final subscription = database
      .tableUpdates(
        TableUpdateQuery.onAllTables([
          database.productItems,
          database.locations,
          database.categories,
          database.statusRules,
        ]),
      )
      .listen((_) {
        scheduler.schedule();
      });
  ref.onDispose(subscription.cancel);
}
