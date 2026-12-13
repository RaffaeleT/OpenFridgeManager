/// The scheduler with the real providers, database and engine: what it costs
/// a device that is not in a pantry, the restore pause, and the absence of a
/// loop with the automatic backup (ADR-11, D4).
library;

import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:open_fridge_manager/data/backup/auto_backup_provider.dart';
import 'package:open_fridge_manager/data/backup/backup_providers.dart';
import 'package:open_fridge_manager/data/backup/backup_scheduler.dart';
import 'package:open_fridge_manager/data/db/database_providers.dart';
import 'package:open_fridge_manager/data/google/google_auth_providers.dart';
import 'package:open_fridge_manager/data/google/google_auth_service.dart';
import 'package:open_fridge_manager/data/sync/sync_engine.dart';
import 'package:open_fridge_manager/data/sync/sync_providers.dart';
import 'package:open_fridge_manager/data/sync/sync_scheduler.dart';
import 'package:open_fridge_manager/data/sync/sync_scheduler_provider.dart';

import '../google/fake_google_auth_service.dart';
import 'sync_test_support.dart';

const _debounce = SyncScheduler.defaultDebounce;
const _backupDebounce = BackupScheduler.defaultDebounce;

/// Lets the chains of database and transport futures complete.
void _settle(FakeAsync async) => async.elapse(Duration.zero);

/// A [SimDevice] whose database the providers of [container] use.
Future<SimDevice> _device(String name, FakePantryStore store, SimClock clock) =>
    SimDevice.create(name, store: store, clock: clock);

void main() {
  test('not in a pantry: no Google call of any kind', () {
    fakeAsync((async) {
      final auth = FakeGoogleAuthService(
        account: const GoogleAccount(id: '1', email: 'me@example.com'),
      )..connect();
      var requests = 0;
      late SimDevice device;
      _device(
        'a',
        FakePantryStore(),
        SimClock(DateTime.now()),
      ).then((value) => device = value);
      _settle(async);
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWith((ref) => device.db),
          googleAuthServiceProvider.overrideWithValue(auth),
          driveHttpClientFactoryProvider.overrideWithValue(
            () => MockClient((_) async {
              requests++;
              return http.Response('', 500);
            }),
          ),
        ],
      );
      final scheduler = container.read(syncSchedulerProvider);
      container.read(syncChangeListenerProvider);
      scheduler.start();
      _settle(async);

      device.addProduct('p1');
      _settle(async);
      async.elapse(const Duration(hours: 1));
      scheduler.enterBackground();
      scheduler.enterForeground();
      _settle(async);
      async.elapse(const Duration(days: 2));

      expect(requests, 0);
      expect(auth.silentScopes, isEmpty);
      // Only the connect() of the setup above.
      expect(auth.connectCalls, 1);
      expect(async.pendingTimers, isEmpty);
      container.dispose();
      device.close();
      _settle(async);
    });
  });

  group('member', () {
    /// A member device wired to the providers, with the automatic backup's
    /// real trigger and a counting backup that records `lastBackupAt` as the
    /// real one does.
    void run(
      void Function(
        FakeAsync async,
        SimDevice a,
        SimDevice b,
        ProviderContainer container,
        int Function() backups,
      )
      body,
    ) {
      fakeAsync((async) {
        final store = FakePantryStore();
        final clock = SimClock(DateTime.now());
        late SimDevice a;
        late SimDevice b;
        Future<void> setUpDevices() async {
          a = await _device('a', store, clock);
          await a.engine.createPantry();
          b = await _device('b', store, clock);
          await b.engine.join(
            (await a.engine.readMembership())!.fileId,
            mode: JoinMode.merge,
          );
          await a.sync();
        }

        setUpDevices();
        _settle(async);

        var backups = 0;
        final container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWith((ref) => a.db),
            syncTransportProvider.overrideWithValue(a.transport),
            autoBackupSchedulerProvider.overrideWith((ref) {
              final scheduler = BackupScheduler(
                onBackup: () async {
                  backups++;
                  await a.db.appSettingsDao.setLastBackupAt(DateTime.now());
                },
              );
              ref.onDispose(scheduler.dispose);
              return scheduler;
            }),
          ],
        );
        container.read(autoBackupTriggerProvider);
        container.read(syncChangeListenerProvider);
        container.read(syncSchedulerProvider).start();
        _settle(async);
        async.elapse(const Duration(seconds: 1));

        body(async, a, b, container, () => backups);

        container.dispose();
        a.close();
        b.close();
        _settle(async);
      });
    }

    test('a local change: one upload, one verification, one backup, and no '
        'loop', () {
      run((async, a, b, container, backups) {
        final uploads = a.transport.uploadCount;
        a.addProduct('p1');
        _settle(async);
        async.elapse(_debounce);
        expect(a.transport.uploadCount, uploads + 1);

        async.elapse(const Duration(minutes: 30));
        expect(a.transport.uploadCount, uploads + 1);
        expect(backups(), 1);
      });
    });

    test('a remote change applied by the sync schedules one backup, which '
        'does not restart the sync, and nothing is uploaded back', () {
      run((async, a, b, container, backups) {
        b.addProduct('from-b');
        _settle(async);
        b.sync();
        _settle(async);
        final uploads = a.store.uploads.length;

        async.elapse(SyncScheduler.defaultInterval);
        _settle(async);
        String? name;
        a.product('from-b').then((p) => name = p?.name);
        _settle(async);
        expect(name, 'from-b');

        // The apply notified the tables: the cycle it scheduled stops at the
        // change counter, without a single call.
        final calls = a.transport.calls;
        async.elapse(_debounce);
        expect(a.transport.calls, calls);

        // The backup of the applied data, and nothing from its
        // `setLastBackupAt`.
        async.elapse(_backupDebounce);
        expect(backups(), 1);
        expect(a.transport.calls, calls);

        async.elapse(const Duration(minutes: 30));
        expect(backups(), 1);
        expect(a.store.uploads.length, uploads);
      });
    });

    test('nothing syncs while a restore holds the gate; it resumes after', () {
      run((async, a, b, container, backups) {
        final gate = container.read(syncGateProvider);
        gate.suspend();
        _settle(async);
        final calls = a.transport.calls;

        a.addProduct('p1');
        _settle(async);
        async.elapse(const Duration(minutes: 20));
        expect(a.transport.calls, calls);

        gate.resume();
        final uploads = a.transport.uploadCount;
        async.elapse(_debounce);
        _settle(async);
        expect(a.transport.uploadCount, uploads + 1);
      });
    });
  });
}
