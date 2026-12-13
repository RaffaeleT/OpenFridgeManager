import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/db/seed/builtin_ids.dart';
import 'package:open_fridge_manager/data/db/seed/seed_data.dart';
import 'package:open_fridge_manager/data/db/sync_capture.dart';

/// The capture triggers (ADR-11, D4.2): every local write to a synced table
/// advances `sync_state.local_change_seq`, and nothing else does.
void main() {
  late AppDatabase db;
  late String deviceId;
  final now = DateTime(2026, 12, 13, 10);

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    deviceId = (await db.appSettingsDao.ensureSettings()).deviceId;
  });

  tearDown(() => db.close());

  Future<int> seq() async => (await db.syncStateDao.read()).localChangeSeq;

  /// Runs [write] and returns by how much it advanced the counter.
  Future<int> countOf(Future<void> Function() write) async {
    final before = await seq();
    await write();
    return await seq() - before;
  }

  Future<void> addProduct(String id) => db.productItemsDao.insertItem(
    ProductItemsCompanion.insert(
      id: id,
      name: id,
      categoryId: BuiltInCategoryIds.dairy,
      locationId: BuiltInLocationIds.fridge,
      addedAt: now,
      updatedAt: now,
      sourceDeviceId: 'ignored',
    ),
    deviceId: deviceId,
    now: now,
  );

  test('a fresh database has the triggers and no local change', () async {
    final rows = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'trigger' ORDER BY name",
        )
        .get();

    expect(rows.map((r) => r.read<String>('name')).toSet(), {
      for (final table in syncCapturedTables) ...[
        syncCaptureTriggerName(table, 'insert'),
        syncCaptureTriggerName(table, 'update'),
      ],
    });
    expect(await seq(), 0, reason: 'the seed is not a local change');
  });

  test('re-seeding a missing built-in is not a local change', () async {
    // What `beforeOpen` does when an update adds a built-in: the row is
    // really inserted (an ignored insert would not fire the trigger at all).
    await db.customStatement(
      "DELETE FROM categories WHERE id = '${BuiltInCategoryIds.snacks}'",
    );

    expect(await countOf(() => seedBuiltInData(db, deviceId: deviceId)), 0);
    expect(
      await db.categoriesDao.findById(BuiltInCategoryIds.snacks),
      isNotNull,
    );
  });

  group('every local write counts once', () {
    test('product insert, update, delete and restore', () async {
      expect(await countOf(() => addProduct('p')), 1);
      expect(
        await countOf(
          () => db.productItemsDao.updateItem(
            'p',
            const ProductItemsCompanion(name: Value('renamed')),
            deviceId: deviceId,
            now: now,
          ),
        ),
        1,
        reason: 'the user columns and the stamp are two writes, one change',
      );
      expect(
        await countOf(
          () =>
              db.productItemsDao.softDelete('p', deviceId: deviceId, now: now),
        ),
        1,
      );
      expect(
        await countOf(
          () => db.productItemsDao.restore('p', deviceId: deviceId, now: now),
        ),
        1,
      );
    });

    test('a taxonomy edit, on a built-in too', () async {
      expect(
        await countOf(
          () => db.locationsDao.updateLocation(
            BuiltInLocationIds.cellar,
            const LocationsCompanion(name: Value('Garage')),
            deviceId: deviceId,
            now: now,
          ),
        ),
        1,
      );
      expect(
        await countOf(
          () => db.categoriesDao.insertCategory(
            const CategoriesCompanion(id: Value('cat_mine'), name: Value('M')),
            deviceId: deviceId,
            now: now,
          ),
        ),
        1,
      );
    });

    test('editing a row another device wrote', () async {
      await db.customStatement(
        'INSERT INTO product_items (id, name, category_id, location_id, '
        'quantity, unit, added_at, updated_at, sync_version, '
        "source_device_id) VALUES ('theirs', 'T', 'cat_dairy', 'loc_fridge', "
        "1.0, 'pcs', 1, 1, 1, 'other-device')",
      );

      expect(
        await countOf(
          () => db.productItemsDao.updateItem(
            'theirs',
            const ProductItemsCompanion(name: Value('mine now')),
            deviceId: deviceId,
            now: now,
          ),
        ),
        1,
      );
    });
  });

  group('what is not a local change', () {
    test('rows written as another device, as the applier does', () async {
      expect(
        await countOf(
          () => db.customStatement(
            'INSERT INTO product_items (id, name, category_id, location_id, '
            'quantity, unit, added_at, updated_at, sync_version, '
            "source_device_id) VALUES ('r', 'R', 'cat_dairy', 'loc_fridge', "
            "1.0, 'pcs', 1, 5, 1, 'other-device') "
            'ON CONFLICT(id) DO UPDATE SET name = excluded.name',
          ),
        ),
        0,
      );
      await addProduct('mine');
      expect(
        await countOf(
          () => db.customStatement(
            "UPDATE product_items SET name = 'Theirs', updated_at = 9999999999, "
            "source_device_id = 'other-device' WHERE id = 'mine'",
          ),
        ),
        0,
        reason: 'a remote version replacing a local row',
      );
    });

    test('the per-device threshold', () async {
      expect(
        await countOf(() => db.statusRulesDao.updateExpiringThreshold(8)),
        0,
      );
    });

    test('hard deletes (purge, replace)', () async {
      await addProduct('p');
      await db.productItemsDao.softDelete('p', deviceId: deviceId, now: now);

      expect(
        await countOf(
          () => db.customStatement("DELETE FROM product_items WHERE id = 'p'"),
        ),
        0,
      );
    });
  });
}
