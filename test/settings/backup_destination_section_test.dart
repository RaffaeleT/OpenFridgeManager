import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/core/result.dart';
import 'package:open_fridge_manager/data/backup/backup_failure_reason.dart';
import 'package:open_fridge_manager/data/backup/backup_providers.dart';
import 'package:open_fridge_manager/data/backup/backup_snapshot.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/db/database_providers.dart';
import 'package:open_fridge_manager/data/db/tables/app_settings.dart';
import 'package:open_fridge_manager/data/google/google_auth_providers.dart';
import 'package:open_fridge_manager/features/settings/backup_destination_controller.dart';
import 'package:open_fridge_manager/features/settings/widgets/backup_destination_section.dart';
import 'package:open_fridge_manager/l10n/generated/app_localizations.dart';

import '../google/fake_google_auth_service.dart';

/// Records what Settings asks of the controller; answers are configurable.
class _FakeController implements BackupDestinationController {
  int connectCalls = 0;
  int forgetCalls = 0;
  Result<bool> connectResult = const Result.success(true);
  Result<void> backupResult = const Result.success(null);
  List<BackupSnapshot> snapshots = <BackupSnapshot>[];

  @override
  Future<bool> chooseFolder() async => false;

  @override
  Future<Result<bool>> connectDrive() async {
    connectCalls++;
    return connectResult;
  }

  @override
  Future<void> forgetDestination() async => forgetCalls++;

  @override
  Future<Result<void>> backupNow() async => backupResult;

  @override
  Future<Result<List<BackupSnapshot>>> listSnapshots() async =>
      Result.success(snapshots);

  @override
  Future<Result<void>> restore(BackupSnapshot snapshot) async =>
      const Result.success(null);
}

void main() {
  late AppDatabase database;
  late _FakeController controller;

  setUp(() {
    // Streams closed synchronously: see `settings_page_test.dart`.
    database = AppDatabase.forTesting(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    controller = _FakeController();
  });

  tearDown(() => database.close());

  Future<ProviderContainer> pump(
    WidgetTester tester, {
    required bool driveAvailable,
  }) async {
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWith((ref) => database),
        googleAuthServiceProvider.overrideWithValue(
          FakeGoogleAuthService(isAvailable: driveAvailable),
        ),
        backupDestinationControllerProvider.overrideWithValue(controller),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(child: BackupDestinationSection()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  Future<void> useDrive() => database.appSettingsDao.setBackupDestination(
    destination: AppSettings.destinationDrive,
    driveFolderId: 'folder',
    googleAccountEmail: 'me@example.com',
  );

  const connectKey = Key('settings_backup_connect_drive');
  const noticeKey = Key('settings_backup_drive_reconnect_needed');

  TextButton backupNowButton(WidgetTester tester) =>
      tester.widget<TextButton>(find.byKey(const Key('settings_backup_now')));

  group('Drive not configured in this build', () {
    testWidgets('shows only the SAF controls', (tester) async {
      await pump(tester, driveAvailable: false);

      expect(find.text('No backup folder chosen'), findsOneWidget);
      expect(
        find.byKey(const Key('settings_backup_choose_folder')),
        findsOneWidget,
      );
      expect(find.byKey(connectKey), findsNothing);
      expect(find.textContaining('Google Drive'), findsNothing);
    });

    testWidgets('a stored Drive destination is shown as no destination', (
      tester,
    ) async {
      await useDrive();
      await pump(tester, driveAvailable: false);

      expect(find.text('No backup folder chosen'), findsOneWidget);
      expect(find.byKey(connectKey), findsNothing);
      expect(
        find.byKey(const Key('settings_backup_forget_folder')),
        findsNothing,
      );
      expect(backupNowButton(tester).onPressed, isNull);
    });

    testWidgets('a SAF folder works as before', (tester) async {
      await database.appSettingsDao.setBackupDestination(
        destination: AppSettings.destinationSaf,
        folderUri: 'content://tree/x',
        folderName: 'Backups',
      );
      await pump(tester, driveAvailable: false);

      expect(find.text('Backup folder: Backups'), findsOneWidget);
      expect(find.text('Change'), findsOneWidget);
      expect(backupNowButton(tester).onPressed, isNotNull);
    });
  });

  group('Drive available', () {
    testWidgets('offers Google Drive next to the folder picker', (
      tester,
    ) async {
      await pump(tester, driveAvailable: true);

      expect(find.text('Use Google Drive'), findsOneWidget);
      expect(find.text('Choose folder'), findsOneWidget);
    });

    testWidgets('connecting goes through the controller and confirms', (
      tester,
    ) async {
      await pump(tester, driveAvailable: true);

      await tester.tap(find.byKey(connectKey));
      await tester.pumpAndSettle();

      expect(controller.connectCalls, 1);
      expect(
        find.text('Backups will be saved to Google Drive.'),
        findsOneWidget,
      );
    });

    testWidgets('a canceled connection says nothing', (tester) async {
      controller.connectResult = const Result.success(false);
      await pump(tester, driveAvailable: true);

      await tester.tap(find.byKey(connectKey));
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('shows the Drive destination with its account', (tester) async {
      await useDrive();
      await pump(tester, driveAvailable: true);

      expect(find.text('Google Drive: me@example.com'), findsOneWidget);
      expect(find.text('Reconnect Google Drive'), findsOneWidget);
      expect(find.text('Choose folder'), findsOneWidget);
      expect(
        find.byKey(const Key('settings_backup_forget_folder')),
        findsOneWidget,
      );
      expect(backupNowButton(tester).onPressed, isNotNull);
      expect(find.byKey(noticeKey), findsNothing);
    });

    testWidgets('asks to reconnect after an authorization failure', (
      tester,
    ) async {
      await useDrive();
      final container = await pump(tester, driveAvailable: true);

      container
          .read(backupAuthorizationRequiredProvider.notifier)
          .recordOutcome(
            const Result.failure(
              Failure('x', cause: BackupFailureReason.authorizationRequired),
            ),
          );
      await tester.pumpAndSettle();

      expect(find.byKey(noticeKey), findsOneWidget);
    });

    testWidgets('a manual backup needing authorization says to reconnect', (
      tester,
    ) async {
      await useDrive();
      controller.backupResult = const Result.failure(
        Failure('x', cause: BackupFailureReason.authorizationRequired),
      );
      await pump(tester, driveAvailable: true);

      await tester.tap(find.byKey(const Key('settings_backup_now')));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Google Drive needs to be reconnected. Tap “Reconnect Google '
          'Drive”.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('a missing Drive folder points to reconnecting, not to '
        'choosing a folder', (tester) async {
      await useDrive();
      controller.backupResult = const Result.failure(
        Failure('x', cause: BackupFailureReason.permissionRevoked),
      );
      await pump(tester, driveAvailable: true);

      await tester.tap(find.byKey(const Key('settings_backup_now')));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'The backup folder on Google Drive is no longer available. '
          'Reconnect Google Drive to create it again.',
        ),
        findsOneWidget,
      );
    });

    for (final member in const [true, false]) {
      testWidgets(
        'the restore confirmation ${member ? 'warns' : 'does not '
                  'warn'} about the shared pantry',
        (tester) async {
          await useDrive();
          if (member) {
            await database.syncStateDao.setMembership(
              fileId: 'file',
              pantryId: 'pantry',
            );
          }
          controller.snapshots = [
            BackupSnapshot(
              uri: 'snapshot',
              name: 'snapshot',
              createdAt: DateTime.utc(2026, 12, 1),
              sizeBytes: 10,
            ),
          ];
          await pump(tester, driveAvailable: true);

          await tester.tap(find.byKey(const Key('settings_backup_restore')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('backup_snapshot_snapshot')));
          await tester.pumpAndSettle();

          expect(
            find.textContaining('takes this device back, not the pantry'),
            member ? findsOneWidget : findsNothing,
          );
        },
      );
    }

    testWidgets('forget goes through the controller', (tester) async {
      await useDrive();
      await pump(tester, driveAvailable: true);

      await tester.tap(find.byKey(const Key('settings_backup_forget_folder')));
      await tester.pumpAndSettle();

      expect(controller.forgetCalls, 1);
    });
  });
}
