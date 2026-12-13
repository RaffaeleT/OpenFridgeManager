import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/result.dart';
import '../../../data/backup/backup_failure_reason.dart';
import '../../../data/backup/backup_providers.dart';
import '../../../data/google/google_auth_providers.dart';
import '../../../data/repositories/repository_providers.dart';
import '../../../domain/entities/entities.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../backup_destination_controller.dart';
import '../settings_providers.dart';
import '../sharing_providers.dart';
import 'backup_restore_dialog.dart';

/// Options offered by the retention selector, mapped onto
/// `app_settings.retained_snapshots`.
///
/// `0` means "never delete old snapshots", not "keep zero" — see the column
/// doc in `lib/data/db/tables/app_settings.dart`. Kept as an explicit list
/// (rather than derived from arbitrary user input) so the selector can only
/// ever produce one of these four well-understood values.
const List<int> _retentionOptions = [1, 5, 10, 0];

/// Settings section: backup destination status, choose/change/forget the
/// destination (a SAF folder or, when Google is configured, Google Drive),
/// snapshot retention, automatic backup toggle, and last backup timestamp.
///
/// Without `GOOGLE_SERVER_CLIENT_ID` ([GoogleAuthService.isAvailable] `false`)
/// no Drive control is shown and the section is exactly the SAF one (ADR-11,
/// D8).
class BackupDestinationSection extends ConsumerWidget {
  const BackupDestinationSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final repository = ref.watch(appSettingsRepositoryProvider);
    final controller = ref.watch(backupDestinationControllerProvider);
    final driveAvailable = ref.watch(googleAuthServiceProvider).isAvailable;
    final reconnectNeeded = ref.watch(backupAuthorizationRequiredProvider);
    final settingsAsync = ref.watch(watchAppSettingsProvider);
    final settings = settingsAsync.value;
    // A Drive destination in a build without Google configured cannot be
    // used, so it is shown — and offered to be replaced — as no destination,
    // the same way `backupStorageClientProvider` treats it.
    final stored = settings?.backupDestination;
    final destination = stored is DriveBackupDestination && !driveAvailable
        ? null
        : stored;
    final configured = destination != null;
    // Only a build with Google can be in a shared pantry.
    final sharedPantry =
        driveAvailable && ref.watch(syncMembershipProvider).value != null;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.settingsSectionBackup,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            key: const Key('settings_backup_destination_status'),
            switch (destination) {
              null => l10n.settingsBackupFolderNotChosen,
              // The name is the label to show, falling back to the URI on the
              // off chance it was not captured.
              SafBackupDestination(:final folderUri, :final folderName) =>
                l10n.settingsBackupFolderChosen(folderName ?? folderUri),
              DriveBackupDestination(:final accountEmail) =>
                accountEmail == null
                    ? l10n.settingsBackupDriveChosenNoAccount
                    : l10n.settingsBackupDriveChosen(accountEmail),
            },
          ),
          if (destination is DriveBackupDestination && reconnectNeeded) ...[
            const SizedBox(height: 8),
            Text(
              key: const Key('settings_backup_drive_reconnect_needed'),
              l10n.settingsBackupDriveReconnectNeeded,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(
                  key: const Key('settings_backup_choose_folder'),
                  onPressed: () => _chooseFolder(context, controller),
                  child: Text(
                    destination is SafBackupDestination
                        ? l10n.settingsBackupChangeFolder
                        : l10n.settingsBackupChooseFolder,
                  ),
                ),
                if (driveAvailable)
                  FilledButton.tonal(
                    key: const Key('settings_backup_connect_drive'),
                    onPressed: () => _connectDrive(context, controller),
                    child: Text(
                      destination is DriveBackupDestination
                          ? l10n.settingsBackupReconnectDrive
                          : l10n.settingsBackupUseDrive,
                    ),
                  ),
                if (configured)
                  OutlinedButton(
                    key: const Key('settings_backup_forget_folder'),
                    onPressed: () async {
                      await controller.forgetDestination();
                    },
                    child: Text(l10n.settingsBackupForgetFolder),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<int>(
            key: const Key('settings_backup_retention'),
            initialValue: settings?.retainedSnapshots ?? 5,
            decoration: InputDecoration(
              labelText: l10n.settingsBackupRetentionLabel,
            ),
            items: [
              for (final option in _retentionOptions)
                DropdownMenuItem<int>(
                  value: option,
                  child: Text(
                    option == 0
                        ? l10n.settingsBackupRetentionNever
                        : l10n.settingsBackupRetentionCount(option),
                  ),
                ),
            ],
            onChanged: (value) {
              if (value != null) {
                repository.setRetainedSnapshots(value);
              }
            },
          ),
          const Divider(height: 32),
          SwitchListTile(
            key: const Key('settings_auto_backup'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.settingsAutoBackup),
            value: settings?.autoBackup ?? false,
            onChanged: (value) => repository.setAutoBackup(enabled: value),
          ),
          const SizedBox(height: 4),
          Text(
            settings?.lastBackupAt != null
                ? l10n.settingsLastBackupAt(
                    _formatLastBackupAt(context, settings!.lastBackupAt!),
                  )
                : l10n.settingsLastBackupNever,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 8,
              children: [
                TextButton(
                  key: const Key('settings_backup_now'),
                  onPressed: configured
                      ? () => _backupNow(context, controller, destination)
                      : null,
                  child: Text(l10n.settingsBackupNow),
                ),
                TextButton(
                  key: const Key('settings_backup_restore'),
                  onPressed: configured
                      ? () => _restore(
                          context,
                          controller,
                          destination,
                          sharedPantry: sharedPantry,
                        )
                      : null,
                  child: Text(l10n.backupRestoreAction),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _chooseFolder(
    BuildContext context,
    BackupDestinationController controller,
  ) async {
    // `false` means the user dismissed the picker without choosing a
    // folder — a deliberate cancellation, not a failure, so nothing is shown
    // for it; settings are left exactly as `chooseFolder` found them.
    await controller.chooseFolder();
  }

  Future<void> _connectDrive(
    BuildContext context,
    BackupDestinationController controller,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final result = await controller.connectDrive();
    final message = switch (result) {
      Success<bool>(value: true) => l10n.backupDriveConnected,
      // Canceled in the Google UI: a deliberate choice, nothing to say.
      Success<bool>() => null,
      FailureResult<bool>(:final failure)
          when failure.cause == BackupFailureReason.authorizationRequired =>
        l10n.backupErrorAuthorizationRequired,
      FailureResult<bool>() => l10n.backupErrorDriveConnect,
    };
    if (message != null) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _backupNow(
    BuildContext context,
    BackupDestinationController controller,
    BackupDestination? destination,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final result = await controller.backupNow();
    messenger.showSnackBar(
      SnackBar(
        content: Text(switch (result) {
          Success<void>() => l10n.backupUploadSucceeded,
          FailureResult<void>(:final failure) => backupFailureMessage(
            l10n,
            failure,
            destination: destination,
          ),
        }),
      ),
    );
  }

  Future<void> _restore(
    BuildContext context,
    BackupDestinationController controller,
    BackupDestination? destination, {
    required bool sharedPantry,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final result = await showBackupRestoreFlow(
      context: context,
      controller: controller,
      sharedPantry: sharedPantry,
    );
    // `null` means the user backed out of the picker or the confirmation;
    // saying nothing is the right feedback for a deliberate cancellation.
    if (result == null) {
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(switch (result) {
          Success<void>() => l10n.backupRestoreSucceeded,
          FailureResult<void>(:final failure) => backupFailureMessage(
            l10n,
            failure,
            destination: destination,
          ),
        }),
      ),
    );
  }
}

/// Formats [instant] (stored in UTC) in the user's local time and locale,
/// matching the convention used for snapshot dates in `backup_restore_dialog`.
String _formatLastBackupAt(BuildContext context, DateTime instant) {
  final locale = Localizations.localeOf(context).toString();
  return DateFormat.yMMMd(locale).add_Hm().format(instant.toLocal());
}
