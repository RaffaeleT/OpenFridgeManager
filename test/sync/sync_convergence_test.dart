import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/db/seed/builtin_ids.dart';
import 'package:open_fridge_manager/data/db/seed/builtin_taxonomies.dart';
import 'package:open_fridge_manager/data/db/tables/sync_state.dart';
import 'package:open_fridge_manager/data/sync/sync_engine.dart';
import 'package:open_fridge_manager/data/sync/sync_schema.dart';
import 'package:path/path.dart' as p;

import '../backup/backup_test_support.dart' show createTempDir;
import 'sync_test_support.dart';

/// Convergence of two or three simulated devices sharing one pantry file
/// through a transport that overwrites (ADR-11, D3–D7).
///
/// Every scenario ends with the two checks the plan asks for: the final state
/// is the same on every device ([expectConverged]) and, once converged, no
/// device uploads again whatever starts its cycles ([expectQuiet]).
void main() {
  late FakePantryStore store;
  late SimClock clock;
  late List<SimDevice> devices;
  Directory? dir;

  setUp(() {
    store = FakePantryStore();
    clock = SimClock(DateTime(2026, 12, 1, 9));
    devices = [];
  });

  tearDown(() async {
    for (final device in devices) {
      await device.close();
    }
    // After the databases are closed: Windows refuses to delete open files.
    dir?.deleteSync(recursive: true);
    dir = null;
  });

  Future<SimDevice> device(String name, {Duration skew = Duration.zero}) async {
    final created = await SimDevice.create(
      name,
      store: store,
      clock: clock,
      skew: skew,
    );
    devices.add(created);
    return created;
  }

  void tick([Duration by = const Duration(minutes: 1)]) => clock.advance(by);

  /// [owner] creates the pantry; each of [members], holding only untouched
  /// built-ins, joins it without being asked to choose (D6).
  Future<String> share(SimDevice owner, List<SimDevice> members) async {
    final created = await owner.engine.createPantry();
    expect(created.isSuccess, isTrue, reason: '${created.failureOrNull}');
    final fileId = (await owner.engine.readMembership())!.fileId;
    for (final member in members) {
      final preview = await member.engine.previewJoin(fileId);
      expect(preview.valueOrNull!.requiresChoice, isFalse);
      final joined = await member.engine.join(fileId, mode: JoinMode.merge);
      expect(joined.isSuccess, isTrue, reason: '${joined.failureOrNull}');
    }
    return fileId;
  }

  test('concurrent edits of one row: the later edit wins everywhere', () async {
    final a = await device('dev-a');
    final b = await device('dev-b');
    await a.addProduct('p', name: 'Milk');
    final fileId = await share(a, [b]);
    expect(await b.productNames(), ['Milk']);

    tick();
    await a.renameProduct('p', 'Milk A');
    tick();
    await b.renameProduct('p', 'Milk B');

    await syncUntilQuiet([a, b]);

    expect(await a.productNames(), ['Milk B']);
    expect(await b.productNames(), ['Milk B']);
    await expectConverged([a, b]);
    await expectQuiet([a, b], fileId);
  });

  test(
    'a clock one hour ahead wins concurrent conflicts, not causal ones',
    () async {
      final a = await device('dev-a');
      final b = await device('dev-b', skew: const Duration(hours: 1));
      await a.addProduct('p', name: 'Bread');
      final fileId = await share(a, [b]);

      // Concurrent: B edits first in real time, A ten minutes later, neither
      // having seen the other's edit. B's clock stamps it an hour ahead.
      tick();
      await b.renameProduct('p', 'Bread B');
      tick(const Duration(minutes: 10));
      await a.renameProduct('p', 'Bread A');
      await syncUntilQuiet([a, b]);
      expect(await a.productNames(), ['Bread B']);
      await expectConverged([a, b]);

      // Causal: A edits the version it received "from the future". The
      // monotonic stamp puts the edit after it, so the next sync does not undo
      // it, whatever A's clock says.
      tick();
      await a.renameProduct('p', 'Bread A again');
      final fromTheFuture = (await b.product('p'))!.updatedAt;
      expect((await a.product('p'))!.updatedAt.isAfter(fromTheFuture), isTrue);
      await syncUntilQuiet([a, b]);

      expect(await a.productNames(), ['Bread A again']);
      expect(await b.productNames(), ['Bread A again']);
      await expectConverged([a, b]);
      await expectQuiet([a, b], fileId);
    },
  );

  test('delete against modify: the later action wins', () async {
    final a = await device('dev-a');
    final b = await device('dev-b');
    await a.addProduct('p1');
    await a.addProduct('p2');
    final fileId = await share(a, [b]);

    // p1: deleted, then modified later elsewhere -> back alive, modified.
    tick();
    await a.deleteProduct('p1');
    tick();
    await b.renameProduct('p1', 'p1 kept by B');
    // p2: modified, then deleted later elsewhere -> deleted.
    tick();
    await b.renameProduct('p2', 'p2 edited by B');
    tick();
    await a.deleteProduct('p2');

    await syncUntilQuiet([a, b]);

    expect(await a.productNames(), ['p1 kept by B']);
    expect(await b.productNames(), ['p1 kept by B']);
    expect(await b.product('p2'), isNull);
    await expectConverged([a, b]);
    await expectQuiet([a, b], fileId);
  });

  test('delete a category against add a product in it', () async {
    final a = await device('dev-a');
    final b = await device('dev-b');
    await a.db.categoriesDao.insertCategory(
      const CategoriesCompanion(id: Value('cat_snack'), name: Value('Snack')),
      deviceId: 'dev-a',
      now: a.now(),
    );
    final fileId = await share(a, [b]);
    expect(await b.db.categoriesDao.findById('cat_snack'), isNotNull);

    tick();
    expect(
      await a.db.categoriesDao.softDelete(
        'cat_snack',
        deviceId: 'dev-a',
        now: a.now(),
      ),
      isTrue,
    );
    tick();
    await b.addProduct('chips', categoryId: 'cat_snack');

    await syncUntilQuiet([a, b]);

    // A live product in a deleted category: the merge does not repair (D3),
    // and the foreign key holds because a soft delete keeps the row.
    for (final d in [a, b]) {
      expect(await d.productNames(), ['chips'], reason: d.name);
      expect(await d.db.categoriesDao.findById('cat_snack'), isNull);
      expect(
        await d.db.customSelect('PRAGMA foreign_key_check').get(),
        isEmpty,
      );
    }
    await expectConverged([a, b]);

    // A device that never had the category joins: the tombstone is
    // materialized because the product it receives references it.
    final z = await device('dev-z');
    final preview = await z.engine.previewJoin(fileId);
    expect(preview.valueOrNull!.requiresChoice, isFalse);
    final joined = await z.engine.join(fileId, mode: JoinMode.merge);
    expect(joined.valueOrNull!.uploaded, isFalse);
    expect(await z.productNames(), ['chips']);
    final categories = await z.db.categoriesDao.getAllIncludingDeleted();
    final snack = categories.singleWhere((c) => c.id == 'cat_snack');
    expect(snack.deletedAt, isNotNull);
    expect(await z.db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);

    await expectConverged([a, b, z]);
    await expectQuiet([a, b, z], fileId);
  });

  test('concurrent uploads: the overwritten writer publishes again', () async {
    final a = await device('dev-a');
    final b = await device('dev-b');
    final fileId = await share(a, [b]);

    tick();
    await a.addProduct('from-a');
    await b.addProduct('from-b');
    // B runs a whole cycle while A, having already downloaded, is about to
    // upload: both read the same version, B writes first, A overwrites it.
    a.transport.beforeNextUpload = () async {
      expect((await b.sync()).uploaded, isTrue);
    };
    expect((await a.sync()).uploaded, isTrue);

    final afterRace = store.payload(fileId).rowsById('product_items');
    expect(afterRace.keys, contains('from-a'));
    expect(
      afterRace.keys,
      isNot(contains('from-b')),
      reason: 'the race must really have lost B\'s row from the file',
    );

    // What left the file is still in B's database; B's next cycle (the
    // 60-second verification in the app) sees the file not dominating it.
    await syncUntilQuiet([b, a]);

    expect(await a.productNames(), ['from-a', 'from-b']);
    expect(await b.productNames(), ['from-a', 'from-b']);
    await expectConverged([a, b]);
    await expectQuiet([a, b], fileId);
  });

  test(
    'a device back after more than 90 days learns deletions from stubs',
    () async {
      final a = await device('dev-a');
      final b = await device('dev-b');
      final c = await device('dev-c');
      await a.addProduct('p1');
      await a.addProduct('p2');
      final fileId = await share(a, [b, c]);

      // C goes offline. A deletes p1; C, offline, edits p2.
      tick();
      await a.deleteProduct('p1');
      tick();
      await c.renameProduct('p2', 'p2 edited offline');
      await syncUntilQuiet([a, b]);

      // Past the retention, the next write turns the tombstone into a stub,
      // and the members that see it reflected purge it locally.
      tick(const Duration(days: 100));
      await a.addProduct('p3');
      await syncUntilQuiet([a, b]);
      final p1InFile = store.payload(fileId).rowsById('product_items')['p1']!;
      expect(isStub(p1InFile), isTrue);
      for (final d in [a, b]) {
        final ids = (await d.db.productItemsDao.getAllIncludingDeleted()).map(
          (r) => r.id,
        );
        expect(ids, isNot(contains('p1')), reason: '${d.name} purged p1');
      }

      // C comes back, a hundred days later, with p1 still alive.
      await syncUntilQuiet([c, a, b]);

      for (final d in [a, b, c]) {
        expect(await d.productNames(), [
          'p2 edited offline',
          'p3',
        ], reason: d.name);
      }
      expect(await c.product('p1'), isNull);
      expect(
        isStub(store.payload(fileId).rowsById('product_items')['p1']!),
        isTrue,
        reason: 'the stub stays in the file forever',
      );
      await expectConverged([a, b, c]);
      await expectQuiet([a, b, c], fileId);
    },
  );

  group('restore on a member (D7)', () {
    setUp(() => dir = createTempDir('sync-restore'));

    test(
      'restored rows lose to newer versions; nothing is republished',
      () async {
        final a = await device('dev-a');
        final b = await device('dev-b');
        await a.addProduct('p', name: 'v1');
        final fileId = await share(a, [b]);
        final snapshot = p.join(dir!.path, 'a.sqlite');
        await a.snapshotTo(snapshot);

        tick();
        await b.renameProduct('p', 'v2');
        await syncUntilQuiet([a, b]);
        final idBefore = await a.deviceId();

        tick();
        await a.restoreFrom(snapshot);

        expect(await a.productNames(), ['v1']);
        expect(await a.deviceId(), isNot(idBefore));
        final state = await a.syncState();
        expect(
          state.pantryFileId,
          fileId,
          reason: 'membership is the device\'s',
        );
        expect(state.lastSeenVersion, isNull);
        expect(state.lastSyncedSeq, SyncState.neverSynced);

        // Even a local-change trigger runs a complete cycle: the cursors say
        // "never synced". The restored version loses and is not uploaded.
        final report = await a.sync(SyncTrigger.localChange);
        expect(report.compared, isTrue);
        expect(report.uploaded, isFalse);
        expect(report.appliedRows, 1);
        expect(await a.productNames(), ['v2']);

        await expectConverged([a, b]);
        await expectQuiet([a, b], fileId);
      },
    );

    test(
      'rows the pantry never saw are shared with their own metadata',
      () async {
        final a = await device('dev-a');
        final b = await device('dev-b');
        await a.addProduct('personal');
        final personalAt = (await a.product('personal'))!.updatedAt;
        final snapshot = p.join(dir!.path, 'a-before-joining.sqlite');
        await a.snapshotTo(snapshot);

        tick();
        await b.addProduct('shared');
        final created = await b.engine.createPantry();
        expect(created.isSuccess, isTrue);
        final fileId = (await b.engine.readMembership())!.fileId;
        final preview = await a.engine.previewJoin(fileId);
        expect(preview.valueOrNull!.requiresChoice, isTrue);
        expect(
          (await a.engine.join(fileId, mode: JoinMode.replace)).isSuccess,
          isTrue,
        );
        expect(await a.productNames(), ['shared']);

        tick();
        await a.restoreFrom(snapshot);
        final report = await a.sync();
        expect(report.uploaded, isTrue);

        final published = store.payload(fileId).rowsById('product_items');
        expect(
          published['personal']!['source_device_id'],
          'dev-a',
          reason: 'uploaded with its original metadata, not as a new change',
        );
        expect(
          published['personal']!['updated_at'],
          personalAt.millisecondsSinceEpoch ~/ 1000,
        );

        await syncUntilQuiet([a, b]);
        expect(await b.productNames(), ['personal', 'shared']);
        await expectConverged([a, b]);
        await expectQuiet([a, b], fileId);

        // The new incarnation's own edits are local changes again.
        final before = (await a.syncState()).localChangeSeq;
        await a.renameProduct('personal', 'personal, renamed');
        expect((await a.syncState()).localChangeSeq, greaterThan(before));
      },
    );
  });

  group('joining a pantry with local data (D6)', () {
    test('Unisci: the joiner\'s rows become everyone\'s', () async {
      final a = await device('dev-a');
      final b = await device('dev-b');
      await a.addProduct('from-a');
      final created = await a.engine.createPantry();
      expect(created.isSuccess, isTrue);
      final fileId = (await a.engine.readMembership())!.fileId;

      tick();
      await b.addProduct('from-b');
      await b.db.locationsDao.updateLocation(
        BuiltInLocationIds.cellar,
        const LocationsCompanion(name: Value('Garage')),
        deviceId: 'dev-b',
        now: b.now(),
      );

      final preview = (await b.engine.previewJoin(fileId)).valueOrNull!;
      expect(preview.requiresChoice, isTrue);
      expect(preview.localProducts, 1);
      expect(preview.remoteProducts, 1);
      expect(preview.localModifiedBuiltIns, 1);

      final joined = (await b.engine.join(
        fileId,
        mode: JoinMode.merge,
      )).valueOrNull!;
      expect(joined.appliedRows, 1);
      expect(joined.uploaded, isTrue);

      await syncUntilQuiet([a, b]);
      expect(await a.productNames(), ['from-a', 'from-b']);
      expect(
        (await a.db.locationsDao.findById(BuiltInLocationIds.cellar))!.name,
        'Garage',
      );
      await expectConverged([a, b]);
      await expectQuiet([a, b], fileId);
    });

    test(
      'Sostituisci: the local inventory is replaced, the threshold stays',
      () async {
        final a = await device('dev-a');
        final c = await device('dev-c');
        await a.addProduct('from-a');
        await a.db.statusRulesDao.updateExpiringThreshold(2);
        final created = await a.engine.createPantry();
        expect(created.isSuccess, isTrue);
        final fileId = (await a.engine.readMembership())!.fileId;

        tick();
        await c.addProduct('from-c');
        await c.db.statusRulesDao.updateExpiringThreshold(9);

        final joined = (await c.engine.join(
          fileId,
          mode: JoinMode.replace,
        )).valueOrNull!;
        expect(joined.uploaded, isFalse);
        expect(joined.deletedRows, greaterThan(0));

        expect(await c.productNames(), ['from-a']);
        expect(
          (await c.db.productItemsDao.getAllIncludingDeleted()).map(
            (r) => r.id,
          ),
          ['from-a'],
          reason: 'replaced physically: no tombstone to propagate',
        );
        expect(
          (await c.db.statusRulesDao.findByStatusKey('expiring'))!
              .thresholdDays,
          9,
        );

        await syncUntilQuiet([a, c]);
        expect(await a.productNames(), ['from-a']);
        expect(
          (await a.db.statusRulesDao.findByStatusKey('expiring'))!
              .thresholdDays,
          2,
        );
        await expectConverged([a, c]);
        await expectQuiet([a, c], fileId);
      },
    );
  });

  group('built-in rows (D5)', () {
    Future<void> renameCellar(SimDevice d) async {
      expect(
        await d.db.locationsDao.updateLocation(
          BuiltInLocationIds.cellar,
          const LocationsCompanion(name: Value('Garage')),
          deviceId: await d.deviceId(),
          now: d.now(),
        ),
        isTrue,
      );
    }

    Future<String> cellarName(SimDevice d) async =>
        (await d.db.locationsDao.findById(BuiltInLocationIds.cellar))!.name;

    test('a rename beats an untouched seed installed later (joiner)', () async {
      final a = await device('dev-a');
      tick(const Duration(days: 1));
      await renameCellar(a);
      final fileId = await share(a, []);

      tick(const Duration(days: 30));
      final b = await device('dev-b'); // installed a month after the rename
      final preview = await b.engine.previewJoin(fileId);
      expect(preview.valueOrNull!.requiresChoice, isFalse);
      final joined = await b.engine.join(fileId, mode: JoinMode.merge);
      expect(joined.valueOrNull!.uploaded, isFalse);

      expect(await cellarName(b), 'Garage');
      await expectConverged([a, b]);
      await expectQuiet([a, b], fileId);
    });

    test('a rename beats an untouched seed installed later (owner)', () async {
      final a = await device('dev-a');
      tick(const Duration(days: 1));
      await renameCellar(a);

      tick(const Duration(days: 30));
      final b = await device('dev-b');
      final fileId = await share(b, []);
      final joined = await a.engine.join(fileId, mode: JoinMode.merge);
      expect(joined.valueOrNull!.uploaded, isTrue);
      await syncUntilQuiet([a, b]);

      expect(await cellarName(b), 'Garage');
      // Two untouched seeds, a month apart, are identical byte for byte.
      final fridges = [
        for (final d in [a, b])
          (await sharedView(d.db))['locations']![BuiltInLocationIds.fridge],
      ];
      expect(fridges.first, fridges.last);
      expect(fridges.first!['updated_at'], kBuiltInRevision);
      expect(fridges.first!['source_device_id'], kBuiltInSourceDeviceId);
      await expectConverged([a, b]);
      await expectQuiet([a, b], fileId);
    });
  });
}
