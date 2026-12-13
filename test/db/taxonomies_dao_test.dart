import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/db/seed/builtin_ids.dart';
import 'package:open_fridge_manager/data/db/tables/app_settings.dart';
import 'package:open_fridge_manager/data/sync/sync_applier.dart';

import 'test_database.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = openTestDatabase());
  tearDown(() => db.close());

  group('locations', () {
    test('refuses to soft delete a built-in location', () async {
      final deleted = await db.locationsDao.softDelete(
        BuiltInLocationIds.fridge,
        deviceId: 'device-a',
        now: testNow,
      );

      expect(deleted, isFalse);
      expect(
        await db.locationsDao.findById(BuiltInLocationIds.fridge),
        isNotNull,
      );
    });

    test('soft deletes a user-created location', () async {
      await db.locationsDao.insertLocation(
        LocationsCompanion.insert(
          id: 'loc_garage',
          name: 'Garage',
          updatedAt: testNow,
          sourceDeviceId: 'device-a',
        ),
        deviceId: 'device-a',
        now: testNow,
      );

      final deleted = await db.locationsDao.softDelete(
        'loc_garage',
        deviceId: 'device-a',
        now: testNow,
      );

      expect(deleted, isTrue);
      expect(await db.locationsDao.findById('loc_garage'), isNull);
      expect(await db.locationsDao.getAllIncludingDeleted(), hasLength(5));
    });

    test('increments syncVersion when renamed', () async {
      await db.locationsDao.updateLocation(
        BuiltInLocationIds.pantry,
        const LocationsCompanion(name: Value('Larder')),
        deviceId: 'device-b',
        now: testNow,
      );

      final pantry = await db.locationsDao.findById(BuiltInLocationIds.pantry);
      expect(pantry!.name, 'Larder');
      expect(pantry.syncVersion, 2);
      expect(pantry.sourceDeviceId, 'device-b');
    });

    test('counts the products stored in a location', () async {
      await db.productItemsDao.insertItem(
        productFixture(id: 'p1'),
        deviceId: 'device-a',
        now: testNow,
      );
      await db.productItemsDao.insertItem(
        productFixture(id: 'p2'),
        deviceId: 'device-a',
        now: testNow,
      );
      await db.productItemsDao.softDelete(
        'p2',
        deviceId: 'device-a',
        now: testNow,
      );

      expect(
        await db.locationsDao.countProductsIn(BuiltInLocationIds.fridge),
        1,
        reason: 'soft deleted products must not be counted',
      );
    });

    test('orders locations by sortOrder', () async {
      final locations = await db.locationsDao.getAll();
      expect(locations.map((l) => l.id).toList(), [
        BuiltInLocationIds.fridge,
        BuiltInLocationIds.freezer,
        BuiltInLocationIds.pantry,
        BuiltInLocationIds.cellar,
      ]);
    });
  });

  group('categories', () {
    test('resolves a category from its OFF tag', () async {
      final dairy = await db.categoriesDao.findByOffTag('en:dairies');
      expect(dairy, isNotNull);
      expect(dairy!.id, BuiltInCategoryIds.dairy);
    });

    test('returns null for an unknown OFF tag', () async {
      expect(await db.categoriesDao.findByOffTag('en:unknown'), isNull);
    });

    test('refuses to soft delete a built-in category', () async {
      final deleted = await db.categoriesDao.softDelete(
        BuiltInCategoryIds.dairy,
        deviceId: 'device-a',
        now: testNow,
      );
      expect(deleted, isFalse);
    });

    test(
      'a soft deleted category is excluded from the OFF tag lookup',
      () async {
        await db.categoriesDao.insertCategory(
          CategoriesCompanion.insert(
            id: 'cat_custom',
            name: 'Custom',
            offTag: const Value('en:custom'),
            updatedAt: testNow,
            sourceDeviceId: 'device-a',
          ),
          deviceId: 'device-a',
          now: testNow,
        );

        expect(await db.categoriesDao.findByOffTag('en:custom'), isNotNull);

        await db.categoriesDao.softDelete(
          'cat_custom',
          deviceId: 'device-a',
          now: testNow,
        );

        expect(await db.categoriesDao.findByOffTag('en:custom'), isNull);
      },
    );
  });

  group('status rules', () {
    test('updates the expiring threshold', () async {
      final before = await db.statusRulesDao.findByStatusKey('expiring');

      final updated = await db.statusRulesDao.updateExpiringThreshold(7);

      expect(updated, isTrue);
      final rule = await db.statusRulesDao.findByStatusKey('expiring');
      expect(rule!.thresholdDays, 7);
      // Per device since ADR-11 (C3): not a change of the shared row, so the
      // sync metadata are left exactly as they were.
      expect(rule.syncVersion, before!.syncVersion);
      expect(rule.updatedAt, before.updatedAt);
      expect(rule.sourceDeviceId, before.sourceDeviceId);
    });

    test('status keys are unique', () async {
      await expectLater(
        db.customStatement(
          'INSERT INTO status_rules '
          '(id, status_key, name, updated_at, source_device_id) '
          "VALUES ('dup', 'fresh', 'Dup', 0, 'device-a')",
        ),
        throwsA(isA<Exception>()),
      );
    });
  });

  group('off product cache', () {
    test('upserts and reads a cached product', () async {
      await db.offProductCacheDao.upsert(
        OffProductCacheCompanion.insert(
          barcode: '123',
          name: 'Yogurt',
          fetchedAt: testNow,
        ),
      );

      final entry = await db.offProductCacheDao.findByBarcode('123');
      expect(entry, isNotNull);
      expect(entry!.name, 'Yogurt');
    });

    test('replaces an existing entry rather than duplicating it', () async {
      await db.offProductCacheDao.upsert(
        OffProductCacheCompanion.insert(
          barcode: '123',
          name: 'Old name',
          fetchedAt: testNow,
        ),
      );
      await db.offProductCacheDao.upsert(
        OffProductCacheCompanion.insert(
          barcode: '123',
          name: 'New name',
          fetchedAt: testNow,
        ),
      );

      final entry = await db.offProductCacheDao.findByBarcode('123');
      expect(entry!.name, 'New name');
    });

    test('treats an entry older than the TTL as stale', () async {
      await db.offProductCacheDao.upsert(
        OffProductCacheCompanion.insert(
          barcode: '123',
          name: 'Yogurt',
          fetchedAt: testNow.subtract(const Duration(days: 40)),
        ),
      );

      expect(
        await db.offProductCacheDao.findFresh('123', now: testNow),
        isNull,
      );
      expect(
        await db.offProductCacheDao.findByBarcode('123'),
        isNotNull,
        reason: 'a stale entry is still readable as an offline fallback',
      );
    });

    test('evicts entries older than a cutoff', () async {
      await db.offProductCacheDao.upsert(
        OffProductCacheCompanion.insert(
          barcode: 'old',
          name: 'Old',
          fetchedAt: DateTime.utc(2026),
        ),
      );
      await db.offProductCacheDao.upsert(
        OffProductCacheCompanion.insert(
          barcode: 'new',
          name: 'New',
          fetchedAt: testNow,
        ),
      );

      final evicted = await db.offProductCacheDao.evictOlderThan(
        DateTime.utc(2026, 6),
      );

      expect(evicted, 1);
      expect(await db.offProductCacheDao.findByBarcode('new'), isNotNull);
    });

    test('the cache is independent from the inventory', () async {
      await db.offProductCacheDao.upsert(
        OffProductCacheCompanion.insert(
          barcode: '123',
          name: 'Yogurt',
          fetchedAt: testNow,
        ),
      );
      await db.productItemsDao.insertItem(
        productFixture(id: 'p1').copyWith(barcode: const Value('123')),
        deviceId: 'device-a',
        now: testNow,
      );

      // Consuming the last item must not remove the catalog entry.
      await db.productItemsDao.softDelete(
        'p1',
        deviceId: 'device-a',
        now: testNow,
      );
      // And neither must purging its tombstone (ADR-11, D3).
      await SyncApplier(db)
          .purgeTombstones(cutoff: testNow.add(const Duration(days: 1)));
      expect(await db.productItemsDao.getAllIncludingDeleted(), isEmpty);

      expect(await db.offProductCacheDao.findByBarcode('123'), isNotNull);
    });
  });

  group('app settings', () {
    test('ensureSettings is stable across calls', () async {
      final first = await db.appSettingsDao.ensureSettings();
      final second = await db.appSettingsDao.ensureSettings();

      expect(second.deviceId, first.deviceId);
    });

    test('never changes the device id on update', () async {
      final original = await db.appSettingsDao.deviceId();

      await db.appSettingsDao.updateSettings(
        const AppSettingsCompanion(deviceId: Value('forged-device')),
      );

      expect(await db.appSettingsDao.deviceId(), original);
    });

    test('updates the individual settings', () async {
      await db.appSettingsDao.setExpiringThresholdDays(10);
      await db.appSettingsDao.setBackupDestination(
        destination: AppSettings.destinationSaf,
        folderUri: 'content://tree/primary%3ABackups',
        folderName: 'Backups',
      );
      await db.appSettingsDao.setRetainedSnapshots(3);
      await db.appSettingsDao.setAutoBackup(enabled: true);
      await db.appSettingsDao.setContributeToOff(enabled: true);
      await db.appSettingsDao.setLastBackupAt(testNow);

      final settings = await db.appSettingsDao.findSettings();
      expect(settings!.expiringThresholdDays, 10);
      expect(settings.backupDestination, AppSettings.destinationSaf);
      expect(settings.backupFolderUri, 'content://tree/primary%3ABackups');
      expect(settings.backupFolderName, 'Backups');
      expect(settings.retainedSnapshots, 3);
      expect(settings.autoBackup, isTrue);
      expect(settings.contributeToOff, isTrue);
      expect(settings.lastBackupAt, testNow);
    });

    test('defaults the retention to five snapshots', () async {
      final settings = await db.appSettingsDao.ensureSettings();

      expect(settings.retainedSnapshots, 5);
    });

    test('clearing the destination clears every destination column', () async {
      await db.appSettingsDao.setBackupDestination(
        destination: AppSettings.destinationSaf,
        folderUri: 'content://tree/primary%3ABackups',
        folderName: 'Backups',
      );
      await db.appSettingsDao.setBackupDestination(destination: null);

      final settings = await db.appSettingsDao.findSettings();
      expect(settings!.backupDestination, isNull);
      expect(settings.backupFolderUri, isNull);
      expect(
        settings.backupFolderName,
        isNull,
        reason:
            'a folder name without a URI would name a folder the app can '
            'no longer write to',
      );
      expect(settings.driveBackupFolderId, isNull);
      expect(settings.googleAccountEmail, isNull);
    });

    test('ignores the handles of the other destination', () async {
      await db.appSettingsDao.setBackupDestination(
        destination: null,
        folderUri: 'content://leftover',
        folderName: 'Leftover',
        driveFolderId: 'drive-leftover',
        googleAccountEmail: 'leftover@example.com',
      );

      final settings = await db.appSettingsDao.findSettings();
      expect(settings!.backupFolderUri, isNull);
      expect(settings.backupFolderName, isNull);
      expect(settings.driveBackupFolderId, isNull);
      expect(settings.googleAccountEmail, isNull);
    });

    test(
      'switching from SAF to Drive clears the SAF columns in the same write',
      () async {
        await db.appSettingsDao.setBackupDestination(
          destination: AppSettings.destinationSaf,
          folderUri: 'content://tree/primary%3ABackups',
          folderName: 'Backups',
        );
        await db.appSettingsDao.setBackupDestination(
          destination: AppSettings.destinationDrive,
          driveFolderId: 'folder-1',
          googleAccountEmail: 'me@example.com',
          // Passed on purpose: must not survive next to a Drive destination.
          folderUri: 'content://stale',
        );

        final settings = await db.appSettingsDao.findSettings();
        expect(settings!.backupDestination, AppSettings.destinationDrive);
        expect(settings.driveBackupFolderId, 'folder-1');
        expect(settings.googleAccountEmail, 'me@example.com');
        expect(settings.backupFolderUri, isNull);
        expect(settings.backupFolderName, isNull);
      },
    );

    test('switching from Drive to SAF clears the Drive columns', () async {
      await db.appSettingsDao.setBackupDestination(
        destination: AppSettings.destinationDrive,
        driveFolderId: 'folder-1',
        googleAccountEmail: 'me@example.com',
      );
      await db.appSettingsDao.setBackupDestination(
        destination: AppSettings.destinationSaf,
        folderUri: 'content://tree/primary%3ABackups',
      );

      final settings = await db.appSettingsDao.findSettings();
      expect(settings!.backupDestination, AppSettings.destinationSaf);
      expect(settings.driveBackupFolderId, isNull);
      expect(settings.googleAccountEmail, isNull);
    });

    test('rejects a destination without its handle or of unknown kind', () {
      expect(
        () => db.appSettingsDao.setBackupDestination(
          destination: AppSettings.destinationSaf,
        ),
        throwsArgumentError,
      );
      expect(
        () => db.appSettingsDao.setBackupDestination(
          destination: AppSettings.destinationDrive,
        ),
        throwsArgumentError,
      );
      expect(
        () => db.appSettingsDao.setBackupDestination(destination: 'ftp'),
        throwsArgumentError,
      );
    });

    test(
      'replaceDeviceSettings writes the whole row, device id included',
      () async {
        final original = await db.appSettingsDao.ensureSettings();
        expect(original.backupFolderUri, isNull);
        await db.appSettingsDao.setRetainedSnapshots(9);
        // Values the preserved row has as NULL must be overwritten too.
        await db.appSettingsDao.setBackupDestination(
          destination: AppSettings.destinationSaf,
          folderUri: 'content://snapshot-device',
        );
        await db.customStatement(
          "UPDATE app_settings SET device_id = 'someone-else'",
        );

        await db.appSettingsDao.replaceDeviceSettings(original);

        final settings = await db.appSettingsDao.findSettings();
        expect(settings, original);
      },
    );

    test('accepts zero retention, meaning "keep every snapshot"', () async {
      await db.appSettingsDao.setRetainedSnapshots(0);

      final settings = await db.appSettingsDao.findSettings();
      expect(settings!.retainedSnapshots, 0);
    });

    test('rejects a negative retention', () async {
      // Wrapped in a closure, not passed as a future: the guard throws
      // synchronously, before any future exists to attach the matcher to.
      expect(
        () => db.appSettingsDao.setRetainedSnapshots(-1),
        throwsA(isA<ArgumentError>()),
      );

      final settings = await db.appSettingsDao.ensureSettings();
      expect(
        settings.retainedSnapshots,
        5,
        reason: 'a rejected value must not have been partially written',
      );
    });
  });
}
