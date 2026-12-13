import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:open_fridge_manager/data/backup/drive_backup_storage_client.dart';
import 'package:open_fridge_manager/data/sync/drive_sync_transport.dart';
import 'package:open_fridge_manager/data/sync/sync_transport.dart';

import '../backup/fake_drive_server.dart';

Matcher _fails(SyncTransportFailure kind) =>
    throwsA(isA<SyncTransportException>().having((e) => e.kind, 'kind', kind));

/// `DriveSyncTransport` against the fake Drive (ADR-11, C4).
void main() {
  late FakeDriveServer server;
  late RotatingTokens tokens;
  late DriveSyncTransport transport;

  setUp(() {
    server = FakeDriveServer();
    tokens = RotatingTokens();
    transport = DriveSyncTransport(
      tokens: tokens,
      httpClientFactory: server.client,
    );
  });

  /// A transport whose every request is answered by [handler].
  DriveSyncTransport answering(
    Future<http.Response> Function(http.Request) handler, {
    Duration timeout = const Duration(seconds: 60),
  }) => DriveSyncTransport(
    tokens: tokens,
    httpClientFactory: () => MockClient(handler),
    requestTimeout: timeout,
  );

  group('operations', () {
    test('create puts a marked JSON file in the app folder', () async {
      final created = await transport.create('{"name":"Frigo è qui"}');

      final file = server.files[created.fileId]!;
      expect(file.name, 'Dispensa condivisa');
      expect(file.mimeType, 'application/json');
      expect(file.appProperties, {
        DriveBackupFolderResolver.roleKey: DriveSyncTransport.pantryFileRole,
      });
      final folder = server.files[file.parents.single]!;
      expect(folder.name, DriveBackupFolderResolver.appFolderName);
      expect(folder.parents, ['root']);
      expect(utf8.decode(file.bytes), '{"name":"Frigo è qui"}');
      expect(created.version, '${file.version}');
    });

    test('create reuses the app folder of the backup', () async {
      final folder = server.addFolder(
        DriveBackupFolderResolver.appFolderName,
        appProperties: {
          DriveBackupFolderResolver.roleKey:
              DriveBackupFolderResolver.appFolderRole,
        },
      );

      final created = await transport.create('{}');

      expect(server.files[created.fileId]!.parents, [folder.id]);
      expect(server.files.values.where((f) => f.isFolder), hasLength(1));
    });

    test('upload overwrites and returns the new version', () async {
      final created = await transport.create('first');

      final version = await transport.upload(created.fileId, 'seconda è');

      expect(version, isNot(created.version));
      expect(await transport.fetchVersion(created.fileId), version);
      expect(await transport.download(created.fileId), 'seconda è');
      expect(
        server.files.values.where((f) => !f.isFolder),
        hasLength(1),
        reason: 'the same file, not a new one',
      );
    });

    test('fetchVersion sees a write made by someone else', () async {
      final created = await transport.create('{}');
      server.files[created.fileId]!.version += 1;

      expect(
        await transport.fetchVersion(created.fileId),
        isNot(created.version),
      );
    });

    test('only asks for files by id, never lists on the way', () async {
      final created = await transport.create('{}');
      server.log.clear();

      await transport.fetchVersion(created.fileId);
      await transport.download(created.fileId);
      await transport.upload(created.fileId, '{}');

      expect(
        server.log.where((l) => l.startsWith('GET /drive/v3/files?')),
        isEmpty,
      );
    });
  });

  group('errors', () {
    test('a missing file is notFound, for every operation', () async {
      const id = 'missing-file-id-000';
      await expectLater(
        transport.fetchVersion(id),
        _fails(SyncTransportFailure.notFound),
      );
      await expectLater(
        transport.download(id),
        _fails(SyncTransportFailure.notFound),
      );
      await expectLater(
        transport.upload(id, '{}'),
        _fails(SyncTransportFailure.notFound),
      );
    });

    test('a trashed file is notFound', () async {
      final created = await transport.create('{}');
      server.files[created.fileId]!.trashed = true;

      await expectLater(
        transport.fetchVersion(created.fileId),
        _fails(SyncTransportFailure.notFound),
      );
    });

    test('a malformed id never reaches the network', () async {
      await expectLater(
        transport.fetchVersion('../about'),
        _fails(SyncTransportFailure.notFound),
      );
      expect(server.log, isEmpty);
    });

    final statuses = <(int, String, SyncTransportFailure)>[
      (403, 'insufficientFilePermissions', SyncTransportFailure.accessDenied),
      (403, 'appNotAuthorizedToFile', SyncTransportFailure.accessDenied),
      (
        403,
        'insufficientPermissions',
        SyncTransportFailure.authorizationRequired,
      ),
      (403, 'userRateLimitExceeded', SyncTransportFailure.network),
      (403, 'storageQuotaExceeded', SyncTransportFailure.unexpected),
      (403, 'accessNotConfigured', SyncTransportFailure.unexpected),
      (429, 'rateLimitExceeded', SyncTransportFailure.network),
      (500, 'backendError', SyncTransportFailure.network),
      (400, 'badRequest', SyncTransportFailure.unexpected),
    ];
    for (final (status, reason, kind) in statuses) {
      test('HTTP $status $reason is ${kind.name}', () async {
        server
          ..forcedStatus = status
          ..forcedReason = reason;

        await expectLater(transport.fetchVersion('some-file-id'), _fails(kind));
      });
    }

    test('a missing scope announced in the header', () async {
      final refused = answering(
        (_) async => http.Response(
          '',
          403,
          headers: {'www-authenticate': 'Bearer error="insufficient_scope"'},
        ),
      );

      await expectLater(
        refused.fetchVersion('some-file-id'),
        _fails(SyncTransportFailure.authorizationRequired),
      );
    });

    test('a dropped connection is network', () async {
      server.networkFailure = http.ClientException('Connection reset');

      await expectLater(
        transport.fetchVersion('some-file-id'),
        _fails(SyncTransportFailure.network),
      );
      await expectLater(
        transport.create('{}'),
        _fails(SyncTransportFailure.network),
      );
    });

    test('a request that hangs times out as network', () async {
      final hanging = answering(
        (_) => Completer<http.Response>().future,
        timeout: const Duration(milliseconds: 20),
      );

      await expectLater(
        hanging.fetchVersion('some-file-id'),
        _fails(SyncTransportFailure.network),
      );
    });

    test('no silent token is authorizationRequired, with no request', () async {
      tokens.available = false;

      await expectLater(
        transport.fetchVersion('some-file-id'),
        _fails(SyncTransportFailure.authorizationRequired),
      );
      expect(server.log, isEmpty);
    });

    test('an incomplete upload session is network', () async {
      final expired = answering((request) async {
        if (request.url.queryParameters['upload_id'] == null) {
          return http.Response(
            '',
            200,
            headers: {
              'location': 'https://www.googleapis.com/upload/drive/v3/files?upload_id=s',
            },
          );
        }
        return http.Response('', 404);
      });

      await expectLater(
        expired.upload('some-file-id', '{}'),
        _fails(SyncTransportFailure.network),
      );
    });

    test('content that is not UTF-8 is not passed on', () async {
      final garbled = answering(
        (_) async => http.Response.bytes([0x7b, 0xff, 0x7d], 200),
      );

      await expectLater(
        garbled.download('some-file-id'),
        _fails(SyncTransportFailure.unexpected),
      );
    });
  });

  group('a 401', () {
    test('is retried once with a fresh token', () async {
      final created = await transport.create('{}');
      server.revokedTokens.add('token-1');

      expect(await transport.fetchVersion(created.fileId), created.version);
      expect(tokens.cleared, ['token-1']);
    });

    test('is retried also for the upload of the content', () async {
      final created = await transport.create('{}');
      server.uploadFaults.add(UploadFault.unauthorized);

      await transport.upload(created.fileId, 'new content');

      expect(await transport.download(created.fileId), 'new content');
      expect(tokens.cleared, ['token-1']);
    });

    test('twice is authorizationRequired, with no third attempt', () async {
      server.revokedTokens.addAll(['token-1', 'token-2']);

      await expectLater(
        transport.fetchVersion('some-file-id'),
        _fails(SyncTransportFailure.authorizationRequired),
      );
      expect(server.log, hasLength(2));
    });
  });
}
