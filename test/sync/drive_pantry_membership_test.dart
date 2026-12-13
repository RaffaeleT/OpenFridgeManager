import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/backup/backup_providers.dart';
import 'package:open_fridge_manager/data/backup/drive_backup_storage_client.dart';
import 'package:open_fridge_manager/data/google/google_auth_providers.dart';
import 'package:open_fridge_manager/data/google/google_auth_service.dart';
import 'package:open_fridge_manager/data/google/google_scopes.dart';
import 'package:open_fridge_manager/data/sync/drive_file_id.dart';
import 'package:open_fridge_manager/data/sync/drive_pantry_membership.dart';
import 'package:open_fridge_manager/data/sync/drive_sync_transport.dart';
import 'package:open_fridge_manager/data/sync/sync_providers.dart';
import 'package:open_fridge_manager/data/sync/sync_transport.dart';

import '../backup/fake_drive_server.dart';
import '../google/fake_google_auth_service.dart';

const GoogleAccount _account = GoogleAccount(id: '1', email: 'a@example.com');

Matcher _fails(SyncTransportFailure kind) =>
    throwsA(isA<SyncTransportException>().having((e) => e.kind, 'kind', kind));

/// The membership operations, the invitation code, the scope option and the
/// providers (ADR-11, C4).
void main() {
  late FakeDriveServer server;
  late FakeGoogleAuthService auth;

  setUp(() async {
    server = FakeDriveServer();
    auth = FakeGoogleAuthService(account: _account);
    await auth.connect();
  });

  DrivePantryMembership membership({List<String>? scopes}) =>
      DrivePantryMembership(
        auth: auth,
        scopes: scopes ?? defaultGoogleScopes,
        httpClientFactory: server.client,
      );

  Future<String> createPantry() async {
    final transport = DriveSyncTransport(
      tokens: auth,
      httpClientFactory: server.client,
    );
    return (await transport.create('{}')).fileId;
  }

  group('finding the own pantry', () {
    test('finds it by marker, wherever its name went', () async {
      final fileId = await createPantry();
      server.files[fileId]!.name = 'renamed by the user';
      final folder = server.files[fileId]!.parents.single;
      // Neither of these is a pantry.
      server.addFile('Dispensa condivisa', parent: folder);
      server.addFolder('Backup', parent: folder);

      final found = await membership().findOwnPantries();

      expect(found.map((f) => f.id), [fileId]);
      expect(found.single.ownedByMe, isTrue);
      expect(found.single.canEdit, isTrue);
      expect(found.single.ownerEmail, 'owner@example.com');
    });

    test('is empty without one, and creates nothing', () async {
      expect(await membership().findOwnPantries(), isEmpty);
      expect(server.files, isEmpty);
    });

    test('ignores a trashed pantry', () async {
      final fileId = await createPantry();
      await membership().trashPantry(fileId);

      expect(await membership().findOwnPantries(), isEmpty);
      expect((await membership().readFile(fileId)).trashed, isTrue);
    });

    test('every listing stays inside a known parent', () async {
      await createPantry();
      server.log.clear();

      await membership().findOwnPantries();

      final listings = server.log.where(
        (l) => l.startsWith('GET /drive/v3/files?'),
      );
      expect(listings, hasLength(2));
      for (final line in listings) {
        expect(
          Uri.parse(line.substring(4)).queryParameters['q'],
          matches(r"^'[^']+' in parents and "),
        );
      }
    });
  });

  group('members', () {
    test('invite gives write access and sends the mail', () async {
      final fileId = await createPantry();
      server.log.clear();

      final member = await membership().invite(fileId, ' b@example.com ');

      expect(member.role, 'writer');
      expect(member.email, 'b@example.com');
      expect(server.files[fileId]!.permissions.values.single, {
        'id': member.permissionId,
        'role': 'writer',
        'type': 'user',
        'emailAddress': 'b@example.com',
      });
      expect(server.log.single, startsWith('POST '));
      expect(server.log.single, contains('sendNotificationEmail=true'));
    });

    test('lists every page, then removes a member', () async {
      final fileId = await createPantry();
      await membership().invite(fileId, 'b@example.com');
      await membership().invite(fileId, 'c@example.com');
      server.maxPageSize = 2;

      final members = await membership().listMembers(fileId);

      expect(members.map((m) => m.email), [
        'owner@example.com',
        'b@example.com',
        'c@example.com',
      ]);
      expect(members.map((m) => m.isOwner), [true, false, false]);

      await membership().removeMember(fileId, members[1].permissionId);
      // Removing it again is not an error.
      await membership().removeMember(fileId, members[1].permissionId);

      expect((await membership().listMembers(fileId)).map((m) => m.email), [
        'owner@example.com',
        'c@example.com',
      ]);
    });

    test('marks the access coming from the folder, which the file cannot '
        'revoke', () async {
      final fileId = await createPantry();
      final folder = server.files[fileId]!.parents.single;
      server.share(folder, 'p-folder', 'b@example.com');
      await membership().invite(fileId, 'c@example.com');
      server.maxPageSize = 2;

      final members = await membership().listMembers(fileId);

      expect(members.map((m) => (m.email, m.fromFolder)), [
        ('owner@example.com', false),
        ('b@example.com', true),
        ('c@example.com', false),
      ]);
      await expectLater(
        membership().removeMember(fileId, 'p-folder'),
        _fails(SyncTransportFailure.accessDenied),
      );
    });

    test('lists the members when the folder cannot be read', () async {
      final fileId = await createPantry();
      final folder = server.files[fileId]!.parents.single;
      server
        ..share(folder, 'p-folder', 'b@example.com')
        ..unreadablePermissions.add(folder);

      final members = await membership().listMembers(fileId);

      expect(members.map((m) => (m.email, m.fromFolder)), [
        ('owner@example.com', false),
        ('b@example.com', false),
      ]);
    });

    test('failures carry a kind', () async {
      final fileId = await createPantry();
      server
        ..forcedStatus = 403
        ..forcedReason = 'insufficientFilePermissions';
      await expectLater(
        membership().invite(fileId, 'b@example.com'),
        _fails(SyncTransportFailure.accessDenied),
      );
      server.forcedStatus = null;
      await expectLater(
        membership().readFile('unknown-file-id-000'),
        _fails(SyncTransportFailure.notFound),
      );
    });

    test('nothing interactive happens without authorize()', () async {
      await auth.signOut();
      auth.connectCalls = 0;

      await expectLater(
        membership().findOwnPantries(),
        _fails(SyncTransportFailure.authorizationRequired),
      );
      await expectLater(
        membership().invite('some-file-id', 'b@example.com'),
        _fails(SyncTransportFailure.authorizationRequired),
      );
      expect(auth.connectCalls, 0);

      expect(
        await membership(scopes: [googleDriveScope]).authorize(),
        _account,
      );
      expect(auth.connectScopes, [googleDriveScope]);
    });
  });

  group('scope option', () {
    test('no option (or full) selects drive; file, or any other value, '
        'drive.file', () {
      for (final option in ['', 'full']) {
        expect(pantryScopesFor(option), [googleDriveScope], reason: option);
      }
      for (final option in ['file', 'FULL', 'File', 'drive', 'fille']) {
        expect(pantryScopesFor(option), [googleDriveFileScope], reason: option);
      }
    });

    test('the build under test has no option: the default is drive', () {
      expect(syncDriveScopeOption, isEmpty);
      expect(pantryScopesFor(syncDriveScopeOption), [googleDriveScope]);
    });

    ProviderContainer container({List<String>? scopes}) {
      final created = ProviderContainer(
        overrides: [
          googleAuthServiceProvider.overrideWithValue(auth),
          driveHttpClientFactoryProvider.overrideWithValue(server.client),
          if (scopes != null) pantryScopesProvider.overrideWithValue(scopes),
        ],
      );
      addTearDown(created.dispose);
      return created;
    }

    for (final (label, override, expected) in [
      ('by default', null, googleDriveScope),
      ('with the file option', pantryScopesFor('file'), googleDriveFileScope),
    ]) {
      test('$label the pantry asks for $expected', () async {
        final providers = container(scopes: override);
        auth.silentScopes.clear();

        final transport = providers.read(syncTransportProvider)!;
        expect(transport, isA<DriveSyncTransport>());
        await transport.create('{}');
        await providers.read(drivePantryMembershipProvider)!.findOwnPantries();

        expect(auth.silentScopes, isNotEmpty);
        expect(auth.silentScopes, everyElement([expected]));
      });
    }

    test('the backup never asks for the pantry scopes', () async {
      final folder = server.addFolder('Backup');
      auth.silentScopes.clear();

      await DriveBackupStorageClient(
        tokens: auth,
        folderId: folder.id,
        httpClientFactory: server.client,
      ).listSnapshots();

      // The plain silent token, which is for the default scopes only.
      expect(auth.silentScopes, isEmpty);
      expect(defaultGoogleScopes, [googleDriveFileScope]);
    });

    test('without Google there is no transport and no engine', () {
      final providers = ProviderContainer(
        overrides: [
          googleAuthServiceProvider.overrideWithValue(
            FakeGoogleAuthService(isAvailable: false),
          ),
        ],
      );
      addTearDown(providers.dispose);

      expect(providers.read(syncTransportProvider), isNull);
      expect(providers.read(drivePantryMembershipProvider), isNull);
      expect(providers.read(syncEngineProvider), isNull);
    });
  });

  group('extractDriveFileId', () {
    const id = '1AbC-def_GHIjklMNOpqrstUVwxyz012345';

    for (final input in [
      id,
      '  $id\n',
      'https://drive.google.com/file/d/$id/view?usp=sharing',
      'https://drive.google.com/file/d/$id',
      'drive.google.com/file/d/$id/view',
      'https://drive.google.com/drive/u/0/file/d/$id/view',
      'https://drive.google.com/open?id=$id&usp=drive_fs',
      'https://drive.google.com/uc?export=download&id=$id',
      'https://docs.google.com/document/d/$id/edit',
      'Entra nella dispensa: https://drive.google.com/file/d/$id/view grazie',
    ]) {
      test('reads the id from "$input"', () {
        expect(extractDriveFileId(input), id);
      });
    }

    for (final input in [
      '',
      'ciao',
      'una frase qualunque',
      'https://drive.google.com/drive/folders/$id',
      'https://drive.google.com/drive/my-drive',
      'https://example.com/file/d/$id/view',
      'https://evil.example/drive.google.com/file/d/$id',
      'https://notdrive.google.com/file/d/$id',
      'https://drive.google.com/file/d/short/view',
    ]) {
      test('finds no id in "$input"', () {
        expect(extractDriveFileId(input), isNull);
      });
    }
  });
}
