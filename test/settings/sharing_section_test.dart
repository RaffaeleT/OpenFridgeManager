import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/core/result.dart';
import 'package:open_fridge_manager/data/backup/backup_failure_reason.dart';
import 'package:open_fridge_manager/data/backup/backup_snapshot.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/db/database_providers.dart';
import 'package:open_fridge_manager/data/db/tables/app_settings.dart';
import 'package:open_fridge_manager/data/google/google_auth_providers.dart';
import 'package:open_fridge_manager/data/google/google_auth_service.dart';
import 'package:open_fridge_manager/data/google/google_scopes.dart';
import 'package:open_fridge_manager/data/sync/drive_pantry_membership.dart';
import 'package:open_fridge_manager/data/sync/drive_sync_transport.dart';
import 'package:open_fridge_manager/data/sync/pantry_payload.dart';
import 'package:open_fridge_manager/data/sync/sync_providers.dart';
import 'package:open_fridge_manager/data/sync/sync_scheduler_provider.dart';
import 'package:open_fridge_manager/data/sync/sync_transport.dart';
import 'package:open_fridge_manager/features/settings/backup_destination_controller.dart';
import 'package:open_fridge_manager/features/settings/widgets/sharing_section.dart';
import 'package:open_fridge_manager/l10n/generated/app_localizations.dart';

import '../backup/fake_drive_server.dart';
import '../google/fake_google_auth_service.dart';
import '../sync/sync_test_support.dart';

const _account = GoogleAccount(id: '1', email: 'me@example.com');

/// Fake membership operations: what Drive would answer.
class _FakeMembership implements DrivePantryMembership {
  List<DrivePantryFile> ownPantries = <DrivePantryFile>[];
  bool cancelAuthorize = false;
  bool ownedByMe = true;
  SyncTransportFailure? readFailure;
  SyncHttpError? readHttp;
  SyncTransportFailure? trashFailure;
  SyncTransportFailure? removeFailure;
  final List<DrivePantryMember> members = <DrivePantryMember>[
    const DrivePantryMember(
      permissionId: 'owner',
      role: 'owner',
      type: 'user',
      email: 'me@example.com',
    ),
    const DrivePantryMember(
      permissionId: 'p2',
      role: 'writer',
      type: 'user',
      email: 'anna@example.com',
    ),
  ];
  final List<String> invited = <String>[];
  final List<String> removed = <String>[];
  final List<String> trashed = <String>[];
  int calls = 0;
  int authorizeCalls = 0;

  @override
  List<String> get scopes => defaultGoogleScopes;

  @override
  Future<GoogleAccount?> authorize() async {
    authorizeCalls++;
    calls++;
    return cancelAuthorize ? null : _account;
  }

  @override
  Future<List<DrivePantryFile>> findOwnPantries() async {
    calls++;
    return ownPantries;
  }

  @override
  Future<DrivePantryFile> readFile(String fileId) async {
    calls++;
    final failure = readFailure;
    if (failure != null) {
      throw SyncTransportException(failure, '', readHttp);
    }
    return _file(fileId, ownedByMe: ownedByMe);
  }

  @override
  Future<DrivePantryMember> invite(String fileId, String email) async {
    calls++;
    invited.add(email);
    return DrivePantryMember(
      permissionId: 'new',
      role: 'writer',
      type: 'user',
      email: email,
    );
  }

  @override
  Future<List<DrivePantryMember>> listMembers(String fileId) async {
    calls++;
    return List.of(members);
  }

  @override
  Future<void> removeMember(String fileId, String permissionId) async {
    calls++;
    final failure = removeFailure;
    if (failure != null) {
      throw SyncTransportException(failure);
    }
    removed.add(permissionId);
    members.removeWhere((m) => m.permissionId == permissionId);
  }

  @override
  Future<void> trashPantry(String fileId) async {
    calls++;
    final failure = trashFailure;
    if (failure != null) {
      throw SyncTransportException(failure);
    }
    trashed.add(fileId);
  }
}

/// A Google account that granted only [granted]: a silent token for any
/// other scope is `null`, as `authorizationForScopes` answers on Android when
/// consent is missing. Only [connect], the interactive call, grants more.
class _GrantedScopesAuth extends FakeGoogleAuthService {
  _GrantedScopesAuth(this.granted) : super(account: _account);

  final Set<String> granted;

  @override
  Future<GoogleAccount?> connect({List<String>? scopes}) async {
    final account = await super.connect(scopes: scopes);
    if (account != null) {
      granted.addAll(scopes ?? defaultGoogleScopes);
    }
    return account;
  }

  @override
  Future<String?> silentAccessTokenFor(List<String> scopes) async {
    silentScopes.add(scopes);
    return scopes.every(granted.contains) ? silentAccessToken() : null;
  }
}

DrivePantryFile _file(String id, {bool ownedByMe = true}) => DrivePantryFile(
  id: id,
  name: 'Dispensa condivisa',
  trashed: false,
  ownedByMe: ownedByMe,
  canEdit: true,
  canShare: ownedByMe,
  ownerEmail: ownedByMe ? 'me@example.com' : 'owner@example.com',
  createdAt: DateTime.utc(2026, 12, 1),
);

class _FakeBackup implements BackupDestinationController {
  int backups = 0;
  Result<void> result = const Result.success(null);

  @override
  Future<Result<void>> backupNow() async {
    backups++;
    return result;
  }

  @override
  Future<bool> chooseFolder() async => false;

  @override
  Future<Result<bool>> connectDrive() async => const Result.success(false);

  @override
  Future<void> forgetDestination() async {}

  @override
  Future<Result<List<BackupSnapshot>>> listSnapshots() async =>
      const Result.success(<BackupSnapshot>[]);

  @override
  Future<Result<void>> restore(BackupSnapshot snapshot) async =>
      const Result.success(null);
}

void main() {
  late AppDatabase database;
  late FakePantryStore store;
  late FakeSyncTransport transport;
  late _FakeMembership membership;
  late _FakeBackup backup;
  late ProviderContainer container;
  String? clipboard;

  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    database = AppDatabase.forTesting(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    store = FakePantryStore();
    transport = store.transportFor('me');
    membership = _FakeMembership();
    backup = _FakeBackup();
    clipboard = null;
  });

  Future<void> pump(
    WidgetTester tester, {
    bool available = true,
    List<String>? scopes,
    GoogleAuthService? auth,
    SyncTransport? drive,
    DrivePantryMembership? pantryMembership,
  }) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWith((ref) => database),
        googleAuthServiceProvider.overrideWithValue(
          auth ?? FakeGoogleAuthService(isAvailable: available),
        ),
        syncTransportProvider.overrideWithValue(drive ?? transport),
        drivePantryMembershipProvider.overrideWithValue(
          pantryMembership ?? membership,
        ),
        backupDestinationControllerProvider.overrideWithValue(backup),
        if (scopes != null) pantryScopesProvider.overrideWithValue(scopes),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: SingleChildScrollView(child: SharingSection())),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Unmounts and stops the scheduler's timers, then closes the database.
  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    container.read(syncSchedulerProvider).dispose();
    container.dispose();
    await database.close();
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String key) async {
    final finder = find.byKey(Key(key));
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// A pantry created by another device, holding one product.
  Future<String> remotePantry() async {
    final other = await SimDevice.create(
      'other',
      store: store,
      clock: SimClock(DateTime.now()),
    );
    await other.addProduct('p-remote', name: 'Remote milk');
    await other.engine.createPantry();
    final created = (await other.engine.readMembership())!.fileId;
    await other.close();
    // The fake store's ids are too short to pass for Drive ids when pasted.
    const fileId = 'shared-pantry-file-id';
    store.overwrite(fileId, store.content(created));
    return fileId;
  }

  Future<void> addLocalProduct() => database.productItemsDao.insertItem(
    ProductItemsCompanion.insert(
      id: 'p-local',
      name: 'Local eggs',
      categoryId: 'cat_dairy',
      locationId: 'loc_fridge',
      quantity: const Value(1),
      addedAt: DateTime.now(),
      updatedAt: DateTime.now(),
      sourceDeviceId: 'x',
    ),
    deviceId: 'local',
    now: DateTime.now(),
  );

  Future<String?> memberOf() async =>
      (await database.syncStateDao.read()).pantryFileId;

  Future<List<String>> productNames() async =>
      (await database.productItemsDao.getAll()).map((p) => p.name).toList()
        ..sort();

  /// Join by pasting [code], up to the point where the preview is shown.
  Future<void> joinWithCode(WidgetTester tester, String code) async {
    await tap(tester, 'sharing_join');
    await tester.enterText(find.byKey(const Key('sharing_code_field')), code);
    await tap(tester, 'sharing_code_ok');
  }

  testWidgets('is absent when Google is not configured', (tester) async {
    await pump(tester, available: false);

    expect(find.text('Sharing'), findsNothing);
    expect(find.byType(Divider), findsNothing);
    await finish(tester);
  });

  testWidgets('not a member: offers create and join, without calling Google', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('You are not in a shared pantry.'), findsOneWidget);
    expect(find.byKey(const Key('sharing_create')), findsOneWidget);
    expect(find.byKey(const Key('sharing_join')), findsOneWidget);
    expect(membership.calls, 0);
    expect(transport.calls, 0);
    await finish(tester);
  });

  testWidgets('create: authorizes, creates, and shows the owner controls', (
    tester,
  ) async {
    await pump(tester);

    await tap(tester, 'sharing_create');

    expect(membership.authorizeCalls, 1);
    expect(await memberOf(), isNotNull);
    expect(find.text('Shared pantry created.'), findsOneWidget);
    expect(find.text('You own this shared pantry.'), findsOneWidget);
    expect(find.textContaining('Last sync:'), findsOneWidget);
    expect(find.byKey(const Key('sharing_invite')), findsOneWidget);
    // The default `drive` scope: no drive.file limit to warn about.
    expect(find.byKey(const Key('sharing_invite_limit')), findsNothing);
    expect(find.byKey(const Key('sharing_delete')), findsOneWidget);
    expect(find.text('anna@example.com'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('create canceled in the Google UI changes nothing', (
    tester,
  ) async {
    membership.cancelAuthorize = true;
    await pump(tester);

    await tap(tester, 'sharing_create');

    expect(await memberOf(), isNull);
    expect(transport.calls, 0);
    expect(find.byType(SnackBar), findsNothing);
    await finish(tester);
  });

  testWidgets('create with a pantry already there offers to join it', (
    tester,
  ) async {
    final fileId = await tester.runAsync(remotePantry);
    membership.ownPantries = [_file(fileId!)];
    await pump(tester);

    await tap(tester, 'sharing_create');
    expect(find.text('You already have a shared pantry'), findsOneWidget);
    expect(find.byKey(const Key('sharing_use_code')), findsNothing);
    await tap(tester, 'sharing_own_$fileId');

    expect(await memberOf(), fileId);
    expect(store.uploads, hasLength(1), reason: 'no second pantry');
    await finish(tester);
  });

  testWidgets('invite: validates the email, then sends it', (tester) async {
    await pump(tester);
    await tap(tester, 'sharing_create');

    await tester.enterText(
      find.byKey(const Key('sharing_invite_email')),
      'not-an-email',
    );
    await tap(tester, 'sharing_invite');
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(membership.invited, isEmpty);

    await tester.enterText(
      find.byKey(const Key('sharing_invite_email')),
      ' bob@example.com ',
    );
    await tap(tester, 'sharing_invite');
    expect(membership.invited, ['bob@example.com']);
    await finish(tester);
  });

  testWidgets('the owner copies code and link, and removes a member', (
    tester,
  ) async {
    await pump(tester);
    await tap(tester, 'sharing_create');
    final fileId = (await memberOf())!;

    await tap(tester, 'sharing_copy_code');
    expect(clipboard, fileId);
    await tap(tester, 'sharing_copy_link');
    expect(clipboard, 'https://drive.google.com/file/d/$fileId/view');

    expect(find.byKey(const Key('sharing_remove_owner')), findsNothing);
    await tap(tester, 'sharing_remove_p2');
    await tap(tester, 'sharing_confirm_ok');
    expect(membership.removed, ['p2']);
    expect(find.text('anna@example.com'), findsNothing);
    await finish(tester);
  });

  testWidgets('access from the Drive folder has no remove button and is '
      'explained', (tester) async {
    membership.members.add(
      const DrivePantryMember(
        permissionId: 'p3',
        role: 'writer',
        type: 'user',
        email: 'bruno@example.com',
        fromFolder: true,
      ),
    );
    await pump(tester);
    await tap(tester, 'sharing_create');

    expect(find.byKey(const Key('sharing_remove_p2')), findsOneWidget);
    expect(find.byKey(const Key('sharing_remove_p3')), findsNothing);
    expect(find.text('Access from the Drive folder'), findsOneWidget);
    expect(find.byKey(const Key('sharing_folder_access')), findsOneWidget);
    expect(find.textContaining('also see the backups'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('a failed removal never says the pantry is not accessible', (
    tester,
  ) async {
    await pump(tester);
    await tap(tester, 'sharing_create');
    expect(find.byKey(const Key('sharing_folder_access')), findsNothing);

    for (final (failure, message) in [
      (SyncTransportFailure.accessDenied, 'Drive refused to remove'),
      (SyncTransportFailure.notFound, 'access could not be removed'),
      (SyncTransportFailure.unexpected, 'access could not be removed'),
      (SyncTransportFailure.network, 'could not be reached'),
      (SyncTransportFailure.authorizationRequired, 'needs to be reconnected'),
    ]) {
      membership.removeFailure = failure;

      await tap(tester, 'sharing_remove_p2');
      await tap(tester, 'sharing_confirm_ok');

      expect(
        find.textContaining(message),
        findsOneWidget,
        reason: failure.name,
      );
      expect(find.textContaining('no longer accessible'), findsNothing);
    }
    expect(find.text('anna@example.com'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('the owner is told that the invitation grants access, and the '
      'code only serves who was invited', (tester) async {
    await pump(tester);
    await tap(tester, 'sharing_create');

    expect(
      find.text(
        'Access comes from the invitation: enter the email of the Google '
        'account the other person uses in the app on their phone.',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Then send them the code or the link, to paste under Join. They grant '
        'no access by themselves: they only work for someone already invited.',
      ),
      findsOneWidget,
    );
    // The invitation comes before the code.
    expect(
      tester.getTopLeft(find.byKey(const Key('sharing_invite'))).dy,
      lessThan(
        tester.getTopLeft(find.byKey(const Key('sharing_copy_code'))).dy,
      ),
    );

    await tester.enterText(
      find.byKey(const Key('sharing_invite_email')),
      'bob@example.com',
    );
    await tap(tester, 'sharing_invite');
    expect(
      find.text(
        'Invitation sent to bob@example.com. Now send them the code or the '
        'link.',
      ),
      findsOneWidget,
    );
    await finish(tester);
  });

  testWidgets('with the file option the owner is warned that another account '
      'cannot open the pantry', (tester) async {
    await pump(tester, scopes: pantryScopesFor('file'));
    await tap(tester, 'sharing_create');

    expect(find.byKey(const Key('sharing_invite_limit')), findsOneWidget);
    await finish(tester);
  });

  testWidgets('the paste dialog says the code needs an invitation of the '
      'account in use', (tester) async {
    final auth = FakeGoogleAuthService(account: _account);
    await auth.connect();
    await pump(tester, auth: auth);

    await tap(tester, 'sharing_join');

    expect(
      find.text(
        'It only works if the owner has already invited the Google account '
        'you use in this app.',
      ),
      findsOneWidget,
    );
    expect(find.text('Account in use: me@example.com'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('the paste dialog without a known account still explains the '
      'invitation', (tester) async {
    await pump(tester);

    await tap(tester, 'sharing_join');

    expect(find.byKey(const Key('sharing_code_dialog_hint')), findsOneWidget);
    expect(find.byKey(const Key('sharing_code_account')), findsNothing);
    await finish(tester);
  });

  testWidgets('by default (drive) a refused join asks for an invitation, '
      'without the drive.file limit', (tester) async {
    await pump(tester);

    await joinWithCode(tester, 'a-file-id-nobody-shared');

    expect(
      find.textContaining(
        'Pantry not found, or not accessible with this account. Ask the '
        'owner to invite the Google account you use in this app: the code '
        'alone is not enough.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('no longer accessible'), findsNothing);
    expect(find.textContaining('cannot open it even if'), findsNothing);
    expect(await memberOf(), isNull);
    await finish(tester);
  });

  testWidgets('join with data: no default, the user must choose', (
    tester,
  ) async {
    final fileId = await tester.runAsync(remotePantry);
    await addLocalProduct();
    await pump(tester);

    await joinWithCode(tester, fileId!);

    TextButton next() => tester.widget<TextButton>(
      find.byKey(const Key('sharing_mode_continue')),
    );
    expect(next().onPressed, isNull);
    final group = tester.widget<RadioGroup<Object?>>(
      find.byWidgetPredicate((w) => w is RadioGroup),
    );
    expect(group.groupValue, isNull);
    expect(await memberOf(), isNull);

    await tap(tester, 'sharing_mode_merge');
    await tap(tester, 'sharing_mode_continue');

    expect(await memberOf(), fileId);
    expect(await productNames(), ['Local eggs', 'Remote milk']);
    expect(backup.backups, 0);
    await finish(tester);
  });

  testWidgets('replace without a backup destination asks for an explicit '
      '"without backup"', (tester) async {
    final fileId = await tester.runAsync(remotePantry);
    await addLocalProduct();
    await pump(tester);

    await joinWithCode(tester, fileId!);
    await tap(tester, 'sharing_mode_replace');
    await tap(tester, 'sharing_mode_continue');
    expect(find.byKey(const Key('sharing_replace_with_backup')), findsNothing);
    await tap(tester, 'sharing_replace_cancel');
    expect(await memberOf(), isNull);
    expect(await productNames(), ['Local eggs']);

    await joinWithCode(tester, fileId);
    await tap(tester, 'sharing_mode_replace');
    await tap(tester, 'sharing_mode_continue');
    await tap(tester, 'sharing_replace_without_backup');

    expect(await memberOf(), fileId);
    expect(await productNames(), ['Remote milk']);
    await finish(tester);
  });

  testWidgets('replace after a backup: a failed backup replaces nothing', (
    tester,
  ) async {
    final fileId = await tester.runAsync(remotePantry);
    await addLocalProduct();
    await database.appSettingsDao.setBackupDestination(
      destination: AppSettings.destinationSaf,
      folderUri: 'content://tree/x',
      folderName: 'Backups',
    );
    backup.result = const Result.failure(
      Failure('x', cause: BackupFailureReason.io),
    );
    await pump(tester);

    Future<void> replace() async {
      await joinWithCode(tester, fileId!);
      await tap(tester, 'sharing_mode_replace');
      await tap(tester, 'sharing_mode_continue');
      await tap(tester, 'sharing_replace_with_backup');
    }

    await replace();
    expect(backup.backups, 1);
    expect(await memberOf(), isNull);
    expect(await productNames(), ['Local eggs']);
    expect(find.textContaining('nothing was replaced'), findsOneWidget);

    backup.result = const Result.success(null);
    await replace();
    expect(backup.backups, 2);
    expect(await productNames(), ['Remote milk']);
    await finish(tester);
  });

  testWidgets('join without data merges without asking; the own pantry is '
      'found by itself', (tester) async {
    final fileId = await tester.runAsync(remotePantry);
    membership
      ..ownPantries = [_file(fileId!)]
      ..ownedByMe = false;
    await pump(tester);

    await tap(tester, 'sharing_join');
    await tap(tester, 'sharing_own_$fileId');

    expect(find.byKey(const Key('sharing_mode_continue')), findsNothing);
    expect(await memberOf(), fileId);
    expect(
      find.text('You are a member of the pantry shared by owner@example.com.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('sharing_invite')), findsNothing);
    expect(find.byKey(const Key('sharing_delete')), findsNothing);
    expect(find.byKey(const Key('sharing_leave')), findsOneWidget);
    await finish(tester);
  });

  testWidgets('a text that is not a code is refused in the dialog', (
    tester,
  ) async {
    await pump(tester);

    await joinWithCode(tester, 'hello');

    expect(
      find.text('This is not a pantry code or a Drive file link.'),
      findsOneWidget,
    );
    expect(transport.calls, 0);
    await finish(tester);
  });

  testWidgets('with the file option, joining a file this account cannot see '
      'also explains the limit', (tester) async {
    await pump(tester, scopes: pantryScopesFor('file'));

    await joinWithCode(tester, 'a-file-id-nobody-shared');

    expect(
      find.textContaining('Ask the owner to invite the Google account'),
      findsOneWidget,
    );
    expect(
      find.textContaining('cannot open it even if you were invited'),
      findsOneWidget,
    );
    expect(await memberOf(), isNull);
    await finish(tester);
  });

  /// Joins through the real Drive transport over [server], as
  /// `child@example.com`.
  Future<void> joinOnDrive(WidgetTester tester, FakeDriveServer server) async {
    final auth = FakeGoogleAuthService(
      account: const GoogleAccount(id: '2', email: 'child@example.com'),
    );
    await auth.connect();
    await pump(
      tester,
      auth: auth,
      drive: DriveSyncTransport(tokens: auth, httpClientFactory: server.client),
    );
    await joinWithCode(tester, 'a-file-id-nobody-shared');
  }

  testWidgets('join refused with 404: the details say so, and can be copied', (
    tester,
  ) async {
    await joinOnDrive(tester, FakeDriveServer());

    expect(find.textContaining('Ask the owner to invite'), findsOneWidget);
    const details =
        'Technical details: HTTP 404 · reason: notFound · '
        'account: child@example.com · scope: drive';
    expect(
      tester
          .widget<SelectableText>(
            find.byKey(const Key('sharing_error_details')),
          )
          .data,
      details,
    );
    // Stays until closed.
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Copy details'));
    await tester.pumpAndSettle();
    expect(clipboard, details);
    await finish(tester);
  });

  testWidgets('join refused with 403: the details carry the reason only', (
    tester,
  ) async {
    final server = FakeDriveServer()
      ..forcedStatus = 403
      ..forcedReason = 'appNotAuthorizedToFile';

    await joinOnDrive(tester, server);

    expect(find.textContaining('Ask the owner to invite'), findsOneWidget);
    expect(
      find.text(
        'Technical details: HTTP 403 · reason: appNotAuthorizedToFile · '
        'account: child@example.com · scope: drive',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Forced error'), findsNothing);
    expect(find.textContaining('token-1'), findsNothing);
    await finish(tester);
  });

  testWidgets('a failed read of the pantry file shows the details under the '
      'error', (tester) async {
    await pump(tester);
    membership
      ..readFailure = SyncTransportFailure.accessDenied
      ..readHttp = const SyncHttpError(403, {'insufficientFilePermissions'});

    await tap(tester, 'sharing_create');

    expect(find.byKey(const Key('sharing_error')), findsOneWidget);
    // No account connected in the fake: the email is left out.
    expect(
      find.text(
        'Technical details: HTTP 403 · reason: insufficientFilePermissions · '
        'scope: drive',
      ),
      findsOneWidget,
    );
    await finish(tester);
  });

  testWidgets('a network error has no technical details', (tester) async {
    await pump(tester);
    await tap(tester, 'sharing_create');
    transport.failWith = SyncTransportFailure.network;

    await tap(tester, 'sharing_sync_now');

    expect(find.byKey(const Key('sharing_error')), findsOneWidget);
    expect(find.byKey(const Key('sharing_error_details')), findsNothing);
    await finish(tester);
  });

  testWidgets('a newer pantry file asks to update the app', (tester) async {
    final fileId = (await tester.runAsync(remotePantry))!;
    store.overwrite(
      fileId,
      store
          .content(fileId)
          .replaceFirst(
            '"payloadVersion":$kPantryPayloadVersion',
            '"payloadVersion":999',
          ),
    );
    await pump(tester);

    await joinWithCode(tester, fileId);

    expect(find.textContaining('Update Open Fridge Manager'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('a revoked access is shown on the section, with no reconnect', (
    tester,
  ) async {
    await pump(tester);
    await tap(tester, 'sharing_create');
    transport.failWith = SyncTransportFailure.accessDenied;

    await tap(tester, 'sharing_sync_now');

    expect(find.byKey(const Key('sharing_error')), findsOneWidget);
    expect(find.byKey(const Key('sharing_reconnect')), findsNothing);
    await finish(tester);
  });

  testWidgets('a missing authorization offers to reconnect', (tester) async {
    await pump(tester);
    await tap(tester, 'sharing_create');
    transport.failWith = SyncTransportFailure.authorizationRequired;
    await tap(tester, 'sharing_sync_now');
    expect(find.byKey(const Key('sharing_reconnect')), findsOneWidget);
    final authorizations = membership.authorizeCalls;

    transport.failWith = null;
    await tap(tester, 'sharing_reconnect');

    expect(membership.authorizeCalls, authorizations + 1);
    expect(find.byKey(const Key('sharing_error')), findsNothing);
    await finish(tester);
  });

  testWidgets('after the update, a member that granted only drive.file sees '
      'Reconnect and no Google UI; reconnecting asks for drive', (
    tester,
  ) async {
    final server = FakeDriveServer();
    final auth = _GrantedScopesAuth({googleDriveFileScope});
    await auth.connect();
    // The pantry, created with the previous build's drive.file scope.
    final joined = await tester.runAsync(() async {
      final owner = await SimDevice.create(
        'owner',
        store: FakePantryStore(),
        clock: SimClock(DateTime.now()),
        transport: DriveSyncTransport(
          tokens: ScopedAccessTokenSource(auth, defaultGoogleScopes),
          httpClientFactory: server.client,
        ),
      );
      await owner.addProduct('p-remote', name: 'Remote milk');
      expect((await owner.engine.createPantry()).isSuccess, isTrue);
      final membership = (await owner.engine.readMembership())!;
      await owner.close();
      return membership;
    });
    await database.syncStateDao.setMembership(
      fileId: joined!.fileId,
      pantryId: joined.pantryId,
    );
    final connects = auth.connectCalls;
    auth.silentScopes.clear();
    server.log.clear();

    // The updated build: the pantry now asks for `drive`.
    final scopes = pantryScopesFor(syncDriveScopeOption);
    expect(scopes, [googleDriveScope]);
    await pump(
      tester,
      auth: auth,
      drive: DriveSyncTransport(
        tokens: ScopedAccessTokenSource(auth, scopes),
        httpClientFactory: server.client,
      ),
      pantryMembership: DrivePantryMembership(
        auth: auth,
        scopes: scopes,
        httpClientFactory: server.client,
      ),
    );

    expect(find.byKey(const Key('sharing_reconnect')), findsOneWidget);
    expect(find.text('Google Drive needs to be reconnected.'), findsOneWidget);
    expect(find.textContaining('scope: drive'), findsOneWidget);
    expect(auth.connectCalls, connects, reason: 'no Google UI on its own');
    expect(auth.silentScopes, isNotEmpty);
    expect(auth.silentScopes, everyElement([googleDriveScope]));
    expect(server.log, isEmpty, reason: 'nothing reaches Drive untokened');
    expect(await memberOf(), joined.fileId, reason: 'membership kept');

    await tap(tester, 'sharing_reconnect');

    expect(auth.connectScopes, [googleDriveScope]);
    expect(find.byKey(const Key('sharing_reconnect')), findsNothing);
    expect(find.byKey(const Key('sharing_error')), findsNothing);
    expect(await productNames(), ['Remote milk']);
    await finish(tester);
  });

  testWidgets('leave asks first, keeps the data', (tester) async {
    await addLocalProduct();
    await pump(tester);
    await tap(tester, 'sharing_create');

    await tap(tester, 'sharing_leave');
    await tap(tester, 'sharing_confirm_cancel');
    expect(await memberOf(), isNotNull);

    await tap(tester, 'sharing_leave');
    await tap(tester, 'sharing_confirm_ok');
    expect(await memberOf(), isNull);
    expect(await productNames(), ['Local eggs']);
    expect(membership.trashed, isEmpty);
    expect(find.byKey(const Key('sharing_create')), findsOneWidget);
    await finish(tester);
  });

  testWidgets('delete trashes the file then leaves; if the trash fails the '
      'membership stays', (tester) async {
    await pump(tester);
    await tap(tester, 'sharing_create');
    final fileId = (await memberOf())!;
    membership.trashFailure = SyncTransportFailure.network;

    await tap(tester, 'sharing_delete');
    await tap(tester, 'sharing_confirm_ok');
    expect(await memberOf(), fileId);
    expect(
      find.text('Google Drive could not be reached. Try again later.'),
      findsOneWidget,
    );

    membership.trashFailure = null;
    await tap(tester, 'sharing_delete');
    await tap(tester, 'sharing_confirm_ok');
    expect(membership.trashed, [fileId]);
    expect(await memberOf(), isNull);
    await finish(tester);
  });
}
