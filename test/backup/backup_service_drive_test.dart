import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/backup/backup_failure_reason.dart';
import 'package:open_fridge_manager/data/backup/backup_service.dart';
import 'package:open_fridge_manager/data/backup/drive_backup_storage_client.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/db/migrations/schema_migrations.dart';
import 'package:path/path.dart' as p;

import 'backup_test_support.dart';
import 'fake_drive_server.dart';

/// `BackupService` — unchanged by ADR-11 apart from error translation — run
/// end to end against `DriveBackupStorageClient` over a fake Drive.
///
/// The service's own suite (`backup_service_test.dart`) proves its logic with
/// `FakeBackupStorageClient`; this one proves that the Drive adapter honours
/// the same contract the service relies on: retention only ever sees
/// recognizable names, a restore round-trips real bytes, and a missing
/// authorization stops a backup before any work.
void main() {
  late Directory dir;
  late String dbPath;
  late AppDatabase database;
  late FakeDriveServer server;
  late RotatingTokens tokens;
  late FakeDriveFile folder;

  setUp(() async {
    dir = createTempDir('backup-drive');
    dbPath = databasePathIn(dir);
    database = openFileDatabase(dbPath);
    await database.appSettingsDao.ensureSettings();
    await insertMarkerProduct(database, 'Original');
    server = FakeDriveServer();
    tokens = RotatingTokens();
    folder = server.addFolder('Backup');
  });

  tearDown(() async {
    await database.close();
    dir.deleteSync(recursive: true);
  });

  BackupService buildService({
    int retained = BackupService.defaultRetainedSnapshots,
    DateTime Function()? now,
  }) {
    return BackupService(
      database: database,
      client: DriveBackupStorageClient(
        tokens: tokens,
        folderId: folder.id,
        httpClientFactory: server.client,
      ),
      databasePath: dbPath,
      workingDirectory: dir.path,
      deviceId: 'device-abcdef123456',
      retainedSnapshots: retained,
      now: now,
    );
  }

  test(
    'backupNow uploads an openable snapshot named by the convention',
    () async {
      final service = buildService(now: () => DateTime.utc(2026, 8, 13, 9, 15));

      final result = await service.backupNow();

      expect(result.isSuccess, isTrue, reason: '${result.failureOrNull}');
      final uploaded = server.childrenOf(folder.id).single;
      expect(
        uploaded.name,
        'ofm-20260813T091500Z-v$kSchemaVersion-deviceab.sqlite',
      );
      final copyPath = p.join(dir.path, 'copy.sqlite');
      File(copyPath).writeAsBytesSync(uploaded.bytes);
      final copy = openFileDatabase(copyPath);
      addTearDown(copy.close);
      expect(await productNames(copy), ['Original']);
      expect(
        File(p.join(dir.path, BackupService.stagingFileName)).existsSync(),
        isFalse,
      );
    },
  );

  test(
    'retention prunes old snapshots and never touches foreign files',
    () async {
      final copy = server.addFile(
        'ofm-20200101T000000Z-v4-deviceab (copy).sqlite',
        parent: folder.id,
      );
      final notes = server.addFile('notes.txt', parent: folder.id);
      var minute = 0;
      final service = buildService(
        retained: 2,
        now: () => DateTime.utc(2026, 8, 13, 9, minute++),
      );

      for (var i = 0; i < 4; i++) {
        expect((await service.backupNow()).isSuccess, isTrue);
      }

      final names = server.childrenOf(folder.id).map((f) => f.name).toSet();
      expect(names, {
        'ofm-20260813T090200Z-v$kSchemaVersion-deviceab.sqlite',
        'ofm-20260813T090300Z-v$kSchemaVersion-deviceab.sqlite',
        copy.name,
        notes.name,
      });
    },
  );

  test('restore round-trips a snapshot through Drive', () async {
    final service = buildService();
    final backup = await service.backupNow();
    final snapshot = backup.valueOrNull!;
    await insertMarkerProduct(database, 'AfterBackup');

    final listed = await service.listSnapshots();
    expect(listed.valueOrNull!.single.uri, snapshot.uri);

    final result = await service.restore(
      snapshot,
      beforeSwap: () => database.close(),
      afterSwap: () async {
        database = openFileDatabase(dbPath);
        await database.appSettingsDao.ensureSettings();
      },
    );

    expect(result.isSuccess, isTrue, reason: '${result.failureOrNull}');
    expect(await productNames(database), ['Original']);
  });

  test('without a silent token the backup stops before any work', () async {
    tokens.available = false;
    final service = buildService();

    final result = await service.backupNow();

    expect(
      result.failureOrNull?.cause,
      BackupFailureReason.authorizationRequired,
    );
    expect(server.log, isEmpty, reason: 'nothing may reach Drive');
    expect(server.sessionsStarted, 0);
    expect(
      File(p.join(dir.path, BackupService.stagingFileName)).existsSync(),
      isFalse,
      reason: 'the snapshot must not even be created',
    );
  });

  test('a trashed folder is permissionRevoked', () async {
    folder.trashed = true;

    final result = await buildService().backupNow();

    expect(result.failureOrNull?.cause, BackupFailureReason.permissionRevoked);
    expect(server.sessionsStarted, 0);
  });

  test('an authorization lost mid-backup is authorizationRequired', () async {
    final service = buildService();
    server.uploadFaults.addAll([
      UploadFault.unauthorized,
      UploadFault.unauthorized,
    ]);

    final result = await service.backupNow();

    expect(
      result.failureOrNull?.cause,
      BackupFailureReason.authorizationRequired,
    );
  });

  test('restoring a snapshot deleted meanwhile is snapshotNotFound', () async {
    final service = buildService();
    final snapshot = (await service.backupNow()).valueOrNull!;
    server.files.remove(snapshot.uri);
    var swapped = false;

    final result = await service.restore(
      snapshot,
      beforeSwap: () async => swapped = true,
      afterSwap: () async {},
    );

    expect(result.failureOrNull?.cause, BackupFailureReason.snapshotNotFound);
    expect(swapped, isFalse);
    expect(await productNames(database), ['Original']);
  });
}
