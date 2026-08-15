import 'dart:async';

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
/// visibly does not work. Watching drift's `product_items` update stream means
/// *every* write is covered by construction, including ones written after this
/// code.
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
      // The "is backup configured" gate moved from the Google Drive account
      // email to the granted backup folder URI in schema v2: the URI is now
      // the only durable handle to a destination the app is allowed to
      // write to.
      if (!settings.autoBackup || settings.backupFolderUri == null) {
        return;
      }
      final service = await ref.read(backupServiceProvider.future);
      if (service == null) {
        return;
      }
      final result = await service.backupNow();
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

  final subscription = database.tableUpdates().listen((_) {
    scheduler.schedule();
  });
  ref.onDispose(subscription.cancel);
}
