import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/result.dart';
import '../../data/db/database_providers.dart';
import '../../data/drive/backup_failure_reason.dart';
import '../../data/drive/backup_snapshot.dart';
import '../../data/drive/drive_backup_service.dart';
import '../../data/drive/drive_providers.dart';
import '../../data/repositories/repository_providers.dart';
import 'drive_account_controller.dart';

/// The real [DriveAccountController], wiring Settings to the SAF-backed
/// storage client and `DriveBackupService`.
///
/// Holds a [Ref] rather than the services themselves because the restore has
/// to *invalidate* the database provider mid-operation: it needs the container,
/// not a snapshot of what the container currently holds.
class DriveAccountControllerImpl implements DriveAccountController {
  /// Creates the controller bound to [_ref].
  DriveAccountControllerImpl(this._ref);

  final Ref _ref;

  // TODO(S4): `connect`/`disconnect` are placeholders. S2 removed the
  // Google-account flow (`driveAuthProvider`, `driveApiClientProvider`) that
  // used to back these; wiring the SAF folder picker
  // (`ACTION_OPEN_DOCUMENT_TREE`, `takePersistableUriPermission`) into this
  // controller, and persisting the chosen tree URI via
  // `AppSettingsRepository.setBackupFolder`, is S4's job.
  @override
  Future<bool> connect() async => false;

  @override
  Future<void> disconnect() async {
    await _ref.read(appSettingsRepositoryProvider).setBackupFolder(uri: null);
    _ref.invalidate(backupStorageClientProvider);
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

  static const Failure _notConnected = Failure(
    'No backup folder is configured.',
    cause: BackupFailureReason.folderNotChosen,
  );

  Future<DriveBackupService?> _service() async {
    try {
      return await _ref.read(driveBackupServiceProvider.future);
    } on Object {
      // Building the service performs the silent permission check, which
      // throws when the stored SAF grant was revoked. That is "not connected"
      // from the user's point of view.
      return null;
    }
  }
}
