import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:saf_util/saf_util.dart';

import '../../core/result.dart';
import '../../data/db/database_providers.dart';
import '../../data/backup/backup_failure_reason.dart';
import '../../data/backup/backup_providers.dart';
import '../../data/backup/backup_service.dart';
import '../../data/backup/backup_snapshot.dart';
import '../../data/repositories/repository_providers.dart';
import 'backup_destination_controller.dart';

/// The real [BackupDestinationController], wiring Settings to the SAF folder
/// picker and `BackupService`.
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

    // Written together, in one call, because the app must never back up to
    // one folder while showing the user another — see the doc on
    // `AppSettingsRepository.setBackupFolder`.
    await _ref
        .read(appSettingsRepositoryProvider)
        .setBackupFolder(uri: picked.uri, name: picked.name);
    _ref.invalidate(backupStorageClientProvider);
    return true;
  }

  @override
  Future<void> forgetFolder() async {
    final settings = await _ref
        .read(appSettingsRepositoryProvider)
        .ensureSettings();
    final uri = settings.backupFolderUri;

    await _ref.read(appSettingsRepositoryProvider).setBackupFolder(uri: null);
    _ref.invalidate(backupStorageClientProvider);

    // Released rather than left dangling: once the user has forgotten this
    // folder from the app's point of view, there is no remaining use for the
    // grant, and Android caps the number of persistable URI permissions an
    // app can hold (128, see `ContentResolver`) — an app that only ever
    // accumulates grants across many "choose a different folder" cycles
    // could eventually fail to take a new one. `hasWritePermission` (asked by
    // `BackupService`/[chooseFolder]) does not depend on this grant still
    // existing once nothing points at it any more.
    if (uri != null) {
      await _safUtil.releasePersistedPermission(uri, read: true, write: true);
    }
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
        _ref.invalidate(backupServiceProvider);
      },
    );
  }

  static const Failure _notConnected = Failure(
    'No backup folder is configured.',
    cause: BackupFailureReason.folderNotChosen,
  );

  Future<BackupService?> _service() async {
    try {
      return await _ref.read(backupServiceProvider.future);
    } on Object {
      // Building the service performs the silent permission check, which
      // throws when the stored SAF grant was revoked. That is "not connected"
      // from the user's point of view.
      return null;
    }
  }
}
