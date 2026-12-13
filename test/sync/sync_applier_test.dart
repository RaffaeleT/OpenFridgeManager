import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/db/seed/builtin_ids.dart';
import 'package:open_fridge_manager/data/db/seed/builtin_taxonomies.dart';
import 'package:open_fridge_manager/data/sync/sync_applier.dart';
import 'package:open_fridge_manager/data/sync/sync_schema.dart';

import 'sync_rows.dart';

/// The applier and the pure functions of the sync layer (ADR-11, D3, D4.1).
void main() {
  late AppDatabase db;
  late SyncApplier applier;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await db.appSettingsDao.ensureSettings();
    await db.customStatement("UPDATE app_settings SET device_id = 'dev-local'");
    applier = SyncApplier(db);
  });

  tearDown(() => db.close());

  Future<SyncRow?> localRow(String table, String id) async =>
      (await applier.readLocalRows())[table]![id];

  Future<int> changeSeq() async =>
      (await db.syncStateDao.read()).localChangeSeq;

  group('the sync schema matches the database', () {
    for (final spec in syncTables) {
      test(spec.name, () async {
        final table = db.allTables.firstWhere(
          (t) => t.actualTableName == spec.name,
        );
        final columns = {for (final c in table.$columns) c.name: c};

        expect(columns.keys.toSet(), {
          ...spec.payloadColumnNames,
          ...spec.deviceLocalColumns,
        }, reason: 'a column is neither shared nor declared per device');
        for (final column in spec.payloadColumns) {
          final drift = columns[column.name]!;
          expect(drift.$nullable, column.nullable, reason: column.name);
          expect(drift.type, switch (column.type) {
            SyncColumnType.text => DriftSqlType.string,
            SyncColumnType.integer => DriftSqlType.int,
            SyncColumnType.real => DriftSqlType.double,
            SyncColumnType.boolean => DriftSqlType.bool,
            SyncColumnType.dateTime => DriftSqlType.dateTime,
          }, reason: column.name);
          if (column.type != SyncColumnType.text) {
            continue;
          }
          bool accepts(String value) => drift
              .isAcceptableOrUnknown(
                Variable<String>(value),
                VerificationMeta(column.name),
              )
              .success;
          final max = column.maxLength;
          if (max != null) {
            expect(accepts('x' * max), isTrue, reason: column.name);
            expect(accepts('x' * (max + 1)), isFalse, reason: column.name);
          }
          expect(accepts(''), column.minLength == null, reason: column.name);
        }

        final keys = await db
            .customSelect('PRAGMA foreign_key_list(${spec.name})')
            .get();
        expect(
          {for (final k in keys) '${k.data['from']}->${k.data['table']}'},
          {for (final r in spec.references) '${r.column}->${r.table}'},
        );
      });
    }
  });

  group('last-writer-wins order', () {
    SyncRowKey key(SyncRow row) => SyncRowKey.of(productItemsSpec, row);

    test('the later updated_at wins, whatever the sync_version', () {
      final older = productRow('p', updatedAt: 100, syncVersion: 9);
      final newer = productRow('p', updatedAt: 101, source: 'a');

      expect(key(newer) > key(older), isTrue);
      expect(key(older) > key(newer), isFalse);
    });

    test('in the same second the higher device id wins', () {
      final a = productRow('p', updatedAt: 100, source: 'dev-a', name: 'Z');
      final b = productRow('p', updatedAt: 100, source: 'dev-b', name: 'A');

      expect(key(b) > key(a), isTrue);
    });

    test('same second and device: the content decides, consistently', () {
      final x = productRow('p', updatedAt: 100, name: 'X');
      final y = productRow('p', updatedAt: 100, name: 'Y');

      expect(key(x) == key(y), isFalse);
      expect(key(x) > key(y), isNot(key(y) > key(x)));
    });

    test('the sync_version alone does not make a different version', () {
      final a = productRow('p', syncVersion: 1);
      final b = productRow('p', syncVersion: 7);

      expect(key(a), key(b));
    });

    test('a stub has the key of the tombstone it came from', () {
      final tombstone = productRow('p', deletedAt: 100, updatedAt: 100);

      expect(key(stubOf(tombstone)), key(tombstone));
      expect(isStub(stubOf(tombstone)), isTrue);
      expect(isStub(tombstone), isFalse);
    });

    test('device-local columns never reach the comparison', () {
      final row = payloadRowFrom(statusRulesSpec, {
        'id': 'status_x',
        'status_key': 'x',
        'name': 'X',
        'threshold_days': 9,
        'is_built_in': 0,
        'sort_order': 0,
        'updated_at': 1,
        'deleted_at': null,
        'sync_version': 1,
        'source_device_id': 'd',
      });

      expect(row.keys, isNot(contains('threshold_days')));
    });
  });

  group('compactForUpload', () {
    const cutoffSeconds = 1000;
    final cutoff = DateTime.fromMillisecondsSinceEpoch(cutoffSeconds * 1000);

    test('stubs old unreferenced tombstones, children first', () {
      final rows = {
        'locations': [
          locationRow('loc-old', deletedAt: 10, updatedAt: 10),
          locationRow('loc-chain', deletedAt: 10, updatedAt: 10),
        ],
        'categories': [
          categoryRow(
            'cat-ref',
            deletedAt: 10,
            updatedAt: 10,
            defaultLocationId: 'loc-chain',
          ),
          categoryRow('cat-dead-ref', deletedAt: 10, updatedAt: 10),
        ],
        'product_items': [
          productRow('live', categoryId: 'cat-ref'),
          productRow(
            'old-dead',
            categoryId: 'cat-dead-ref',
            locationId: 'loc-old',
            deletedAt: 10,
            updatedAt: 10,
          ),
          productRow('young-dead', deletedAt: 2000, updatedAt: 2000),
          stubOf(productRow('stub', deletedAt: 5, updatedAt: 5)),
        ],
      };

      final compacted = compactForUpload(rows, cutoff: cutoff);
      Map<String, SyncRow> byId(String table) => {
        for (final r in compacted[table]!) r['id']! as String: r,
      };

      final products = byId('product_items');
      expect(isStub(products['old-dead']!), isTrue);
      expect(isStub(products['young-dead']!), isFalse);
      expect(isStub(products['stub']!), isTrue);
      expect(products['live'], rows['product_items']!.first);
      final categories = byId('categories');
      expect(
        isStub(categories['cat-ref']!),
        isFalse,
        reason: 'a live product needs it to be materializable',
      );
      expect(
        isStub(categories['cat-dead-ref']!),
        isTrue,
        reason: 'only a product that became a stub referenced it',
      );
      final locations = byId('locations');
      expect(
        isStub(locations['loc-chain']!),
        isFalse,
        reason: 'referenced by a category kept in full',
      );
      expect(isStub(locations['loc-old']!), isTrue);
    });
  });

  group('merge', () {
    test('writes a dominating row verbatim, without a local change', () async {
      final seq = await changeSeq();
      final remote = productRow('p', updatedAt: 1765000123, syncVersion: 4);

      final result = await applier.merge(
        payloadOf({
          'product_items': [remote],
        }),
      );

      expect(await localRow('product_items', 'p'), remote);
      expect(result.writtenRows['product_items'], 1);
      expect(result.writtenIds['product_items'], {'p'});
      expect(result.changedTables, {'product_items'});
      expect(await changeSeq(), seq);
      expect(result.localChangeSeq, seq);
      expect(result.deviceId, 'dev-local');
    });

    test(
      'an equal key is not written; an older one asks for an upload',
      () async {
        final current = productRow('p', updatedAt: 2000);
        await applier.merge(
          payloadOf({
            'product_items': [current],
          }),
        );

        final same = await applier.merge(
          payloadOf({
            'product_items': [
              {...current, 'sync_version': 99},
            ],
          }),
        );
        expect(same.writtenRows['product_items'], 0);

        final older = await applier.merge(
          payloadOf({
            'product_items': [productRow('p', updatedAt: 1999, name: 'Old')],
          }),
        );
        expect(older.writtenRows['product_items'], 0);
        expect(older.needsUpload, isTrue);
        expect(await localRow('product_items', 'p'), current);
      },
    );

    test('a tombstone or stub of an unknown row is not materialized', () async {
      final result = await applier.merge(
        payloadOf({
          'product_items': [
            productRow('dead', deletedAt: 1765000000),
            stubOf(productRow('stub', deletedAt: 1700000000)),
          ],
        }),
      );

      expect(result.writtenRows['product_items'], 0);
      expect(await localRow('product_items', 'dead'), isNull);
      expect(await localRow('product_items', 'stub'), isNull);
    });

    test('a referenced tombstone is materialized, parents included', () async {
      // "A deletes the category, B adds a product in it" seen by a third
      // device that never had either.
      await applier.merge(
        payloadOf({
          'locations': [locationRow('loc-x', deletedAt: 1765000000)],
          'categories': [
            categoryRow(
              'cat-x',
              deletedAt: 1765000000,
              defaultLocationId: 'loc-x',
            ),
          ],
          'product_items': [productRow('p', categoryId: 'cat-x')],
        }),
      );

      expect(await localRow('product_items', 'p'), isNotNull);
      expect(isTombstone((await localRow('categories', 'cat-x'))!), isTrue);
      expect(isTombstone((await localRow('locations', 'loc-x'))!), isTrue);
      expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    });

    test(
      'a stub deletes the live row it dominates, keeping its payload',
      () async {
        await applier.merge(
          payloadOf({
            'product_items': [productRow('p', name: 'Milk', updatedAt: 1000)],
          }),
        );
        final stub = stubOf(
          productRow('p', updatedAt: 2000, deletedAt: 2000, source: 'dev-x'),
        );

        await applier.merge(
          payloadOf({
            'product_items': [stub],
          }),
        );

        final row = (await localRow('product_items', 'p'))!;
        expect(stubOf(row), stub);
        expect(row['name'], 'Milk');
      },
    );

    test('updating a location never clears a category default', () async {
      await applier.merge(
        payloadOf({
          'locations': [locationRow('loc-a', name: 'A', updatedAt: 1000)],
          'categories': [categoryRow('cat-a', defaultLocationId: 'loc-a')],
        }),
      );

      await applier.merge(
        payloadOf({
          'locations': [locationRow('loc-a', name: 'A2', updatedAt: 2000)],
        }),
      );

      expect((await localRow('locations', 'loc-a'))!['name'], 'A2');
      expect(
        (await localRow('categories', 'cat-a'))!['default_location_id'],
        'loc-a',
        reason: 'INSERT OR REPLACE would have fired ON DELETE SET NULL',
      );
    });

    test('a foreign key violation rolls everything back', () async {
      final applying = applier.merge(
        payloadOf({
          'locations': [locationRow('loc-new')],
          'product_items': [productRow('p', categoryId: 'cat-missing')],
        }),
      );

      await expectLater(applying, throwsA(isA<SyncIntegrityException>()));
      expect(await localRow('locations', 'loc-new'), isNull);
      expect(await localRow('product_items', 'p'), isNull);
    });

    test(
      'a received status rule keeps or defaults the local threshold',
      () async {
        await db.statusRulesDao.updateExpiringThreshold(9);
        final local = (await localRow(
          'status_rules',
          BuiltInStatusRuleIds.expiring,
        ))!;

        await applier.merge(
          payloadOf({
            'status_rules': [
              {
                ...local,
                'name': 'Soon',
                'updated_at': 1765000000,
                'source_device_id': 'dev-x',
              },
              {
                ...local,
                'id': 'status_custom',
                'status_key': 'custom',
                'is_built_in': 0,
                'updated_at': 1765000000,
                'source_device_id': 'dev-x',
              },
            ],
          }),
        );

        final expiring = await db.statusRulesDao.findByStatusKey('expiring');
        expect(expiring!.name, 'Soon');
        expect(expiring.thresholdDays, 9);
        final custom = await db.statusRulesDao.findByStatusKey('custom');
        expect(custom!.thresholdDays, 0);
      },
    );
  });

  group('replaceWith', () {
    test('the local inventory becomes the file, threshold kept', () async {
      await db.statusRulesDao.updateExpiringThreshold(9);
      await db.customStatement(
        'INSERT INTO locations (id, name, is_built_in, sort_order, updated_at, '
        "sync_version, source_device_id) VALUES ('loc-mine', 'Mine', 0, 9, 5, "
        "1, 'dev-local')",
      );
      final local = await applier.readLocalRows();
      // A file from a pantry whose devices never had `cat_other` (an older
      // app, say), with one product of its own.
      final remoteRows = {
        for (final spec in syncTables)
          spec.name: [
            for (final row in local[spec.name]!.values)
              if (row['id'] != 'loc-mine' &&
                  row['id'] != BuiltInCategoryIds.other)
                row,
          ],
      };
      remoteRows['product_items'] = [productRow('theirs')];

      final result = await applier.replaceWith(payloadOf(remoteRows));

      final after = await applier.readLocalRows();
      expect(after['locations']!.keys, isNot(contains('loc-mine')));
      expect(after['product_items']!.keys, ['theirs']);
      expect(
        after['categories']![BuiltInCategoryIds.other]!['source_device_id'],
        kBuiltInSourceDeviceId,
        reason: 'a built-in missing from the file is seeded back',
      );
      expect(result.needsUpload, isTrue, reason: 'the file lacks it');
      expect(
        (await db.statusRulesDao.findByStatusKey('expiring'))!.thresholdDays,
        9,
      );
      expect(result.deletedRows['locations'], greaterThan(0));
      expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    });
  });

  group('purgeTombstones (member)', () {
    final cutoff = DateTime.fromMillisecondsSinceEpoch(1000 * 1000);

    /// Puts [rows] in the local database as they are, tombstones included:
    /// a tombstone of an unknown row is not materialized, so each row first
    /// arrives alive and older.
    Future<void> seed(Map<String, List<SyncRow>> rows) async {
      await applier.merge(
        payloadOf({
          for (final entry in rows.entries)
            entry.key: [
              for (final row in entry.value)
                {...row, 'deleted_at': null, 'updated_at': 1},
            ],
        }),
      );
      await applier.merge(payloadOf(rows));
    }

    test('purges only what the file holds with the same key', () async {
      final reflected = productRow('reflected', deletedAt: 10, updatedAt: 10);
      final asStub = productRow('as-stub', deletedAt: 10, updatedAt: 10);
      final differs = productRow('differs', deletedAt: 10, updatedAt: 10);
      final absent = productRow('absent', deletedAt: 10, updatedAt: 10);
      final young = productRow('young', deletedAt: 2000, updatedAt: 2000);
      final kept = productRow('kept', deletedAt: 10, updatedAt: 10);
      // Materialized through the live product that references it.
      final category = categoryRow('cat-dead', deletedAt: 10, updatedAt: 10);
      await seed({
        'categories': [category],
        'product_items': [
          reflected,
          asStub,
          differs,
          absent,
          young,
          kept,
          productRow('live', categoryId: 'cat-dead'),
        ],
      });
      final file = payloadOf({
        'categories': [category],
        'product_items': [
          reflected,
          stubOf(asStub),
          {...differs, 'updated_at': 11, 'deleted_at': 11},
          young,
          kept,
        ],
      });

      final purged = await applier.purgeTombstones(
        cutoff: cutoff,
        reflectedIn: file,
        keep: {
          'product_items': {'kept'},
        },
      );

      expect(purged['product_items'], 2);
      final products = (await applier.readLocalRows())['product_items']!;
      expect(products.keys.toSet(), {
        'differs',
        'absent',
        'young',
        'kept',
        'live',
      });
      expect(purged['categories'], 0, reason: 'a live product references it');
    });

    test('without a file, age alone decides', () async {
      await seed({
        'product_items': [productRow('old', deletedAt: 10, updatedAt: 10)],
      });

      final purged = await applier.purgeTombstones(cutoff: cutoff);

      expect(purged['product_items'], 1);
      expect(await localRow('product_items', 'old'), isNull);
    });
  });

  test('the seed revision is what the built-ins carry', () async {
    final fridge = (await localRow('locations', BuiltInLocationIds.fridge))!;

    expect(fridge['updated_at'], kBuiltInRevision);
    expect(fridge['source_device_id'], kBuiltInSourceDeviceId);
    expect(fridge['sync_version'], 1);
  });
}
