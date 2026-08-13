import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'drive_account_controller.g.dart';

/// Abstraction of the Google Drive account/backup flow, so Settings can
/// render connect/disconnect/backup controls without depending on
/// `google_sign_in` or `googleapis`.
///
/// T11 (Google Drive sync) is expected to provide the real implementation
/// (sign-in, sign-out, and triggering an on-demand backup) and override
/// [driveAccountControllerProvider] with it. The `autoBackup` toggle and
/// `lastBackupAt` display are already fully functional today: Settings reads
/// and writes them straight through `AppSettingsRepository`, independently of
/// this controller. No network call and no `google_sign_in`/`googleapis`
/// dependency belongs in this file.
abstract interface class DriveAccountController {
  /// Starts the Google sign-in flow and, on success, records the connected
  /// account's email in `app_settings` (via `AppSettingsRepository.
  /// setDriveAccount`).
  ///
  /// Returns `true` when a connection was established.
  Future<bool> connect();

  /// Signs out of the connected Drive account and clears
  /// `app_settings.driveAccountEmail`.
  Future<void> disconnect();

  /// Triggers a manual, on-demand backup right now.
  ///
  /// A no-op placeholder until T11 lands; the real implementation is expected
  /// to upload the local database to Drive and then call
  /// `AppSettingsRepository.setLastBackupAt`.
  Future<void> backupNow();
}

/// The [DriveAccountController] used by the app.
///
/// This T10 placeholder only requires an active Google Drive account to
/// already be reflected in `app_settings`; [connect] therefore does nothing
/// beyond reporting failure, since no sign-in flow exists yet. T11 overrides
/// this provider with an implementation backed by `google_sign_in` and
/// `googleapis`.
@Riverpod(keepAlive: true)
DriveAccountController driveAccountController(Ref ref) =>
    const _UnavailableDriveAccountController();

class _UnavailableDriveAccountController implements DriveAccountController {
  const _UnavailableDriveAccountController();

  @override
  Future<bool> connect() async => false;

  @override
  Future<void> disconnect() async {}

  @override
  Future<void> backupNow() async {}
}
