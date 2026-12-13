import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/result.dart';
import '../../data/backup/backup_failure_reason.dart';
import '../../data/backup/backup_snapshot.dart';
import 'backup_destination_controller_impl.dart';

part 'backup_destination_controller.g.dart';

/// Abstraction of the backup destination flow, so Settings can render
/// choose/forget/backup controls without depending on `saf_util`/
/// `saf_stream` or `google_sign_in` directly.
///
/// [BackupDestinationControllerImpl] provides the real implementation, backed
/// by the Storage Access Framework folder picker and, when Google is
/// configured, by Google Drive (ADR-11). The `autoBackup` toggle and
/// `lastBackupAt` display are handled by Settings directly through
/// `AppSettingsRepository`, independently of this controller.
abstract interface class BackupDestinationController {
  /// Opens the SAF folder picker and, on success, makes the chosen folder the
  /// backup destination (via `AppSettingsRepository.setBackupDestination`).
  ///
  /// Returns `true` when a folder was chosen and recorded, `false` when the
  /// user dismissed the picker without choosing one — that is a deliberate
  /// cancellation, not a failure, and settings are left untouched.
  Future<bool> chooseFolder();

  /// INTERACTIVE. Connects Google Drive — sign-in and `drive.file`
  /// authorization, with the platform UI — then finds or creates the app's
  /// backup folder and makes it the destination.
  ///
  /// The same call is the one remedy for every Drive problem ("Reconnect
  /// Google Drive", ADR-11 D1): it re-authorizes and recreates the folder if
  /// it is gone, keeping the recorded one when it is still usable.
  ///
  /// `Success(true)` when Drive is now the destination, `Success(false)` when
  /// the user canceled the Google UI (settings untouched), a failure
  /// otherwise. Call only from a user action.
  Future<Result<bool>> connectDrive();

  /// Clears the backup destination, whichever it is.
  ///
  /// A SAF folder's persisted grant is released. For Drive nothing is signed
  /// out or revoked: the Google account is per installation, not per
  /// destination (ADR-11, D6).
  Future<void> forgetDestination();

  /// Triggers a manual, on-demand backup right now.
  ///
  /// Uploads a snapshot of the local database to the chosen backup folder
  /// and, on success, records the timestamp via
  /// `AppSettingsRepository.setLastBackupAt`.
  Future<Result<void>> backupNow();

  /// Lists the snapshots available to restore, newest first.
  ///
  /// Added by T11 on top of T10's original three methods: the restore picker
  /// has to show the user *which* backup they are about to overwrite their
  /// data with, and a restore flow that cannot name its snapshots would force
  /// a blind "restore the latest" — the one shape of the feature that makes an
  /// accidental, unrecoverable overwrite most likely.
  Future<Result<List<BackupSnapshot>>> listSnapshots();

  /// Replaces the local database with [snapshot].
  ///
  /// **Destructive.** Every change made on this device since [snapshot] was
  /// taken is lost, with no undo reachable from the UI. Callers must obtain an
  /// explicit, informed confirmation first (see `BackupRestoreDialog`).
  ///
  /// Restores the inventory, not this device's settings (ADR-11, D7): the
  /// settings row — backup destination, retention, automatic backup, device
  /// id and the rest — is the one this device had before the restore.
  ///
  /// On success the database has been reopened against the restored file and
  /// the provider graph rebuilt; on failure the previous database is still in
  /// place and usable — see `BackupService.restore`.
  Future<Result<void>> restore(BackupSnapshot snapshot);
}

/// The [BackupDestinationController] used by the app.
@Riverpod(keepAlive: true)
BackupDestinationController backupDestinationController(Ref ref) =>
    BackupDestinationControllerImpl(ref);

/// A [BackupDestinationController] that reports every operation as
/// unavailable.
///
/// Used as an override in widget tests that render Settings without a
/// backup stack, so no test can reach `saf_util`/`saf_stream` or the
/// filesystem outside its own fixtures.
class UnavailableBackupDestinationController
    implements BackupDestinationController {
  /// Creates the unavailable controller.
  const UnavailableBackupDestinationController();

  static const Failure _unavailable = Failure(
    'Backup is not available.',
    cause: BackupFailureReason.folderNotChosen,
  );

  @override
  Future<bool> chooseFolder() async => false;

  @override
  Future<Result<bool>> connectDrive() async =>
      const Result.failure(_unavailable);

  @override
  Future<void> forgetDestination() async {}

  @override
  Future<Result<void>> backupNow() async => const Result.failure(_unavailable);

  @override
  Future<Result<List<BackupSnapshot>>> listSnapshots() async =>
      const Result.failure(_unavailable);

  @override
  Future<Result<void>> restore(BackupSnapshot snapshot) async =>
      const Result.failure(_unavailable);
}
