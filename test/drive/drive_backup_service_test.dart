import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/core/result.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/db/migrations/schema_migrations.dart';
import 'package:open_fridge_manager/data/drive/drive_api_client.dart';
import 'package:open_fridge_manager/data/drive/drive_backup_service.dart';
import 'package:open_fridge_manager/data/drive/drive_failure_reason.dart';
import 'package:open_fridge_manager/data/drive/drive_snapshot.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import 'drive_test_support.dart';
import 'fake_drive_api_client.dart';

void main() {
  late Directory dir;
  late String dbPath;
  late FakeDriveApiClient client;
  late AppDatabase database;

  setUp(() async {
    dir = createTempDir('backup');
    dbPath = databasePathIn(dir);
    client = FakeDriveApiClient();
    database = openFileDatabase(dbPath);
    await database.appSettingsDao.ensureSettings();
    await insertMarkerProduct(database, 'Original');
  });

  tearDown(() async {
    await database.close();
    dir.deleteSync(recursive: true);
  });

  DriveBackupService buildService({
    int retained = DriveBackupService.defaultRetainedSnapshots,
    DateTime Function()? now,
  }) {
    return DriveBackupService(
      database: database,
      client: client,
      databasePath: dbPath,
      workingDirectory: dir.path,
      deviceId: 'device-abcdef123456',
      retainedSnapshots: retained,
      now: now,
    );
  }

  group('backupNow', () {
    test('uploads a consistent snapshot of the live database', () async {
      final service = buildService(now: () => DateTime.utc(2026, 8, 13, 9, 15));

      final result = await service.backupNow();

      expect(result.isSuccess, isTrue, reason: '${result.failureOrNull}');
      expect(client.uploaded, hasLength(1));

      // The uploaded bytes must be a complete, openable database containing
      // what the live database held — that is the whole point of VACUUM INTO
      // over copying the file.
      final uploadedBytes = client.contents.values.single;
      final restoredPath = p.join(dir.path, 'roundtrip.sqlite');
      await File(restoredPath).writeAsBytes(uploadedBytes);
      final copy = openFileDatabase(restoredPath);
      expect(await productNames(copy), <String>['Original']);
      await copy.close();
    });

    test(
      'names the snapshot with timestamp, schema version and device',
      () async {
        final service = buildService(
          now: () => DateTime.utc(2026, 8, 13, 9, 15, 30),
        );

        await service.backupNow();

        expect(
          client.uploaded.single,
          'ofm-20260813T091530Z-v$kSchemaVersion-deviceab.sqlite',
        );
      },
    );

    test('does not leave the staging file behind', () async {
      final service = buildService();

      await service.backupNow();

      expect(
        File(p.join(dir.path, DriveBackupService.stagingFileName)).existsSync(),
        isFalse,
      );
    });

    test('maps an offline upload onto a network failure', () async {
      client.failure = const DriveApiException('No route to host');
      final service = buildService();

      final result = await service.backupNow();

      expect(result.failureOrNull?.cause, DriveFailureReason.network);
    });

    test('maps a full Drive onto a quota failure', () async {
      client.failure = const DriveApiException(
        'The user has exceeded their Drive storage quota',
        statusCode: 403,
      );
      final service = buildService();

      final result = await service.backupNow();

      expect(result.failureOrNull?.cause, DriveFailureReason.quota);
    });
  });

  group('retention', () {
    test('keeps the newest N snapshots and deletes the rest', () async {
      for (var day = 1; day <= 8; day++) {
        client.seed(
          DriveSnapshotNaming.buildFileName(
            createdAt: DateTime.utc(2026, 8, day),
            schemaVersion: kSchemaVersion,
            deviceId: 'device-abcdef123456',
          ),
        );
      }
      final service = buildService(
        retained: 3,
        now: () => DateTime.utc(2026, 8, 20),
      );

      await service.backupNow();

      final remaining = (await client.listSnapshots())
          .map((s) => s.name)
          .toList();
      expect(remaining, hasLength(3));
      // The just-uploaded one plus the two most recent pre-existing ones.
      expect(remaining.first, contains('20260820'));
      expect(remaining[1], contains('20260808'));
      expect(remaining[2], contains('20260807'));
    });

    test('keeps everything when under the retention limit', () async {
      client.seed(
        DriveSnapshotNaming.buildFileName(
          createdAt: DateTime.utc(2026, 8),
          schemaVersion: kSchemaVersion,
          deviceId: 'device-abcdef123456',
        ),
      );
      final service = buildService(retained: 5);

      await service.backupNow();

      expect(client.deleted, isEmpty);
      expect(await client.listSnapshots(), hasLength(2));
    });

    test('ignores files it does not recognize as snapshots', () async {
      // Something else living in appDataFolder must never be deleted by
      // retention, however old it looks.
      client.seed('some-other-app-file.json');
      for (var day = 1; day <= 6; day++) {
        client.seed(
          DriveSnapshotNaming.buildFileName(
            createdAt: DateTime.utc(2026, 8, day),
            schemaVersion: kSchemaVersion,
            deviceId: 'device-abcdef123456',
          ),
        );
      }
      final service = buildService(retained: 2);

      await service.backupNow();

      final survivors = client.snapshots.values.map((s) => s.name);
      expect(survivors, contains('some-other-app-file.json'));
    });
  });

  group('restore', () {
    /// Replaces the live database with [snapshot], reopening as the app does.
    Future<Result<void>> runRestore(
      DriveBackupService service,
      DriveSnapshot snapshot, {
      bool failReopen = false,
    }) {
      return service.restore(
        snapshot,
        beforeSwap: () async {
          await database.close();
        },
        afterSwap: () async {
          if (failReopen) {
            // Simulates the app being unable to bring the restored database
            // up: the last line of defence before the user loses their data.
            throw StateError('reopen failed');
          }
          database = openFileDatabase(dbPath);
          await database.appSettingsDao.ensureSettings();
        },
      );
    }

    /// Seeds Drive with a valid snapshot whose marker product is [marker].
    Future<DriveSnapshot> seedValidSnapshot(String marker) async {
      final path = p.join(dir.path, 'seed-$marker.sqlite');
      await buildDatabaseFile(path, marker);
      final bytes = await File(path).readAsBytes();
      await File(path).delete();
      return client.seed(
        DriveSnapshotNaming.buildFileName(
          createdAt: DateTime.utc(2026, 8, 10),
          schemaVersion: kSchemaVersion,
          deviceId: 'other-device',
        ),
        bytes: bytes,
      );
    }

    test('replaces the local database with the snapshot contents', () async {
      final snapshot = await seedValidSnapshot('FromBackup');
      final service = buildService();

      final result = await runRestore(service, snapshot);

      expect(result.isSuccess, isTrue, reason: '${result.failureOrNull}');
      expect(await productNames(database), <String>['FromBackup']);
    });

    test('discards the safety copy only after a successful reopen', () async {
      final snapshot = await seedValidSnapshot('FromBackup');
      final service = buildService();

      await runRestore(service, snapshot);

      expect(service.swapper.safetyFile.existsSync(), isFalse);
      expect(
        File(p.join(dir.path, DriveBackupService.incomingFileName))
            .existsSync(),
        isFalse,
      );
    });

    test(
      'a corrupted download leaves the original database untouched',
      () async {
        final snapshot = await seedValidSnapshot('FromBackup');
        // The download succeeds but delivers rubbish — a truncated transfer, or
        // an error page saved as the file.
        client.downloadOverride = Uint8List.fromList(
          'this is definitely not a database'.codeUnits,
        );
        final service = buildService();

        final result = await runRestore(service, snapshot);

        expect(
          result.failureOrNull?.cause,
          DriveFailureReason.corruptedSnapshot,
        );
        // Never closed, because validation rejected the candidate before the
        // swap sequence began.
        expect(await productNames(database), <String>['Original']);
      },
    );

    test('a snapshot from a newer schema is refused before any swap', () async {
      final path = p.join(dir.path, 'future.sqlite');
      await buildDatabaseFile(path, 'FromTheFuture');
      final raw = sqlite3.open(path);
      raw.execute('PRAGMA user_version = ${kSchemaVersion + 1}');
      raw.close();
      final snapshot = client.seed(
        DriveSnapshotNaming.buildFileName(
          createdAt: DateTime.utc(2026, 8, 11),
          schemaVersion: kSchemaVersion + 1,
          deviceId: 'newer-device',
        ),
        bytes: await File(path).readAsBytes(),
      );
      await File(path).delete();
      final service = buildService();

      final result = await runRestore(service, snapshot);

      expect(
        result.failureOrNull?.cause,
        DriveFailureReason.incompatibleSchema,
      );
      expect(await productNames(database), <String>['Original']);
      expect(service.swapper.safetyFile.existsSync(), isFalse);
    });

    test('a failed download leaves the original database untouched', () async {
      final snapshot = await seedValidSnapshot('FromBackup');
      client.downloadFailure = const DriveApiException('Connection reset');
      final service = buildService();

      final result = await runRestore(service, snapshot);

      expect(result.failureOrNull?.cause, DriveFailureReason.network);
      expect(await productNames(database), <String>['Original']);
    });

    // The single most important test in T11: the restore got far enough to
    // replace the file, and *then* the app could not bring the database up.
    // The user must end up with their original data, not with nothing.
    test(
      'a failure after the swap rolls back to the original database',
      () async {
        final snapshot = await seedValidSnapshot('FromBackup');
        final service = buildService();

        final result = await runRestore(service, snapshot, failReopen: true);

        expect(result.isFailure, isTrue);

        // The file on disk must be the original database, complete and
        // openable — not the restored one, and above all not missing.
        expect(File(dbPath).existsSync(), isTrue);
        final reopened = openFileDatabase(dbPath);
        expect(await productNames(reopened), <String>[
          'Original',
        ], reason: 'the user must get their own data back, not the snapshot');
        await reopened.close();

        // And no debris that would confuse the next launch.
        expect(service.swapper.safetyFile.existsSync(), isFalse);
        expect(
          File(p.join(dir.path, DriveBackupService.incomingFileName))
              .existsSync(),
          isFalse,
        );

        // Reopen for the tearDown to close.
        database = openFileDatabase(dbPath);
      },
    );
  });
}
