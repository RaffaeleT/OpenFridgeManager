import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:open_fridge_manager/app.dart';
import 'package:open_fridge_manager/data/db/database_providers.dart';
import 'package:open_fridge_manager/data/backup/auto_backup_provider.dart';
import 'package:open_fridge_manager/data/backup/backup_scheduler.dart';

import '../features/test_database_helper.dart';

/// Tests that closes the two gaps this task exists to close: nobody observing
/// [autoBackupTriggerProvider], and nobody calling [BackupScheduler.flush] on
/// backgrounding.
///
/// Does not instantiate [SafStorageClient]: `backupFolderUri` is null by
/// default (a fresh in-memory database has no backup folder configured), so
/// `autoBackupScheduler`'s `onBackup` returns before ever reaching
/// `backupServiceProvider` — the platform-channel-backed provider chain is
/// never built.
void main() {
  testWidgets(
    'mounting the app root subscribes autoBackupTriggerProvider to inventory '
    'changes',
    (WidgetTester tester) async {
      final database = openTestDatabase();
      addTearDown(database.close);

      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWith((ref) => database)],
      );
      addTearDown(container.dispose);

      // Before the root is mounted, nothing keeps the trigger's subscription
      // alive: this is gap #1 from the task description.
      expect(
        container.exists(autoBackupTriggerProvider),
        isFalse,
        reason: 'nothing should be watching the trigger yet',
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const OpenFridgeManagerApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        container.exists(autoBackupTriggerProvider),
        isTrue,
        reason:
            'the app root must watch autoBackupTriggerProvider so its '
            'subscription to inventory changes stays alive for the life of '
            'the app',
      );

      // Drive the scheduler through the actual subscription rather than
      // asserting on internals: a table update reaching the database must
      // result in a pending backup. Not asserted as `false` beforehand: the
      // app's own startup reads (e.g. the Home page loading settings) may
      // already have scheduled work by this point, which is itself further
      // evidence the subscription is live.
      final scheduler = container.read(autoBackupSchedulerProvider);

      // A distinct write, timestamped so it is unambiguously the one this
      // assertion is about.
      await database.appSettingsDao.setLastBackupAt(DateTime(2026, 8, 14));
      // Let the tableUpdates stream (a microtask-scheduled broadcast stream)
      // deliver the notification to the trigger's listener.
      await tester.pump();

      expect(
        scheduler.hasPendingWork,
        isTrue,
        reason:
            'a database write must reach the scheduler through the '
            'subscription the app root keeps alive',
      );

      // This test is only about the subscription reaching the scheduler, not
      // about the backup actually firing two minutes later: cancel the
      // pending debounce timer explicitly so it does not trip
      // flutter_test's "no pending timers" invariant at teardown.
      scheduler.dispose();
    },
  );

  testWidgets('backgrounding the app flushes a pending automatic backup', (
    WidgetTester tester,
  ) async {
    final database = openTestDatabase();
    addTearDown(database.close);

    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWith((ref) => database)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const OpenFridgeManagerApp(),
      ),
    );
    await tester.pumpAndSettle();

    final scheduler = container.read(autoBackupSchedulerProvider);
    await database.appSettingsDao.setLastBackupAt(DateTime(2026, 8, 14));
    await tester.pump();
    expect(scheduler.hasPendingWork, isTrue);

    // Simulate the app going to background. `flush()` runs the pending
    // backup immediately instead of waiting out the two-minute debounce;
    // with no backup folder configured, `onBackup` returns quickly, so the
    // pending work clears.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    await tester.pump();

    expect(
      scheduler.hasPendingWork,
      isFalse,
      reason:
          'AppLifecycleState.paused must flush the pending debounce '
          'instead of leaving it to fire on its own two minutes later',
    );
  });
}
