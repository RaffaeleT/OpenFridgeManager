import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/result.dart';
import '../../data/drive/drive_failure_reason.dart';
import '../../data/drive/drive_snapshot.dart';
import 'drive_account_controller_impl.dart';

part 'drive_account_controller.g.dart';

/// Abstraction of the Google Drive account/backup flow, so Settings can
/// render connect/disconnect/backup controls without depending on
/// `google_sign_in` or `googleapis`.
///
/// T11 provides the real implementation in `drive_account_controller_impl.dart`
/// and overrides [driveAccountControllerProvider] with it. The `autoBackup`
/// toggle and `lastBackupAt` display are handled by Settings directly through
/// `AppSettingsRepository`, independently of this controller. No network call
/// and no `google_sign_in`/`googleapis` dependency belongs in this file.
abstract interface class DriveAccountController {
  /// Starts the Google sign-in flow and, on success, records the backup
  /// destination in `app_settings` (via
  /// `AppSettingsRepository.setBackupFolder`).
  ///
  /// Returns `true` when a connection was established.
  Future<bool> connect();

  /// Signs out of the connected Drive account and clears the recorded backup
  /// destination (`app_settings.backup_folder_uri` / `backup_folder_name`).
  Future<void> disconnect();

  /// Triggers a manual, on-demand backup right now.
  ///
  /// Uploads a snapshot of the local database to the Drive `appDataFolder`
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
  Future<Result<List<DriveSnapshot>>> listSnapshots();

  /// Replaces the local database with [snapshot].
  ///
  /// **Destructive.** Every change made on this device since [snapshot] was
  /// taken is lost, with no undo reachable from the UI. Callers must obtain an
  /// explicit, informed confirmation first (see `DriveRestoreDialog`).
  ///
  /// On success the database has been reopened against the restored file and
  /// the provider graph rebuilt; on failure the previous database is still in
  /// place and usable — see `DriveBackupService.restore`.
  Future<Result<void>> restore(DriveSnapshot snapshot);
}

/// The [DriveAccountController] used by the app.
@Riverpod(keepAlive: true)
DriveAccountController driveAccountController(Ref ref) =>
    DriveAccountControllerImpl(ref);

/// A [DriveAccountController] that reports every operation as unavailable.
///
/// Used as an override in widget tests that render Settings without a Drive
/// stack, so no test can reach `google_sign_in` or the network.
class UnavailableDriveAccountController implements DriveAccountController {
  /// Creates the unavailable controller.
  const UnavailableDriveAccountController();

  static const Failure _unavailable = Failure(
    'Google Drive is not available.',
    cause: DriveFailureReason.notAuthenticated,
  );

  @override
  Future<bool> connect() async => false;

  @override
  Future<void> disconnect() async {}

  @override
  Future<Result<void>> backupNow() async => const Result.failure(_unavailable);

  @override
  Future<Result<List<DriveSnapshot>>> listSnapshots() async =>
      const Result.failure(_unavailable);

  @override
  Future<Result<void>> restore(DriveSnapshot snapshot) async =>
      const Result.failure(_unavailable);
}
