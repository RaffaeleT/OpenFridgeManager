import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:open_fridge_manager/data/backup/backup_storage_client.dart';
import 'package:open_fridge_manager/data/backup/drive_backup_storage_client.dart';
import 'package:path/path.dart' as p;

import 'backup_test_support.dart';
import 'fake_drive_server.dart';

const String _older = 'ofm-20260801T000000Z-v4-deviceab.sqlite';
const String _newer = 'ofm-20260802T000000Z-v4-deviceab.sqlite';
const String _newest = 'ofm-20260803T000000Z-v4-deviceab.sqlite';

Matcher _storageError(BackupStorageErrorKind? kind) =>
    isA<BackupStorageException>().having((e) => e.kind, 'kind', kind);

void main() {
  late FakeDriveServer server;
  late RotatingTokens tokens;
  late FakeDriveFile folder;
  late Directory dir;

  setUp(() {
    server = FakeDriveServer();
    tokens = RotatingTokens();
    final app = server.addFolder(
      DriveBackupFolderResolver.appFolderName,
      appProperties: {
        DriveBackupFolderResolver.roleKey:
            DriveBackupFolderResolver.appFolderRole,
      },
    );
    folder = server.addFolder(
      DriveBackupFolderResolver.backupFolderName,
      parent: app.id,
      appProperties: {
        DriveBackupFolderResolver.roleKey:
            DriveBackupFolderResolver.backupFolderRole,
      },
    );
    dir = createTempDir('drive-client');
    addTearDown(() => dir.deleteSync(recursive: true));
  });

  DriveBackupStorageClient buildClient({String? folderId}) =>
      DriveBackupStorageClient(
        tokens: tokens,
        folderId: folderId ?? folder.id,
        httpClientFactory: server.client,
      );

  File writeFile(String name, int length) {
    final file = File(p.join(dir.path, name));
    file.writeAsBytesSync(
      Uint8List.fromList(List<int>.generate(length, (i) => i % 251)),
    );
    return file;
  }

  group('listSnapshots', () {
    test(
      'lists only recognizable snapshots of the folder, newest first',
      () async {
        server.addFile(_older, parent: folder.id);
        server.addFile(_newest, parent: folder.id);
        server.addFile(_newer, parent: folder.id);
        // Must all stay invisible: a user's copy, a foreign file, a trashed
        // snapshot, a subfolder named like a snapshot, a snapshot elsewhere.
        server.addFile(
          'ofm-20260804T000000Z-v4-deviceab (copy).sqlite',
          parent: folder.id,
        );
        server.addFile('notes.txt', parent: folder.id);
        server
                .addFile(
                  'ofm-20260805T000000Z-v4-deviceab.sqlite',
                  parent: folder.id,
                )
                .trashed =
            true;
        server.addFolder(
          'ofm-20260806T000000Z-v4-deviceab.sqlite',
          parent: folder.id,
        );
        server.addFile(
          'ofm-20260807T000000Z-v4-deviceab.sqlite',
          parent: 'root',
        );

        final snapshots = await buildClient().listSnapshots();

        expect(snapshots.map((s) => s.name), [_newest, _newer, _older]);
        final newest = snapshots.first;
        expect(
          server.files[newest.uri]!.name,
          _newest,
          reason: 'uri is the id',
        );
        expect(newest.schemaVersion, 4);
        expect(newest.deviceId, 'deviceab');
        expect(newest.sizeBytes, 3);
      },
    );

    test('follows nextPageToken across pages', () async {
      server.maxPageSize = 2;
      for (var day = 1; day <= 5; day++) {
        server.addFile(
          'ofm-202608${day.toString().padLeft(2, '0')}T000000Z-v4-dev.sqlite',
          parent: folder.id,
        );
      }

      final snapshots = await buildClient().listSnapshots();

      expect(snapshots, hasLength(5));
      expect(
        server.log.where((l) => l.startsWith('GET /drive/v3/files?')),
        hasLength(3),
      );
    });

    test('queries by parent id only, never the whole Drive', () async {
      await buildClient().listSnapshots();

      final query = Uri.parse('https://x/${server.log.single.split(' ').last}')
          .queryParameters['q']!;
      expect(query, contains("'${folder.id}' in parents"));
      expect(query, contains('trashed = false'));
    });
  });

  group('uploadSnapshot', () {
    test('uploads through a resumable session into the folder', () async {
      final file = writeFile('staging.sqlite', 5000);

      final snapshot = await buildClient().uploadSnapshot(
        fileName: _newest,
        file: file,
      );

      final stored = server.files[snapshot.uri]!;
      expect(stored.name, _newest);
      expect(stored.parents, [folder.id]);
      expect(stored.mimeType, DriveBackupStorageClient.snapshotMimeType);
      expect(stored.bytes, file.readAsBytesSync());
      expect(snapshot.name, _newest);
      expect(snapshot.sizeBytes, 5000);
      expect(snapshot.schemaVersion, 4);
      expect(server.sessionsStarted, 1);
    });

    test('a 401 on the data PUT clears the token and retries once with a new '
        'request on the same session', () async {
      final file = writeFile('staging.sqlite', 4000);
      server.uploadFaults.add(UploadFault.unauthorized);

      final snapshot = await buildClient().uploadSnapshot(
        fileName: _newest,
        file: file,
      );

      expect(server.files[snapshot.uri]!.bytes, file.readAsBytesSync());
      expect(tokens.cleared, ['token-1']);
      expect(server.sessionsStarted, 1);
      // The retry carried the fresh token.
      expect(server.authorizations.last, 'Bearer token-2');
    });

    test(
      'a second 401 is authorizationRequired, not a third attempt',
      () async {
        final file = writeFile('staging.sqlite', 4000);
        server.uploadFaults.addAll([
          UploadFault.unauthorized,
          UploadFault.unauthorized,
        ]);

        await expectLater(
          buildClient().uploadSnapshot(fileName: _newest, file: file),
          throwsA(_storageError(BackupStorageErrorKind.authorizationRequired)),
        );
        expect(server.childrenOf(folder.id), isEmpty);
      },
    );

    test('resumes from the stored offset after a dropped connection', () async {
      final file = writeFile('staging.sqlite', 10000);
      server.uploadFaults.add(UploadFault.dropAfterHalf);

      final snapshot = await buildClient().uploadSnapshot(
        fileName: _newest,
        file: file,
      );

      expect(server.files[snapshot.uri]!.bytes, file.readAsBytesSync());
      expect(server.sessionsStarted, 1);
      expect(
        server.log.where((l) => l.startsWith('PUT ')),
        hasLength(3),
        reason: 'data, status query, resumed data',
      );
    });

    test('resumes after a 5xx', () async {
      final file = writeFile('staging.sqlite', 10000);
      server.uploadFaults.add(UploadFault.serverErrorAfterHalf);

      final snapshot = await buildClient().uploadSnapshot(
        fileName: _newest,
        file: file,
      );

      expect(server.files[snapshot.uri]!.bytes, file.readAsBytesSync());
    });

    test('gives up after the attempt limit', () async {
      final file = writeFile('staging.sqlite', 10000);
      server.uploadFaults.addAll(List.filled(5, UploadFault.dropAfterHalf));

      await expectLater(
        buildClient().uploadSnapshot(fileName: _newest, file: file),
        throwsA(_storageError(BackupStorageErrorKind.network)),
      );
    });

    test('a full Drive is quotaExceeded', () async {
      final file = writeFile('staging.sqlite', 100);
      server
        ..forcedStatus = 403
        ..forcedReason = 'storageQuotaExceeded';

      await expectLater(
        buildClient().uploadSnapshot(fileName: _newest, file: file),
        throwsA(_storageError(BackupStorageErrorKind.quotaExceeded)),
      );
    });
  });

  group('downloadSnapshot', () {
    test('streams the content into the destination', () async {
      final source = server.addFile(
        _newest,
        parent: folder.id,
        bytes: List<int>.generate(3000, (i) => i % 7),
      );
      final destination = File(p.join(dir.path, 'nested', 'incoming.sqlite'));

      await buildClient().downloadSnapshot(
        uri: source.id,
        destination: destination,
      );

      expect(destination.readAsBytesSync(), source.bytes);
    });

    test(
      'a 401 is retried by the authorized client with a new token',
      () async {
        final source = server.addFile(_newest, parent: folder.id);
        server.revokedTokens.add('token-1');
        final destination = File(p.join(dir.path, 'incoming.sqlite'));

        await buildClient().downloadSnapshot(
          uri: source.id,
          destination: destination,
        );

        expect(destination.readAsBytesSync(), source.bytes);
        expect(tokens.cleared, ['token-1']);
      },
    );

    test('a missing file is notFound', () async {
      await expectLater(
        buildClient().downloadSnapshot(
          uri: 'gone',
          destination: File(p.join(dir.path, 'incoming.sqlite')),
        ),
        throwsA(_storageError(BackupStorageErrorKind.notFound)),
      );
    });
  });

  group('deleteSnapshot', () {
    test('deletes the file', () async {
      final file = server.addFile(_older, parent: folder.id);

      await buildClient().deleteSnapshot(file.id);

      expect(server.files, isNot(contains(file.id)));
    });

    test('completes normally when the file is already gone', () async {
      await buildClient().deleteSnapshot('gone');
    });
  });

  group('hasWritePermission', () {
    test('true for an existing, writable folder', () async {
      expect(await buildClient().hasWritePermission(), isTrue);
    });

    test('false when the folder is trashed, missing or read-only', () async {
      folder.trashed = true;
      expect(await buildClient().hasWritePermission(), isFalse);

      folder
        ..trashed = false
        ..canAddChildren = false;
      expect(await buildClient().hasWritePermission(), isFalse);

      expect(
        await buildClient(folderId: 'missing').hasWritePermission(),
        isFalse,
      );
    });

    test(
      'no silent token is authorizationRequired, and nothing is sent',
      () async {
        tokens.available = false;

        await expectLater(
          buildClient().hasWritePermission(),
          throwsA(_storageError(BackupStorageErrorKind.authorizationRequired)),
        );
        expect(server.log, isEmpty);
      },
    );

    test('a token revoked for good is authorizationRequired', () async {
      server.revokedTokens.addAll(['token-1', 'token-2', 'token-3']);

      await expectLater(
        buildClient().hasWritePermission(),
        throwsA(_storageError(BackupStorageErrorKind.authorizationRequired)),
      );
      // One retry with a fresh token, as `AuthorizedHttpClient` promises; the
      // second 401 is final.
      expect(tokens.cleared, ['token-1']);
      expect(server.authorizations, ['Bearer token-1', 'Bearer token-2']);
    });

    test('a missing scope (403 insufficientPermissions) is '
        'authorizationRequired', () async {
      server
        ..forcedStatus = 403
        ..forcedReason = 'insufficientPermissions';

      await expectLater(
        buildClient().hasWritePermission(),
        throwsA(_storageError(BackupStorageErrorKind.authorizationRequired)),
      );
    });

    test('a 403 on the user\'s file permissions is not mistaken for a scope '
        'problem', () async {
      server
        ..forcedStatus = 403
        ..forcedReason = 'insufficientFilePermissions';

      await expectLater(
        buildClient().listSnapshots(),
        throwsA(_storageError(null)),
      );
    });

    test('a dropped connection is network', () async {
      server.networkFailure = http.ClientException('offline');

      await expectLater(
        buildClient().hasWritePermission(),
        throwsA(_storageError(BackupStorageErrorKind.network)),
      );
    });
  });

  group('DriveBackupFolderResolver', () {
    late FakeDriveServer empty;

    setUp(() => empty = FakeDriveServer());

    DriveBackupFolderResolver resolver(FakeDriveServer on) =>
        DriveBackupFolderResolver(tokens: tokens, httpClientFactory: on.client);

    test(
      'creates Open Fridge Manager/Backup, marked by appProperties',
      () async {
        final id = await resolver(empty).ensureBackupFolder();

        final backup = empty.files[id]!;
        expect(backup.name, 'Backup');
        expect(backup.isFolder, isTrue);
        expect(backup.appProperties, {'ofmRole': 'backupFolder'});
        final app = empty.files[backup.parents.single]!;
        expect(app.name, 'Open Fridge Manager');
        expect(app.parents, ['root']);
        expect(app.appProperties, {'ofmRole': 'appFolder'});
      },
    );

    test('finds the existing folders instead of creating new ones', () async {
      final first = await resolver(empty).ensureBackupFolder();
      final second = await resolver(empty).ensureBackupFolder();

      expect(second, first);
      expect(empty.files.values.where((f) => f.isFolder), hasLength(2));
    });

    test('keeps a still-usable known folder without searching', () async {
      final id = await resolver(server)
          .ensureBackupFolder(knownFolderId: folder.id);

      expect(id, folder.id);
      expect(server.log, hasLength(1));
    });

    test('replaces a trashed known folder', () async {
      folder.trashed = true;

      final id = await resolver(server)
          .ensureBackupFolder(knownFolderId: folder.id);

      expect(id, isNot(folder.id));
      expect(server.files[id]!.trashed, isFalse);
    });

    test('ignores a same-name folder without the marker', () async {
      final impostor = empty.addFolder('Open Fridge Manager');

      final id = await resolver(empty).ensureBackupFolder();

      expect(empty.files[id]!.parents.single, isNot(impostor.id));
    });

    test('picks the oldest when two devices created one each', () async {
      final app = empty.addFolder(
        'Open Fridge Manager',
        appProperties: {'ofmRole': 'appFolder'},
      );
      final oldest = empty.addFolder(
        'Backup',
        parent: app.id,
        appProperties: {'ofmRole': 'backupFolder'},
      );
      empty.addFolder(
        'Backup',
        parent: app.id,
        appProperties: {'ofmRole': 'backupFolder'},
      );

      expect(await resolver(empty).ensureBackupFolder(), oldest.id);
    });

    test('without a token it is authorizationRequired', () async {
      tokens.available = false;

      await expectLater(
        resolver(empty).ensureBackupFolder(),
        throwsA(_storageError(BackupStorageErrorKind.authorizationRequired)),
      );
    });
  });
}
