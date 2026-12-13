import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/core/result.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/db/seed/builtin_ids.dart';
import 'package:open_fridge_manager/data/sync/pantry_payload.dart';
import 'package:open_fridge_manager/data/sync/sync_engine.dart';
import 'package:open_fridge_manager/data/sync/sync_transport.dart';

import 'sync_test_support.dart';

/// The cycle of [SyncEngine] in isolation: when it uses the network, what it
/// refuses, what it never writes, and how it serializes (ADR-11, D3/D4).
void main() {
  late FakePantryStore store;
  late SimClock clock;
  late List<SimDevice> devices;

  setUp(() {
    store = FakePantryStore();
    clock = SimClock(DateTime(2026, 12, 1, 9));
    devices = [];
  });

  tearDown(() async {
    for (final device in devices) {
      await device.close();
    }
  });

  Future<SimDevice> device(String name) async {
    final created = await SimDevice.create(name, store: store, clock: clock);
    devices.add(created);
    return created;
  }

  void tick([Duration by = const Duration(minutes: 1)]) => clock.advance(by);

  Future<String> share(SimDevice owner, List<SimDevice> members) async {
    expect((await owner.engine.createPantry()).isSuccess, isTrue);
    final fileId = (await owner.engine.readMembership())!.fileId;
    for (final member in members) {
      expect(
        (await member.engine.join(fileId, mode: JoinMode.merge)).isSuccess,
        isTrue,
      );
    }
    return fileId;
  }

  SyncFailureReason? reasonOf(Result<Object?> result) =>
      result.failureOrNull?.cause as SyncFailureReason?;

  group('anti-loop (D4)', () {
    test('applying remote rows is not a local change', () async {
      final a = await device('dev-a');
      final b = await device('dev-b');
      final fileId = await share(a, [b]);
      tick();
      await a.addProduct('p1');
      await a.addProduct('p2');
      await a.sync();

      final before = await b.syncState();
      final report = await b.sync();
      expect(report.appliedRows, 2);
      expect(report.uploaded, isFalse);
      final after = await b.syncState();
      expect(after.localChangeSeq, before.localChangeSeq);
      expect(after.lastSyncedSeq, after.localChangeSeq);

      // The notification of the apply reaches the scheduler, which starts a
      // local-change cycle: it must stop before the network.
      final calls = b.transport.calls;
      final quiet = await b.sync(SyncTrigger.localChange);
      expect(quiet.usedNetwork, isFalse);
      expect(b.transport.calls, calls);
      expect(store.version(fileId), isNotEmpty);
    });

    test(
      'a remote check with nothing changed costs one metadata call',
      () async {
        final a = await device('dev-a');
        await share(a, []);
        final downloads = a.transport.downloads;
        final checks = a.transport.versionChecks;

        final report = await a.sync(SyncTrigger.remoteCheck);

        expect(report.usedNetwork, isTrue);
        expect(report.compared, isFalse);
        expect(a.transport.versionChecks, checks + 1);
        expect(a.transport.downloads, downloads);
      },
    );

    test('a local change triggers exactly one upload, then silence', () async {
      final a = await device('dev-a');
      final b = await device('dev-b');
      await share(a, [b]);
      tick();
      await a.addProduct('p');

      final first = await a.sync(SyncTrigger.localChange);
      expect(first.uploaded, isTrue);
      final second = await a.sync(SyncTrigger.localChange);
      expect(second.usedNetwork, isFalse);
    });

    test(
      'a complete cycle is forced once a day even without changes',
      () async {
        final a = await device('dev-a');
        await share(a, []);
        expect((await a.sync(SyncTrigger.remoteCheck)).compared, isFalse);

        tick(const Duration(hours: 25));

        expect((await a.sync(SyncTrigger.localChange)).compared, isTrue);
      },
    );

    test('rows are applied verbatim, metadata included', () async {
      final a = await device('dev-a');
      final b = await device('dev-b');
      await share(a, [b]);
      tick();
      await a.addProduct('p', quantity: 2.5);
      await a.renameProduct('p', 'renamed');
      await a.sync();
      await b.sync();

      final mine = (await a.db.productItemsDao.findById('p'))!;
      final theirs = (await b.db.productItemsDao.findById('p'))!;
      expect(theirs, mine);
      expect(theirs.sourceDeviceId, 'dev-a');
      expect(theirs.syncVersion, 2);
    });
  });

  group('the per-device threshold', () {
    test('is not shared, not compared and not overwritten', () async {
      final a = await device('dev-a');
      final b = await device('dev-b');
      final fileId = await share(a, [b]);

      await a.db.statusRulesDao.updateExpiringThreshold(7);
      await b.db.statusRulesDao.updateExpiringThreshold(1);

      // Not a local change: no network.
      expect((await a.sync(SyncTrigger.localChange)).usedNetwork, isFalse);
      await syncUntilQuiet([a, b]);

      final raw = jsonDecode(store.content(fileId)) as Map<String, Object?>;
      final rules = (raw['rows']! as Map<String, Object?>)['status_rules']!;
      for (final rule in rules as List<Object?>) {
        expect(
          (rule! as Map<String, Object?>).keys,
          isNot(contains('threshold_days')),
        );
      }
      expect(
        (await a.db.statusRulesDao.findByStatusKey('expiring'))!.thresholdDays,
        7,
      );
      expect(
        (await b.db.statusRulesDao.findByStatusKey('expiring'))!.thresholdDays,
        1,
      );
      await expectConverged([a, b]);
      await expectQuiet([a, b], fileId);
    });
  });

  group('a file that cannot be applied changes nothing (D3 step 4)', () {
    Future<(SimDevice, String)> member() async {
      final a = await device('dev-a');
      await a.addProduct('mine');
      final fileId = await share(a, []);
      tick();
      await a.renameProduct('mine', 'pending local edit');
      return (a, fileId);
    }

    Map<String, Object?> currentJson(String fileId) =>
        jsonDecode(store.content(fileId)) as Map<String, Object?>;

    test('a newer payloadVersion pauses the sync without writing', () async {
      final (a, fileId) = await member();
      final json = currentJson(fileId)
        ..['payloadVersion'] = kPantryPayloadVersion + 1
        ..['rows'] = {'something': 'new'};
      store.overwrite(fileId, jsonEncode(json));
      final version = store.version(fileId);

      final result = await a.engine.sync();

      expect(reasonOf(result), SyncFailureReason.payloadTooNew);
      expect(a.engine.status.failure, SyncFailureReason.payloadTooNew);
      expect(store.version(fileId), version, reason: 'never written');
      expect(await a.productNames(), ['pending local edit']);

      // The same version is not downloaded again on every cycle.
      final downloads = a.transport.downloads;
      expect(reasonOf(await a.engine.sync()), SyncFailureReason.payloadTooNew);
      expect(a.transport.downloads, downloads);
    });

    test('an invalid file is refused', () async {
      final (a, fileId) = await member();
      final json = currentJson(fileId);
      ((json['rows']! as Map<String, Object?>)['product_items']!
              as List<Object?>)
          .add(<String, Object?>{'id': 'broken'});
      store.overwrite(fileId, jsonEncode(json));
      final version = store.version(fileId);

      expect(reasonOf(await a.engine.sync()), SyncFailureReason.invalidFile);
      expect(store.version(fileId), version);
    });

    test('a file of another pantry is refused', () async {
      final (a, fileId) = await member();
      store.overwrite(
        fileId,
        jsonEncode(currentJson(fileId)..['pantryId'] = 'someone-else'),
      );

      expect(reasonOf(await a.engine.sync()), SyncFailureReason.wrongPantry);
    });

    test('a foreign key violation rolls the whole apply back', () async {
      final (a, fileId) = await member();
      final json = currentJson(fileId);
      final products =
          (json['rows']! as Map<String, Object?>)['product_items']!
              as List<Object?>;
      final valid = Map<String, Object?>.of(
        products.first! as Map<String, Object?>,
      );
      products
        ..add({
          ...valid,
          'id': 'valid-new',
          'updated_at': (valid['updated_at']! as int) + 3600,
        })
        ..add({
          ...valid,
          'id': 'dangling',
          'category_id': 'cat_nowhere',
          'updated_at': (valid['updated_at']! as int) + 3600,
        });
      store.overwrite(fileId, jsonEncode(json));
      final version = store.version(fileId);

      expect(reasonOf(await a.engine.sync()), SyncFailureReason.integrity);

      expect(await a.product('valid-new'), isNull, reason: 'rolled back');
      expect(await a.product('dangling'), isNull);
      expect(store.version(fileId), version);
      expect(
        await a.db.customSelect('PRAGMA foreign_key_check').get(),
        isEmpty,
      );
    });

    test('a revoked or deleted file pauses the sync, data intact', () async {
      final (a, fileId) = await member();

      store.revoke('dev-a', fileId);
      expect(reasonOf(await a.engine.sync()), SyncFailureReason.accessDenied);
      store.delete(fileId);
      final b = await device('dev-b');
      expect(
        reasonOf(await b.engine.previewJoin(fileId)),
        SyncFailureReason.notFound,
      );
      expect(await a.productNames(), ['pending local edit']);
    });
  });

  group('reading the file (D3 step 3)', () {
    test('a write landing during the download is not taken as read', () async {
      final a = await device('dev-a');
      final b = await device('dev-b');
      final fileId = await share(a, [b]);
      tick();
      await b.addProduct('late');
      // B uploads right after A's first download, and again right after
      // A's second one: A cannot know which version its content is, so it
      // must record the one before the last download, never the newest.
      String? read;
      a.transport.afterNextDownload = () async {
        await b.sync();
        read = store.version(fileId);
        a.transport.afterNextDownload = () async {
          await b.renameProduct('late', 'later');
          await b.sync();
        };
      };

      await a.sync();

      expect(await a.productNames(), ['late']);
      expect((await a.syncState()).lastSeenVersion, read);
      expect(store.version(fileId), isNot(read));
      // So even a cheap remote check reads the file again: nothing missed.
      final next = await a.sync(SyncTrigger.remoteCheck);
      expect(next.compared, isTrue);
      expect(await a.productNames(), ['later']);
    });
  });

  group('serialization', () {
    test('calls during a cycle share one follow-up cycle', () async {
      final a = await device('dev-a');
      await share(a, []);
      final checks = a.transport.versionChecks;

      final calls = [
        a.engine.sync(trigger: SyncTrigger.remoteCheck),
        a.engine.sync(trigger: SyncTrigger.remoteCheck),
        a.engine.sync(trigger: SyncTrigger.remoteCheck),
        a.engine.sync(trigger: SyncTrigger.remoteCheck),
      ];
      final results = await Future.wait(calls);

      expect(results.every((r) => r.isSuccess), isTrue);
      expect(a.transport.versionChecks - checks, 2);
    });

    test(
      'a suspended gate runs nothing and waits for the running cycle',
      () async {
        final a = await device('dev-a');
        await share(a, []);
        final release = Completer<void>();
        final running = a.gate.run(() => release.future);

        var suspended = false;
        final suspending = a.gate.suspend().then((_) => suspended = true);
        await pumpEventQueue();
        expect(suspended, isFalse, reason: 'waits for the operation in flight');
        release.complete();
        await running;
        await suspending;

        final calls = a.transport.calls;
        expect(reasonOf(await a.engine.sync()), SyncFailureReason.suspended);
        expect(a.transport.calls, calls);

        a.gate.resume();
        expect((await a.engine.sync()).isSuccess, isTrue);
      },
    );
  });

  group('membership', () {
    test('create and join refuse a device that is already a member', () async {
      final a = await device('dev-a');
      final fileId = await share(a, []);

      expect(
        reasonOf(await a.engine.createPantry()),
        SyncFailureReason.alreadyMember,
      );
      expect(
        reasonOf(await a.engine.join(fileId, mode: JoinMode.merge)),
        SyncFailureReason.alreadyMember,
      );
    });

    test('leaving keeps the data and stops the sync', () async {
      final a = await device('dev-a');
      await a.addProduct('kept');
      await share(a, []);

      expect((await a.engine.leave()).isSuccess, isTrue);

      expect(await a.engine.readMembership(), isNull);
      expect(await a.productNames(), ['kept']);
      expect(reasonOf(await a.engine.sync()), SyncFailureReason.notMember);
    });

    test(
      'a failed upload after joining leaves the merge for the next cycle',
      () async {
        final a = await device('dev-a');
        final fileId = await share(a, []);
        final b = await device('dev-b');
        await b.addProduct('from-b');
        b.transport.beforeNextUpload = () async {
          b.transport.failWith = SyncTransportFailure.network;
        };

        final joined = await b.engine.join(fileId, mode: JoinMode.merge);

        expect(joined.valueOrNull!.uploadPending, isTrue);
        expect((await b.engine.readMembership())!.fileId, fileId);
        b.transport.failWith = null;
        expect((await b.sync(SyncTrigger.localChange)).uploaded, isTrue);
        await a.sync();
        expect(await a.productNames(), ['from-b']);
      },
    );
  });

  group('tombstone purge (D3)', () {
    test('a non-member purges old tombstones in foreign-key order', () async {
      final a = await device('dev-a');
      final dao = a.db.categoriesDao;
      for (final id in ['cat_gone', 'cat_used']) {
        await dao.insertCategory(
          CategoriesCompanion(id: Value(id), name: Value(id)),
          deviceId: 'dev-a',
          now: a.now(),
        );
      }
      await a.db.locationsDao.insertLocation(
        const LocationsCompanion(id: Value('loc_gone'), name: Value('Gone')),
        deviceId: 'dev-a',
        now: a.now(),
      );
      await a.db.locationsDao.insertLocation(
        const LocationsCompanion(id: Value('loc_default'), name: Value('D')),
        deviceId: 'dev-a',
        now: a.now(),
      );
      // A deleted product in a deleted category and location: all three go.
      await a.addProduct('old', categoryId: 'cat_gone', locationId: 'loc_gone');
      // A live product keeps its deleted category.
      await a.addProduct('live', categoryId: 'cat_used');
      // A deleted location still suggested by a category is kept: purging it
      // would set the category's default to NULL without stamping it.
      await dao.updateCategory(
        BuiltInCategoryIds.snacks,
        const CategoriesCompanion(defaultLocationId: Value('loc_default')),
        deviceId: 'dev-a',
        now: a.now(),
      );
      await a.deleteProduct('old');
      for (final id in ['cat_gone', 'cat_used']) {
        await dao.softDelete(id, deviceId: 'dev-a', now: a.now());
      }
      for (final id in ['loc_gone', 'loc_default']) {
        await a.db.locationsDao.softDelete(id, deviceId: 'dev-a', now: a.now());
      }

      tick(const Duration(days: 91));
      final report = (await a.engine.purgeLocalTombstones()).valueOrNull!;

      expect(report.purgedRows, 3);
      final products = await a.db.productItemsDao.getAllIncludingDeleted();
      expect(products.map((p) => p.id), ['live']);
      final categories = (await a.db.categoriesDao.getAllIncludingDeleted())
          .map((c) => c.id);
      expect(categories, isNot(contains('cat_gone')));
      expect(categories, contains('cat_used'));
      final locations = (await a.db.locationsDao.getAllIncludingDeleted()).map(
        (l) => l.id,
      );
      expect(locations, isNot(contains('loc_gone')));
      expect(locations, contains('loc_default'));
      expect(
        (await a.db.categoriesDao.findById(BuiltInCategoryIds.snacks))!
            .defaultLocationId,
        'loc_default',
      );
    });

    test('young tombstones are kept', () async {
      final a = await device('dev-a');
      await a.addProduct('p');
      await a.deleteProduct('p');
      tick(const Duration(days: 89));

      expect(
        (await a.engine.purgeLocalTombstones()).valueOrNull!.purgedRows,
        0,
      );
    });
  });
}
