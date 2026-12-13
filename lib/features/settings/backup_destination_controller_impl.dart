import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:saf_util/saf_util.dart';

import '../../core/result.dart';
import '../../data/db/app_database.dart' show AppSetting;
import '../../data/db/database_providers.dart';
import '../../data/backup/backup_failure_reason.dart';
import '../../data/backup/backup_providers.dart';
import '../../data/backup/backup_service.dart';
import '../../data/backup/backup_snapshot.dart';
import '../../data/backup/backup_storage_client.dart';
import '../../data/backup/drive_backup_storage_client.dart';
import '../../data/google/google_auth_providers.dart';
import '../../data/google/google_auth_service.dart';
import '../../data/repositories/repository_providers.dart';
import '../../domain/entities/entities.dart';
import 'backup_destination_controller.dart';

/// The real [BackupDestinationController], wiring Settings to the SAF folder
/// picker, Google Drive (ADR-11) and `BackupService`.
///
/// Holds a [Ref] rather than the services themselves because the restore has
/// to *invalidate* the database provider mid-operation: it needs the container,
/// not a snapshot of what the container currently holds.
class BackupDestinationControllerImpl implements BackupDestinationController {
  /// Creates the controller bound to [_ref].
  BackupDestinationControllerImpl(this._ref, {SafUtil? safUtil})
    : _safUtil = safUtil ?? SafUtil();

  final Ref _ref;
  final SafUtil _safUtil;

  @override
  Future<bool> chooseFolder() async {
    // `persistablePermission: true` makes the plugin call
    // `ContentResolver.takePersistableUriPermission` itself (see
    // `SafUtilPlugin.kt`); there is no separate Dart call to make that
    // persistence happen. `writePermission: true` is required — this app
    // only ever writes and deletes snapshots in this folder.
    final picked = await _safUtil.pickDirectory(
      writePermission: true,
      persistablePermission: true,
    );
    if (picked == null) {
      // The user dismissed the picker. Not an error: settings must stay
      // untouched so the app keeps whatever destination (or lack of one) it
      // had before.
      return false;
    }

    // Every destination column is written in one call (ADR-11, D1): the app
    // must never back up to one place while showing the user another. Any
    // Drive destination is replaced, not kept alongside.
    await _ref
        .read(appSettingsRepositoryProvider)
        .setBackupDestination(
          SafBackupDestination(folderUri: picked.uri, folderName: picked.name),
        );
    _ref.invalidate(backupStorageClientProvider);
    _ref.read(backupAuthorizationRequiredProvider.notifier).clear();
    return true;
  }

  /// The in-flight [connectDrive], so a second tap joins it instead of
  /// racing it: two concurrent runs could each create an app folder before
  /// either finds the other's.
  Future<Result<bool>>? _connectingDrive;

  @override
  Future<Result<bool>> connectDrive() {
    return _connectingDrive ??= _connectDrive().whenComplete(
      () => _connectingDrive = null,
    );
  }

  Future<Result<bool>> _connectDrive() async {
    final auth = _ref.read(googleAuthServiceProvider);
    if (!auth.isAvailable) {
      return const Result.failure(
        Failure(
          'Google Drive is not configured in this build.',
          cause: BackupFailureReason.unexpected,
        ),
      );
    }

    // The interactive step. Reached only from a button: background code uses
    // silent tokens and fails with `authorizationRequired` instead.
    final GoogleAccount? account;
    try {
      account = await auth.connect();
    } on Object catch (e) {
      return Result.failure(
        Failure(
          'Google sign-in failed: $e',
          cause: BackupFailureReason.unexpected,
        ),
      );
    }
    if (account == null) {
      // Canceled in the Google UI: a deliberate choice, settings untouched.
      return const Result.success(false);
    }

    final repository = _ref.read(appSettingsRepositoryProvider);
    final previous = (await repository.ensureSettings()).backupDestination;
    // The recorded folder is worth re-validating only for the same account;
    // another account's id would merely answer 404.
    final knownFolderId =
        previous is DriveBackupDestination &&
            previous.accountEmail == account.email
        ? previous.folderId
        : null;

    final String folderId;
    try {
      folderId = await DriveBackupFolderResolver(
        tokens: auth,
        httpClientFactory: _ref.read(driveHttpClientFactoryProvider),
      ).ensureBackupFolder(knownFolderId: knownFolderId);
    } on BackupStorageException catch (e) {
      return Result.failure(BackupService.failureFromStorage(e));
    }

    await repository.setBackupDestination(
      DriveBackupDestination(folderId: folderId, accountEmail: account.email),
    );
    _ref.invalidate(backupStorageClientProvider);
    _ref.read(backupAuthorizationRequiredProvider.notifier).clear();

    // Switching from SAF to Drive releases the SAF grant (ADR-11, D1), after
    // the new destination is recorded so a failure here cannot leave the app
    // without one.
    if (previous is SafBackupDestination) {
      await _releaseGrant(previous.folderUri);
    }
    return const Result.success(true);
  }

  @override
  Future<void> forgetDestination() async {
    final repository = _ref.read(appSettingsRepositoryProvider);
    final previous = (await repository.ensureSettings()).backupDestination;

    await repository.setBackupDestination(null);
    _ref.invalidate(backupStorageClientProvider);
    _ref.read(backupAuthorizationRequiredProvider.notifier).clear();

    if (previous is SafBackupDestination) {
      await _releaseGrant(previous.folderUri);
    }
  }

  /// Releases the persisted SAF grant on [uri], best effort.
  ///
  /// Released rather than left dangling: once the app no longer points at
  /// this folder there is no remaining use for the grant, and Android caps
  /// the number of persistable URI permissions an app can hold (128, see
  /// `ContentResolver`) — an app that only ever accumulates grants across many
  /// "choose a different folder" cycles could eventually fail to take a new
  /// one. Best effort because the destination has already changed by the
  /// time this runs: a failure here costs one stale grant, not a broken
  /// setting, and must not be reported as if the change had failed.
  Future<void> _releaseGrant(String uri) async {
    try {
      await _safUtil.releasePersistedPermission(uri, read: true, write: true);
    } on Object {
      // See above.
    }
  }

  @override
  Future<Result<void>> backupNow() async {
    final service = await _service();
    if (service == null) {
      return const Result.failure(_notConnected);
    }
    final result = await service.backupNow();
    _ref
        .read(backupAuthorizationRequiredProvider.notifier)
        .recordOutcome(result);
    if (result.isSuccess) {
      await _ref
          .read(appSettingsRepositoryProvider)
          .setLastBackupAt(DateTime.now());
    }
    return result.map((_) {});
  }

  @override
  Future<Result<List<BackupSnapshot>>> listSnapshots() async {
    final service = await _service();
    if (service == null) {
      return const Result.failure(_notConnected);
    }
    return service.listSnapshots();
  }

  @override
  Future<Result<void>> restore(BackupSnapshot snapshot) async {
    final service = await _service();
    if (service == null) {
      return const Result.failure(_notConnected);
    }

    // ADR-11, D7: the restore brings back the inventory, not this device's
    // configuration or identity. The settings row is read now, while the live
    // database is open and before anything has been downloaded or touched, so
    // a failure here costs nothing; it is written back inside `afterSwap`.
    final AppSetting deviceSettings;
    try {
      deviceSettings = await _ref
          .read(databaseProvider)
          .appSettingsDao
          .ensureSettings();
    } on Object catch (e) {
      return Result.failure(
        Failure(
          "Could not read this device's settings before restoring: $e",
          cause: BackupFailureReason.io,
        ),
      );
    }

    final result = await service.restore(
      snapshot,
      // Closes the live connection. Invalidating `databaseProvider` disposes
      // every repository and service provider derived from it *first*, then
      // the provider itself, whose `onDispose` calls `db.close()` — see the
      // doc comment on `databaseProvider`, which T3 wrote for exactly this
      // flow. Awaiting the close matters: drift runs SQLite on a background
      // isolate, and moving the file while that isolate still holds a handle
      // would corrupt it.
      beforeSwap: () async {
        final database = _ref.read(databaseProvider);
        _ref.invalidate(databaseProvider);
        await database.close();
      },
      // Reopens against whatever file is now in place — the restored one on
      // success, the rolled-back original on failure — and proves it works.
      // Reading `deviceId` is not a formality: it is the cheapest query that
      // touches a real table, so an unopenable or foreign database throws
      // here, which is what tells `restore` to roll back.
      //
      // Then this device's settings are written back over the snapshot's
      // (ADR-11, D7). Inside `afterSwap` on purpose: if the write fails,
      // `restore` rolls back exactly as for an unopenable database, so the
      // app never runs on restored data with another device's destination or
      // id. On the rollback paths this runs against the original database and
      // writes the values it already holds — harmless by construction.
      //
      // On failure the connection just opened is closed before rethrowing:
      // `restore` is about to move the restored file away and put the
      // original back, and the second `afterSwap` it then runs must open a
      // fresh connection to the original, not reuse one still holding the
      // file being rolled back (which Windows refuses to rename, and which on
      // Android would keep reading the discarded inode).
      afterSwap: () async {
        _ref.invalidate(databaseFilePathProvider);
        final database = _ref.read(databaseProvider);
        try {
          await database.appSettingsDao.ensureSettings();
          await database.appSettingsDao.replaceDeviceSettings(deviceSettings);
        } on Object {
          _ref.invalidate(databaseProvider);
          try {
            await database.close();
          } on Object {
            // Already unusable; what matters is that it is no longer cached.
          }
          rethrow;
        }
        _ref.invalidate(backupServiceProvider);
      },
    );
    _ref
        .read(backupAuthorizationRequiredProvider.notifier)
        .recordOutcome(result);
    return result;
  }

  static const Failure _notConnected = Failure(
    'No backup destination is configured.',
    cause: BackupFailureReason.folderNotChosen,
  );

  Future<BackupService?> _service() async {
    try {
      return await _ref.read(backupServiceProvider.future);
    } on Object {
      // Building the service can fail (settings unreadable, the database
      // being reopened). That is "not connected" from the user's point of
      // view; problems with the destination itself surface from the
      // operations, which check it before acting.
      return null;
    }
  }
}
