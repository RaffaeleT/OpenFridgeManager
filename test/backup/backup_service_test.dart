import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/core/result.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/db/migrations/schema_migrations.dart';
import 'package:open_fridge_manager/data/backup/backup_failure_reason.dart';
import 'package:open_fridge_manager/data/backup/backup_service.dart';
import 'package:open_fridge_manager/data/backup/backup_snapshot.dart';
import 'package:open_fridge_manager/data/backup/backup_storage_client.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import 'backup_test_support.dart';
import 'fake_backup_storage_client.dart';

void main() {
  late Directory dir;
  late String dbPath;
  late FakeBackupStorageClient client;
  late AppDatabase database;

  setUp(() async {
    dir = createTempDir('backup');
    dbPath = databasePathIn(dir);
    client = FakeBackupStorageClient();
    database = openFileDatabase(dbPath);
    await database.appSettingsDao.ensureSettings();
    await insertMarkerProduct(database, 'Original');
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
        File(p.join(dir.path, BackupService.stagingFileName)).existsSync(),
        isFalse,
      );
    });

    test('reports an unclassifiable storage failure as unexpected rather than '
        'guessing a reason', () async {
      // What the SAF plugins actually deliver: one opaque `PluginError` whose
      // message is raw Java exception text. `saf_util` 3.1.0 and `saf_stream`
      // 4.0.1 use that single code for a revoked grant, a deleted folder and
      // a full disk alike, so nothing may be inferred from it. Guessing
      // `permissionRevoked` here would send the user off to re-grant a
      // permission they never lost.
      client.uploadFailure = const BackupStorageException(
        'Failed to upload snapshot: PlatformException(PluginError, '
        'write failed: ENOSPC (No space left on device), null, null)',
      );
      final service = buildService();

      final result = await service.backupNow();

      expect(result.failureOrNull?.cause, BackupFailureReason.unexpected);
      // The detail still survives for the log even though it is unclassified.
      expect(result.failureOrNull?.message, contains('ENOSPC'));
    });

    test('verifies the persisted permission before doing any work', () async {
      final service = buildService();

      await service.backupNow();

      // Asked before acting: the only reliable way to tell a revoked grant
      // apart from any other failure, given the plugins' single error code.
      expect(client.permissionChecks, 1);
    });
  });

  // A SAF grant survives reboots, but it is dropped when the user clears the
  // app's data, reinstalls, or deletes/moves the chosen folder. The stored URI
  // is therefore never proof of access.
  group('revoked permission', () {
    test('backupNow reports permissionRevoked, not an opaque error', () async {
      client.writePermission = false;
      final service = buildService();

      final result = await service.backupNow();

      expect(
        result.failureOrNull?.cause,
        BackupFailureReason.permissionRevoked,
      );
    });

    test('a revoked grant costs the user nothing', () async {
      client.writePermission = false;
      final service = buildService();

      final result = await service.backupNow();

      expect(result.isFailure, isTrue);
      // The local database is the user's only copy at this point: a failed
      // backup must leave it exactly as it was. This is why the permission
      // check runs before `VACUUM INTO` rather than after.
      expect(await productNames(database), <String>['Original']);
      expect(File(dbPath).existsSync(), isTrue);
      // Nothing uploaded, nothing pruned, no staging debris left behind in the
      // database's own directory.
      expect(client.uploaded, isEmpty);
      expect(client.deleted, isEmpty);
      expect(
        File(p.join(dir.path, BackupService.stagingFileName)).existsSync(),
        isFalse,
      );
    });

    test('does not prune existing snapshots when the grant is gone', () async {
      for (var day = 1; day <= 8; day++) {
        client.seed(
          BackupSnapshotNaming.buildFileName(
            createdAt: DateTime.utc(2026, 8, day),
            schemaVersion: kSchemaVersion,
            deviceId: 'device-abcdef123456',
          ),
        );
      }
      client.writePermission = false;
      final service = buildService(retained: 2);

      await service.backupNow();

      // Retention runs only after a *successful* upload. A backup that never
      // happened must not shrink the user's history.
      expect(client.deleted, isEmpty);
      expect(await client.listSnapshots(), hasLength(8));
    });

    test('a probe that fails is unexpected, not a revoked grant', () async {
      // "The grant is gone" and "I could not find out" are different facts
      // with different remedies; conflating them tells the user to re-pick a
      // folder because a document provider hiccuped.
      client.permissionProbeFailure = StateError('provider died');
      final service = buildService();

      final result = await service.backupNow();

      expect(result.failureOrNull?.cause, BackupFailureReason.unexpected);
      expect(await productNames(database), <String>['Original']);
    });
  });

  group('classified storage errors (ADR-11)', () {
    test(
      'an unclassified probe failure (SAF, kind null) is still unexpected',
      () async {
        client.permissionProbeFailure = const BackupStorageException('opaque');

        final result = await buildService().backupNow();

        expect(result.failureOrNull?.cause, BackupFailureReason.unexpected);
      },
    );

    test('a probe that needs authorization is authorizationRequired, and no '
        'snapshot is made', () async {
      client.permissionProbeFailure = const BackupStorageException(
        'no token',
        kind: BackupStorageErrorKind.authorizationRequired,
      );

      final result = await buildService().backupNow();

      expect(
        result.failureOrNull?.cause,
        BackupFailureReason.authorizationRequired,
      );
      expect(client.uploaded, isEmpty);
    });

    test(
      'an upload rejected for authorization is authorizationRequired',
      () async {
        client.uploadFailure = const BackupStorageException(
          'rejected',
          kind: BackupStorageErrorKind.authorizationRequired,
        );

        final result = await buildService().backupNow();

        expect(
          result.failureOrNull?.cause,
          BackupFailureReason.authorizationRequired,
        );
      },
    );

    test('other kinds stay unexpected', () async {
      for (final kind in [
        BackupStorageErrorKind.network,
        BackupStorageErrorKind.quotaExceeded,
        BackupStorageErrorKind.notFound,
      ]) {
        client.uploadFailure = BackupStorageException('x', kind: kind);

        final result = await buildService().backupNow();

        expect(
          result.failureOrNull?.cause,
          BackupFailureReason.unexpected,
          reason: '$kind',
        );
      }
    });
  });

  group('retention', () {
    test('keeps the newest N snapshots and deletes the rest', () async {
      for (var day = 1; day <= 8; day++) {
        client.seed(
          BackupSnapshotNaming.buildFileName(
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
        BackupSnapshotNaming.buildFileName(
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

    /// Seeds [count] recognizable snapshots, one per day from 2026-08-01.
    void seedSnapshots(int count) {
      for (var day = 1; day <= count; day++) {
        client.seed(
          BackupSnapshotNaming.buildFileName(
            createdAt: DateTime.utc(2026, 8, day),
            schemaVersion: kSchemaVersion,
            deviceId: 'device-abcdef123456',
          ),
        );
      }
    }

    // `0` is the "keep everything" sentinel documented on
    // `app_settings.retained_snapshots`, not a literal count. Read literally it
    // would delete every backup the user has — the worst possible bug in this
    // file — so it is checked here against a folder that is well over any
    // plausible window.
    test('retention 0 keeps everything and deletes nothing', () async {
      seedSnapshots(12);
      final service = buildService(
        retained: 0,
        now: () => DateTime.utc(2026, 8, 20),
      );

      final result = await service.backupNow();

      expect(result.isSuccess, isTrue, reason: '${result.failureOrNull}');
      expect(client.deleted, isEmpty);
      // The twelve seeded plus the one just uploaded.
      expect(await client.listSnapshots(), hasLength(13));
    });

    test('retention 1 keeps exactly the newest snapshot', () async {
      seedSnapshots(6);
      final service = buildService(
        retained: 1,
        now: () => DateTime.utc(2026, 8, 20),
      );

      await service.backupNow();

      final remaining = (await client.listSnapshots())
          .map((s) => s.name)
          .toList();
      expect(remaining, hasLength(1));
      // The one just uploaded, not one of the six older ones.
      expect(remaining.single, contains('20260820'));
    });

    test('retention 10 keeps exactly ten of fifteen snapshots', () async {
      seedSnapshots(15);
      final service = buildService(
        retained: 10,
        now: () => DateTime.utc(2026, 8, 20),
      );

      await service.backupNow();

      final remaining = (await client.listSnapshots())
          .map((s) => s.name)
          .toList();
      expect(remaining, hasLength(10));
      // Newest first: the upload, then 08-15 down to 08-07.
      expect(remaining.first, contains('20260820'));
      expect(remaining.last, contains('20260807'));
      expect(client.deleted, hasLength(6));
    });

    test('ignores files it does not recognize as snapshots', () async {
      // The backup folder belongs to the *user* and may hold anything else they
      // keep there. Deleting a file this app cannot identify would mean an app
      // asked only to store its own backups destroying someone's documents, so
      // this is a hard requirement, not a nicety.
      const foreign = <String>[
        'some-other-app-file.json',
        'tax-return-2025.pdf',
        // Close to the convention but not it. Every one of these is a name this
        // app's `buildFileName` cannot emit, so none is ours to delete.
        'backup-20260801T000000Z-v2-deviceab.sqlite', // wrong prefix
        'ofm-not-a-timestamp-v2-deviceab.sqlite', // unparseable stamp
        'ofm-20260801T000000Z-v2-deviceab.sqlite.bak', // wrong extension
        'ofm-20260899T000000Z-v2-deviceab.sqlite', // impossible date
        'ofm-20260801T000000Z-v0-deviceab.sqlite', // no such schema version
        'ofm-20260801T000000Z-v2-.sqlite', // empty device id
        'ofm-20260801T000000Z-v2-toolongdeviceid.sqlite', // over 8 chars
        // The important one: what a file manager names a duplicate. A user who
        // copies a snapshot is deliberately protecting it from rotation, and
        // deleting that copy would defeat the exact thing they did to stay safe.
        'ofm-20260801T000000Z-v2-deviceab (copy).sqlite',
        'ofm-20260801T000000Z-v2-deviceab (1).sqlite',
      ];
      for (final name in foreign) {
        client.seed(name);
      }
      seedSnapshots(6);
      final service = buildService(
        retained: 2,
        now: () => DateTime.utc(2026, 8, 20),
      );

      await service.backupNow();

      // Not one of them was deleted...
      final survivors = client.snapshots.values.map((s) => s.name).toSet();
      for (final name in foreign) {
        expect(
          survivors,
          contains(name),
          reason: 'retention must never delete an unrecognized file: $name',
        );
      }
      // ...and none was ever visible to retention or to the restore picker in
      // the first place, which is what makes the guarantee structural rather
      // than dependent on a comparison inside the pruning loop.
      final listed = (await service.listSnapshots()).valueOrNull!;
      expect(listed.map((s) => s.name), isNot(anyElement(isIn(foreign))));
      // Only real snapshots were pruned, and only down to the window.
      expect(listed, hasLength(2));
    });

    // The property that makes the guarantee above checkable rather than a list
    // of examples: `parse` recognizes a name if and only if `buildFileName`
    // could have written it. Every name outside that set belongs to someone
    // else and must stay invisible to retention.
    test('parse accepts exactly what buildFileName produces', () {
      for (final deviceId in <String>[
        'device-abcdef123456',
        'abc',
        'ABCDEF12',
        '', // sanitizes to 'unknown'
        '----', // ditto
      ]) {
        final name = BackupSnapshotNaming.buildFileName(
          createdAt: DateTime.utc(2026, 8, 13, 9, 15, 30),
          schemaVersion: kSchemaVersion,
          deviceId: deviceId,
        );
        final parsed = BackupSnapshotNaming.parse(name);
        expect(
          parsed,
          isNotNull,
          reason: 'must round-trip its own output for deviceId "$deviceId"',
        );
        expect(parsed!.createdAt, DateTime.utc(2026, 8, 13, 9, 15, 30));
        expect(parsed.schemaVersion, kSchemaVersion);
      }
    });
  });

  group('restore', () {
    /// Replaces the live database with [snapshot], reopening as the app does.
    Future<Result<void>> runRestore(
      BackupService service,
      BackupSnapshot snapshot, {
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

    /// Seeds storage with a valid snapshot whose marker product is [marker].
    Future<BackupSnapshot> seedValidSnapshot(String marker) async {
      final path = p.join(dir.path, 'seed-$marker.sqlite');
      await buildDatabaseFile(path, marker);
      final bytes = await File(path).readAsBytes();
      await File(path).delete();
      return client.seed(
        BackupSnapshotNaming.buildFileName(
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
        File(p.join(dir.path, BackupService.incomingFileName)).existsSync(),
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
          BackupFailureReason.corruptedSnapshot,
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
        BackupSnapshotNaming.buildFileName(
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
        BackupFailureReason.incompatibleSchema,
      );
      expect(await productNames(database), <String>['Original']);
      expect(service.swapper.safetyFile.existsSync(), isFalse);
    });

    test('a failed download leaves the original database untouched', () async {
      final snapshot = await seedValidSnapshot('FromBackup');
      // The snapshot is still in the folder, so the failure is genuinely
      // unclassifiable and must stay `unexpected` rather than being reported as
      // a missing snapshot.
      client.downloadFailure = const BackupStorageException(
        'Failed to download snapshot: PlatformException(PluginError, '
        'read failed: EIO, null, null)',
      );
      final service = buildService();

      final result = await runRestore(service, snapshot);

      expect(result.failureOrNull?.cause, BackupFailureReason.unexpected);
      expect(await productNames(database), <String>['Original']);
    });

    test('a snapshot deleted between listing and restoring is reported as '
        'snapshotNotFound', () async {
      final snapshot = await seedValidSnapshot('FromBackup');
      // Exactly what another device's retention pass does: the user picked
      // this snapshot from a list that was accurate when it was drawn, and it
      // is gone by the time they confirm. An ordinary outcome that deserves a
      // plain explanation, not a generic error.
      client.snapshots.remove(snapshot.uri);
      client.contents.remove(snapshot.uri);
      client.downloadFailure = const BackupStorageException(
        'Failed to download snapshot: PlatformException(PluginError, '
        'java.io.FileNotFoundException: No such file or directory, null)',
      );
      final service = buildService();

      final result = await runRestore(service, snapshot);

      expect(result.failureOrNull?.cause, BackupFailureReason.snapshotNotFound);
      expect(await productNames(database), <String>['Original']);
    });

    test('an unconfirmable download failure stays unexpected, not '
        'snapshotNotFound', () async {
      final snapshot = await seedValidSnapshot('FromBackup');
      client.downloadFailure = const BackupStorageException('opaque');
      // The folder itself cannot be read, so "is the snapshot still there?"
      // has no answer. Claiming it was deleted would tell the user a backup
      // they may well still have is gone.
      client.listFailure = const BackupStorageException('cannot list');
      final service = buildService();

      final result = await runRestore(service, snapshot);

      expect(result.failureOrNull?.cause, BackupFailureReason.unexpected);
      expect(await productNames(database), <String>['Original']);
    });

    // Anyone who used the previous build has v1 snapshots in their folder. The
    // app is now at v2, and `SnapshotValidator` rejects only `user_version >
    // kSchemaVersion` — never `<` — precisely so those stay restorable and get
    // migrated forward on reopen. If this ever fails, an upgrade silently
    // orphaned every backup a user already had.
    test('restores a v1 snapshot on a v2 app and migrates it', () async {
      final path = p.join(dir.path, 'v1-snapshot.sqlite');
      buildV1DatabaseFile(path, 'FromV1Backup');
      final bytes = await File(path).readAsBytes();
      await File(path).delete();

      final snapshot = client.seed(
        BackupSnapshotNaming.buildFileName(
          createdAt: DateTime.utc(2026, 7, 20),
          schemaVersion: 1,
          deviceId: 'v1-device',
        ),
        bytes: bytes,
      );
      expect(snapshot.schemaVersion, 1, reason: 'the fixture must declare v1');

      final service = buildService();
      final result = await runRestore(service, snapshot);

      expect(result.isSuccess, isTrue, reason: '${result.failureOrNull}');
      // The v1 data is there...
      expect(await productNames(database), <String>['FromV1Backup']);
      // ...and it was migrated forward on reopen rather than left at v1.
      final version = await database
          .customSelect('PRAGMA user_version')
          .getSingle();
      expect(version.read<int>('user_version'), kSchemaVersion);
      // The v2-only columns the migration adds are now readable, which is the
      // real proof the upgrade ran: `retained_snapshots` defaults to 5, not to
      // the `0` sentinel that would mean "never prune".
      final settings = await database.appSettingsDao.findSettings();
      expect(settings, isNotNull);
      expect(settings!.backupFolderUri, isNull);
      expect(settings.retainedSnapshots, 5);
      // The restore committed: no safety copy, no staged download.
      expect(service.swapper.safetyFile.existsSync(), isFalse);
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
          File(p.join(dir.path, BackupService.incomingFileName)).existsSync(),
          isFalse,
        );

        // Reopen for the tearDown to close.
        database = openFileDatabase(dbPath);
      },
    );
  });
}
