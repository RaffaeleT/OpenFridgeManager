import 'dart:io';

import 'package:open_fridge_manager/core/result.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/backup/auto_backup_provider.dart';
import 'package:open_fridge_manager/data/backup/backup_failure_reason.dart';
import 'package:open_fridge_manager/data/backup/backup_providers.dart';
import 'package:open_fridge_manager/data/backup/backup_snapshot.dart';
import 'package:open_fridge_manager/data/backup/drive_backup_storage_client.dart';
import 'package:open_fridge_manager/data/backup/saf_storage_client.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/db/database_providers.dart';
import 'package:open_fridge_manager/data/db/tables/app_settings.dart';
import 'package:open_fridge_manager/data/db/tables/sync_state.dart';
import 'package:open_fridge_manager/data/google/google_auth_providers.dart';
import 'package:open_fridge_manager/data/google/google_auth_service.dart';
import 'package:open_fridge_manager/data/google/google_scopes.dart';
import 'package:open_fridge_manager/data/sync/sync_providers.dart';
import 'package:open_fridge_manager/features/settings/backup_destination_controller.dart';
import 'package:open_fridge_manager/features/settings/backup_destination_controller_impl.dart';
import 'package:path/path.dart' as p;
import 'package:saf_util/saf_util.dart';
import 'package:sqlite3/sqlite3.dart';

import '../google/fake_google_auth_service.dart';
import 'backup_test_support.dart';
import 'fake_drive_server.dart';

const GoogleAccount _me = GoogleAccount(id: 'g-1', email: 'me@example.com');

class _RecordingSafUtil extends SafUtil {
  final List<String> released = <String>[];

  @override
  Future<void> releasePersistedPermission(
    String uri, {
    bool read = true,
    bool write = false,
  }) async {
    released.add(uri);
  }
}

/// The Drive destination wired through Riverpod: storage client selection,
/// the Settings controller (connect, forget, restore) and the automatic-backup
/// gate — against a fake Drive and a fake Google account, over a real database
/// file.
void main() {
  late Directory dir;
  late String dbPath;
  late FakeDriveServer server;
  late FakeGoogleAuthService auth;
  late _RecordingSafUtil safUtil;
  late ProviderContainer container;

  setUp(() async {
    dir = createTempDir('drive-destination');
    dbPath = databasePathIn(dir);
    server = FakeDriveServer();
    auth = FakeGoogleAuthService(account: _me);
    safUtil = _RecordingSafUtil();
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWith((ref) {
          final db = openFileDatabase(dbPath);
          ref.onDispose(db.close);
          return db;
        }),
        databaseFilePathProvider.overrideWith((ref) async => dbPath),
        googleAuthServiceProvider.overrideWithValue(auth),
        driveHttpClientFactoryProvider.overrideWithValue(server.client),
        backupDestinationControllerProvider.overrideWith(
          (ref) => BackupDestinationControllerImpl(ref, safUtil: safUtil),
        ),
      ],
    );
    // Registered in `setUp` so it runs after each test's own tear-downs and
    // before the directory is removed (Windows refuses to delete open files).
    addTearDown(() async {
      final db = container.read(databaseProvider);
      container.dispose();
      await db.close();
      dir.deleteSync(recursive: true);
    });
    await container.read(databaseProvider).appSettingsDao.ensureSettings();
  });

  AppDatabase db() => container.read(databaseProvider);
  BackupDestinationController controller() =>
      container.read(backupDestinationControllerProvider);

  Future<String> connect() async {
    final result = await controller().connectDrive();
    expect(result.valueOrNull, isTrue, reason: '${result.failureOrNull}');
    return (await db().appSettingsDao.findSettings())!.driveBackupFolderId!;
  }

  group('backupStorageClientProvider', () {
    test('builds the Drive client for a Drive destination', () async {
      await db().appSettingsDao.setBackupDestination(
        destination: AppSettings.destinationDrive,
        driveFolderId: 'folder',
      );

      final client = await container.read(backupStorageClientProvider.future);

      expect(client, isA<DriveBackupStorageClient>());
      expect((client! as DriveBackupStorageClient).folderId, 'folder');
    });

    test('builds the SAF client for a SAF destination', () async {
      await db().appSettingsDao.setBackupDestination(
        destination: AppSettings.destinationSaf,
        folderUri: 'content://tree/x',
      );

      final client = await container.read(backupStorageClientProvider.future);

      expect(client, isA<SafStorageClient>());
    });

    test('treats Drive as not configured when Google is unavailable', () async {
      container.updateOverrides([
        databaseProvider.overrideWith((ref) {
          final db = openFileDatabase(dbPath);
          ref.onDispose(db.close);
          return db;
        }),
        databaseFilePathProvider.overrideWith((ref) async => dbPath),
        googleAuthServiceProvider.overrideWithValue(
          FakeGoogleAuthService(isAvailable: false),
        ),
        driveHttpClientFactoryProvider.overrideWithValue(server.client),
        backupDestinationControllerProvider.overrideWith(
          (ref) => BackupDestinationControllerImpl(ref, safUtil: safUtil),
        ),
      ]);
      await db().appSettingsDao.setBackupDestination(
        destination: AppSettings.destinationDrive,
        driveFolderId: 'folder',
      );

      expect(await container.read(backupStorageClientProvider.future), isNull);
    });
  });

  group('connectDrive', () {
    test('creates the folder and makes Drive the only destination, releasing '
        'the SAF grant', () async {
      await db().appSettingsDao.setBackupDestination(
        destination: AppSettings.destinationSaf,
        folderUri: 'content://tree/old',
        folderName: 'Old',
      );

      final folderId = await connect();

      final settings = (await db().appSettingsDao.findSettings())!;
      expect(settings.backupDestination, AppSettings.destinationDrive);
      expect(settings.googleAccountEmail, _me.email);
      expect(settings.backupFolderUri, isNull);
      expect(settings.backupFolderName, isNull);
      expect(server.files[folderId]!.name, 'Backup');
      expect(safUtil.released, ['content://tree/old']);
      expect(
        await container.read(backupStorageClientProvider.future),
        isA<DriveBackupStorageClient>(),
      );
    });

    test('reconnecting keeps the recorded folder while it is usable', () async {
      final first = await connect();
      final second = await connect();

      expect(second, first);
      expect(server.files.values.where((f) => f.isFolder), hasLength(2));
    });

    test('reconnecting recreates a folder the user trashed', () async {
      final first = await connect();
      server.files[first]!.trashed = true;

      final second = await connect();

      expect(second, isNot(first));
    });

    test('connecting, backing up and listing never ask for the pantry\'s '
        'drive scope (ADR-11, E10)', () async {
      // The pantry asks for `drive` in this very build…
      expect(container.read(pantryScopesProvider), [googleDriveScope]);

      await connect();
      expect((await controller().backupNow()).isSuccess, isTrue);
      expect((await controller().listSnapshots()).valueOrNull, hasLength(1));

      // …the backup only for the default scopes, which are `drive.file`
      // (`google_sign_in_auth_service_test.dart`).
      expect(auth.connectCalls, 1);
      expect(auth.connectScopes, isNull);
      expect(auth.silentScopes, isEmpty);
      expect(defaultGoogleScopes, [googleDriveFileScope]);
    });

    test('a canceled Google UI changes nothing', () async {
      auth.account = null;

      final result = await controller().connectDrive();

      expect(result.valueOrNull, isFalse);
      final settings = (await db().appSettingsDao.findSettings())!;
      expect(settings.backupDestination, isNull);
      expect(server.log, isEmpty);
    });

    test(
      'fails without touching settings when Google is unavailable',
      () async {
        container.updateOverrides([
          databaseProvider.overrideWith((ref) {
            final db = openFileDatabase(dbPath);
            ref.onDispose(db.close);
            return db;
          }),
          databaseFilePathProvider.overrideWith((ref) async => dbPath),
          googleAuthServiceProvider.overrideWithValue(
            FakeGoogleAuthService(isAvailable: false),
          ),
          driveHttpClientFactoryProvider.overrideWithValue(server.client),
          backupDestinationControllerProvider.overrideWith(
            (ref) => BackupDestinationControllerImpl(ref, safUtil: safUtil),
          ),
        ]);

        final result = await controller().connectDrive();

        expect(result.isFailure, isTrue);
        expect(
          (await db().appSettingsDao.findSettings())!.backupDestination,
          isNull,
        );
      },
    );

    test('clears a pending "reconnect" notice', () async {
      container
          .read(backupAuthorizationRequiredProvider.notifier)
          .recordOutcome(
            const Result.failure(
              Failure('x', cause: BackupFailureReason.authorizationRequired),
            ),
          );
      expect(container.read(backupAuthorizationRequiredProvider), isTrue);

      await connect();

      expect(container.read(backupAuthorizationRequiredProvider), isFalse);
    });
  });

  test('forgetDestination clears Drive without signing out', () async {
    await connect();

    await controller().forgetDestination();

    final settings = (await db().appSettingsDao.findSettings())!;
    expect(settings.backupDestination, isNull);
    expect(settings.driveBackupFolderId, isNull);
    expect(settings.googleAccountEmail, isNull);
    expect(auth.currentAccount, _me);
    expect(safUtil.released, isEmpty);
  });

  test('forgetDestination releases a SAF grant', () async {
    await db().appSettingsDao.setBackupDestination(
      destination: AppSettings.destinationSaf,
      folderUri: 'content://tree/old',
    );

    await controller().forgetDestination();

    expect(safUtil.released, ['content://tree/old']);
  });

  group('automatic backup gate', () {
    Future<void> runAutomaticBackup() async {
      final scheduler = container.read(autoBackupSchedulerProvider);
      scheduler.schedule();
      await scheduler.flush();
    }

    test('does nothing without a destination', () async {
      await db().appSettingsDao.setAutoBackup(enabled: true);

      await runAutomaticBackup();

      expect(server.log, isEmpty);
      expect((await db().appSettingsDao.findSettings())!.lastBackupAt, isNull);
    });

    test('with Drive and no silent token: no UI, no work, recorded', () async {
      await connect();
      await db().appSettingsDao.setAutoBackup(enabled: true);
      // The session is gone (signed out elsewhere, token revoked): only an
      // interactive reconnect can fix it.
      await auth.signOut();
      server.log.clear();
      final connectsBefore = auth.connectCalls;

      await runAutomaticBackup();

      expect(auth.connectCalls, connectsBefore, reason: 'never prompt');
      expect(server.log, isEmpty);
      expect(container.read(backupAuthorizationRequiredProvider), isTrue);
      expect((await db().appSettingsDao.findSettings())!.lastBackupAt, isNull);
    });

    test('with Drive authorized: uploads and clears the notice', () async {
      final folderId = await connect();
      await db().appSettingsDao.setAutoBackup(enabled: true);
      container
          .read(backupAuthorizationRequiredProvider.notifier)
          .recordOutcome(
            const Result.failure(
              Failure('x', cause: BackupFailureReason.authorizationRequired),
            ),
          );

      await runAutomaticBackup();

      expect(server.childrenOf(folderId), hasLength(1));
      expect(container.read(backupAuthorizationRequiredProvider), isFalse);
      expect(
        (await db().appSettingsDao.findSettings())!.lastBackupAt,
        isNotNull,
      );
    });
  });

  group('restore keeps this device\'s settings (ADR-11, D7)', () {
    /// Puts the database file at [path] into the Drive folder under a valid
    /// snapshot name, and returns it as the controller lists it.
    Future<BackupSnapshot> putSnapshot(String folderId, String path) async {
      server.addFile(
        'ofm-20260101T000000Z-v4-snapshot.sqlite',
        parent: folderId,
        bytes: File(path).readAsBytesSync(),
      );
      final listed = await controller().listSnapshots();
      return listed.valueOrNull!.single;
    }

    Future<AppSetting> configureThisDevice() async {
      final dao = db().appSettingsDao;
      await dao.setRetainedSnapshots(7);
      await dao.setAutoBackup(enabled: true);
      await dao.setExpiringThresholdDays(9);
      await dao.setContributeToOff(enabled: true);
      await dao.setLastBackupAt(DateTime(2026, 12, 1, 10));
      await insertMarkerProduct(db(), 'LocalOnly');
      return (await dao.findSettings())!;
    }

    final lastSync = DateTime(2026, 12, 2, 8);

    /// Makes this device a member of a pantry that has synced.
    Future<void> joinPantry() async {
      final sync = db().syncStateDao;
      await sync.setMembership(fileId: 'pantry-file', pantryId: 'pantry-1');
      await sync.recordSynced(
        version: '42',
        seq: 3,
        at: lastSync,
        complete: true,
      );
    }

    /// Asserts the D7 outcome on the live database: every settings value of
    /// [before] except the device id, which is new — neither this device's
    /// old one nor the snapshot's — and, when [member], the membership kept
    /// with the cursors reset so the next cycle compares everything.
    Future<void> expectReinstated(
      AppSetting before, {
      required bool member,
    }) async {
      final after = (await db().appSettingsDao.findSettings())!;
      expect(after, before.copyWith(deviceId: after.deviceId));
      expect(after.deviceId, isNot(before.deviceId));
      expect(after.deviceId, isNot('other-device'));
      final state = await db().syncStateDao.read();
      expect(state.pantryFileId, member ? 'pantry-file' : isNull);
      expect(state.pantryId, member ? 'pantry-1' : isNull);
      expect(state.lastSyncAt, member ? lastSync : isNull);
      expect(state.lastSeenVersion, isNull);
      expect(state.lastSyncedSeq, SyncState.neverSynced);
      expect(state.lastFullSyncAt, isNull);
      expect(container.read(syncGateProvider).isSuspended, isFalse);
    }

    test('brings back the inventory and keeps every settings value', () async {
      final folderId = await connect();
      final before = await configureThisDevice();
      await joinPantry();
      // Another device's database, with its own configuration, identity and
      // pantry.
      final path = p.join(dir.path, 'other.sqlite');
      final other = openFileDatabase(path);
      await other.appSettingsDao.ensureSettings();
      await other.syncStateDao.setMembership(
        fileId: 'other-file',
        pantryId: 'other-pantry',
      );
      await other.appSettingsDao.setBackupDestination(
        destination: AppSettings.destinationSaf,
        folderUri: 'content://other-device',
      );
      await other.appSettingsDao.setRetainedSnapshots(1);
      await other.customStatement(
        "UPDATE app_settings SET device_id = 'other-device'",
      );
      await insertMarkerProduct(other, 'FromSnapshot');
      await other.close();
      final snapshot = await putSnapshot(folderId, path);

      final result = await controller().restore(snapshot);

      expect(result.isSuccess, isTrue, reason: '${result.failureOrNull}');
      expect(await productNames(db()), ['FromSnapshot']);
      await expectReinstated(before, member: true);
      expect(
        await container.read(backupStorageClientProvider.future),
        isA<DriveBackupStorageClient>(),
        reason: 'still backing up where this device was',
      );
    });

    test('also from an older schema that is migrated on reopen', () async {
      final folderId = await connect();
      final before = await configureThisDevice();
      final path = p.join(dir.path, 'v1.sqlite');
      buildV1DatabaseFile(path, 'FromV1');
      final snapshot = await putSnapshot(folderId, path);

      final result = await controller().restore(snapshot);

      expect(result.isSuccess, isTrue, reason: '${result.failureOrNull}');
      expect(await productNames(db()), ['FromV1']);
      await expectReinstated(before, member: false);
    });

    test(
      'a failure writing the settings rolls the whole restore back',
      () async {
        final folderId = await connect();
        final before = await configureThisDevice();
        // A valid, current-schema database that refuses any change to its
        // settings row: validation passes, the write in `afterSwap` fails, and
        // the app must end up on its original database, open and usable.
        final path = p.join(dir.path, 'hostile.sqlite');
        await buildDatabaseFile(path, 'Hostile');
        final raw = sqlite3.open(path);
        raw.execute(
          'CREATE TRIGGER block_settings BEFORE UPDATE ON app_settings '
          "BEGIN SELECT RAISE(ABORT, 'blocked'); END;",
        );
        raw.close();
        final snapshot = await putSnapshot(folderId, path);

        final result = await controller().restore(snapshot);

        expect(
          result.failureOrNull?.cause,
          BackupFailureReason.corruptedSnapshot,
        );
        expect(await productNames(db()), ['LocalOnly']);
        // `afterSwap` cannot tell the rolled-back original from the restored
        // database, so the original gets a new id and reset cursors too:
        // harmless, the next cycle simply compares everything.
        await expectReinstated(before, member: false);
        await insertMarkerProduct(db(), 'StillWritable');
        expect(await productNames(db()), ['LocalOnly', 'StillWritable']);
      },
    );
  });
}
