import 'package:drift/drift.dart' show Value;
import 'package:fake_async/fake_async.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:open_fridge_manager/app.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/db/database_providers.dart';
import 'package:open_fridge_manager/data/backup/auto_backup_provider.dart';
import 'package:open_fridge_manager/data/backup/backup_scheduler.dart';

import '../db/test_database.dart' show productFixture, testNow;
import '../features/test_database_helper.dart';

/// Tests that closes the two gaps this task exists to close: nobody observing
/// [autoBackupTriggerProvider], and nobody calling [BackupScheduler.flush] on
/// backgrounding.
///
/// Does not instantiate [SafStorageClient]: `backupDestination` is null by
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

      // A real user-data write: only the inventory/taxonomy tables schedule a
      // backup (app_settings writes must not, see auto_backup_provider.dart).
      await database.productItemsDao.insertItem(
        productFixture(id: 'p-activation'),
        deviceId: 'test-device',
        now: testNow,
      );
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
    await database.productItemsDao.insertItem(
      productFixture(id: 'p-background'),
      deviceId: 'test-device',
      now: testNow,
    );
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

  group('trigger filtering', () {
    const debounce = Duration(minutes: 2);

    /// Builds a container whose scheduler counts backups; each backup does
    /// what the real one does on success: `setLastBackupAt`.
    ({ProviderContainer container, AppDatabase db, int Function() backups})
    setUpTrigger(FakeAsync async, {bool writeLastBackupAt = true}) {
      final db = openTestDatabase();
      // The first query opens the database and runs the seed, which writes the
      // taxonomy tables; let that settle before subscribing so the test only
      // observes its own writes.
      db.customSelect('select 1').get();
      async.flushMicrotasks();
      var backups = 0;
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWith((ref) => db),
          autoBackupSchedulerProvider.overrideWith((ref) {
            final scheduler = BackupScheduler(
              debounce: debounce,
              onBackup: () async {
                backups++;
                if (writeLastBackupAt) {
                  await db.appSettingsDao.setLastBackupAt(DateTime.now());
                }
              },
            );
            ref.onDispose(scheduler.dispose);
            return scheduler;
          }),
        ],
      );
      container.read(autoBackupTriggerProvider);
      return (container: container, db: db, backups: () => backups);
    }

    test('a successful backup does not schedule another one', () {
      fakeAsync((async) {
        final t = setUpTrigger(async);
        t.db.productItemsDao.insertItem(
          productFixture(id: 'p1'),
          deviceId: 'test-device',
          now: testNow,
        );
        async.flushMicrotasks();

        async.elapse(const Duration(minutes: 30));

        expect(
          t.backups(),
          1,
          reason:
              'setLastBackupAt (app_settings) after a backup must not feed '
              'the trigger: one write, one backup',
        );
        t.container.dispose();
        t.db.close();
        async.flushMicrotasks();
      });
    });

    test('app_settings and off_product_cache writes do not schedule', () {
      fakeAsync((async) {
        final t = setUpTrigger(async);
        final scheduler = t.container.read(autoBackupSchedulerProvider);

        t.db.appSettingsDao.setLastBackupAt(DateTime(2026, 8, 14));
        t.db.offProductCacheDao.upsert(
          OffProductCacheCompanion.insert(
            barcode: '123',
            name: 'Yogurt',
            fetchedAt: testNow,
          ),
          now: testNow,
        );
        async.flushMicrotasks();

        expect(scheduler.hasPendingWork, isFalse);
        async.elapse(const Duration(minutes: 30));
        expect(t.backups(), 0);
        t.container.dispose();
        t.db.close();
        async.flushMicrotasks();
      });
    });

    final writes = <String, Future<Object?> Function(AppDatabase db)>{
      'product_items': (db) => db.productItemsDao.insertItem(
        productFixture(id: 'p-w'),
        deviceId: 'test-device',
        now: testNow,
      ),
      'locations': (db) => db.locationsDao.updateLocation(
        'loc_pantry',
        const LocationsCompanion(name: Value('Larder')),
        deviceId: 'test-device',
        now: testNow,
      ),
      'categories': (db) => db.categoriesDao.updateCategory(
        'cat_dairy',
        const CategoriesCompanion(name: Value('Milk things')),
        deviceId: 'test-device',
        now: testNow,
      ),
      // The per-device threshold is written without a sync stamp (ADR-11,
      // C3), but it is still a change to the user's data: drift notifies
      // `status_rules` and a backup is scheduled, as before.
      'status_rules': (db) => db.statusRulesDao.updateExpiringThreshold(5),
    };

    writes.forEach((table, write) {
      test('a write to $table schedules exactly one backup', () {
        fakeAsync((async) {
          final t = setUpTrigger(async);
          write(t.db);
          async.flushMicrotasks();
          expect(
            t.container.read(autoBackupSchedulerProvider).hasPendingWork,
            isTrue,
          );

          async.elapse(const Duration(minutes: 30));
          expect(t.backups(), 1);
          t.container.dispose();
          t.db.close();
          async.flushMicrotasks();
        });
      });
    });
  });
}
