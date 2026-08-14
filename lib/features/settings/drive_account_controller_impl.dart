import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/result.dart';
import '../../data/db/database_providers.dart';
import '../../data/drive/drive_backup_service.dart';
import '../../data/drive/drive_failure_reason.dart';
import '../../data/drive/drive_providers.dart';
import '../../data/drive/drive_snapshot.dart';
import '../../data/repositories/repository_providers.dart';
import 'drive_account_controller.dart';

/// The real [DriveAccountController], wiring Settings to `DriveAuth` and
/// `DriveBackupService`.
///
/// Holds a [Ref] rather than the services themselves because the restore has
/// to *invalidate* the database provider mid-operation: it needs the container,
/// not a snapshot of what the container currently holds.
class DriveAccountControllerImpl implements DriveAccountController {
  /// Creates the controller bound to [_ref].
  DriveAccountControllerImpl(this._ref);

  final Ref _ref;

  @override
  Future<bool> connect() async {
    final auth = _ref.read(driveAuthProvider);
    final account = await auth.signIn();
    if (account == null) {
      return false;
    }
    // Schema v2 replaced `driveAccountEmail` with the backup folder URI/name
    // pair as the record of "where backups go". The Drive backend has no SAF
    // URI: its destination is the fixed, implicit `appDataFolder`. Until the SAF
    // client replaces this whole path, the connection is recorded as that
    // well-known destination, with the account email as the display name — so
    // the `backupFolderUri != null` gate that now guards backup keeps meaning
    // exactly what `driveAccountEmail != null` used to mean, and Settings still
    // shows the user which account holds their data.
    await _ref
        .read(appSettingsRepositoryProvider)
        .setBackupFolder(uri: _appDataFolderUri, name: account.email);
    // The Drive client is derived from the authorization state, which just
    // changed; without this the first backup after connecting would still see
    // the `null` client cached from before sign-in.
    _ref.invalidate(driveApiClientProvider);
    return true;
  }

  @override
  Future<void> disconnect() async {
    final auth = _ref.read(driveAuthProvider);
    await auth.signOut();
    await _ref.read(appSettingsRepositoryProvider).setBackupFolder(uri: null);
    _ref.invalidate(driveApiClientProvider);
  }

  @override
  Future<Result<void>> backupNow() async {
    final service = await _service();
    if (service == null) {
      return const Result.failure(_notConnected);
    }
    final result = await service.backupNow();
    if (result.isSuccess) {
      await _ref
          .read(appSettingsRepositoryProvider)
          .setLastBackupAt(DateTime.now());
    }
    return result.map((_) {});
  }

  @override
  Future<Result<List<DriveSnapshot>>> listSnapshots() async {
    final service = await _service();
    if (service == null) {
      return const Result.failure(_notConnected);
    }
    return service.listSnapshots();
  }

  @override
  Future<Result<void>> restore(DriveSnapshot snapshot) async {
    final service = await _service();
    if (service == null) {
      return const Result.failure(_notConnected);
    }

    return service.restore(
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
      afterSwap: () async {
        _ref.invalidate(databaseFilePathProvider);
        final database = _ref.read(databaseProvider);
        await database.appSettingsDao.ensureSettings();
        _ref.invalidate(driveBackupServiceProvider);
      },
    );
  }

  /// Destination recorded in `app_settings.backup_folder_uri` while backups
  /// still go to Drive's `appDataFolder`.
  ///
  /// Deliberately **not** a `content://` URI: nothing may hand this string to
  /// the Storage Access Framework, and a fake SAF-shaped URI would eventually be
  /// tried against it. The `drive://` scheme makes the transitional nature
  /// obvious in a database dump and cannot be mistaken for a real folder grant.
  /// Removed together with the Drive backend by the SAF tasks.
  static const String _appDataFolderUri = 'drive://appDataFolder';

  static const Failure _notConnected = Failure(
    'No Google Drive account is connected.',
    cause: DriveFailureReason.notAuthenticated,
  );

  Future<DriveBackupService?> _service() async {
    try {
      return await _ref.read(driveBackupServiceProvider.future);
    } on Object {
      // Building the service performs the silent authorization check, which
      // throws when the stored grant was revoked from the Google account page.
      // That is "not connected" from the user's point of view.
      return null;
    }
  }
}
