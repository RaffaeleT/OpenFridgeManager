import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/result.dart';
import '../../../data/repositories/repository_providers.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../backup_destination_controller.dart';
import '../settings_providers.dart';
import 'drive_restore_dialog.dart';

/// Settings section: backup destination status, choose/forget folder,
/// automatic backup toggle, and last backup timestamp.
///
/// The `autoBackup` toggle and `lastBackupAt` display are backed directly by
/// `AppSettingsRepository`, so they work today. `chooseFolder`/`forgetFolder`/
/// `backupNow` go through [BackupDestinationController].
///
/// TODO(S5): this section (and its l10n strings, still named
/// `settingsDrive*`/`drive*`) still reads as a Google Drive account flow —
/// the UI redesign for the SAF folder picker belongs to S5, not this
/// provider/controller rewrite.
class DriveAccountSection extends ConsumerWidget {
  const DriveAccountSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final repository = ref.watch(appSettingsRepositoryProvider);
    final controller = ref.watch(backupDestinationControllerProvider);
    final settingsAsync = ref.watch(watchAppSettingsProvider);
    final settings = settingsAsync.value;
    // Schema v2: the configured backup destination, not the Drive account
    // email, is what "connected" means. `backupFolderName` is the label to show;
    // it falls back to the URI because the name is nullable in the schema while
    // a non-null URI already guarantees a destination exists. The real
    // folder-picker UI and its own l10n strings arrive with the SAF tasks.
    final folderUri = settings?.backupFolderUri;
    final connected = folderUri != null;
    final folderLabel = settings?.backupFolderName ?? folderUri;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.settingsSectionDrive,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            connected
                ? l10n.settingsDriveConnectedAs(folderLabel!)
                : l10n.settingsDriveNotConnected,
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: connected
                ? OutlinedButton(
                    key: const Key('settings_drive_disconnect'),
                    onPressed: () async {
                      await controller.forgetFolder();
                    },
                    child: Text(l10n.settingsDriveDisconnect),
                  )
                : FilledButton(
                    key: const Key('settings_drive_connect'),
                    onPressed: () async {
                      final chosen = await controller.chooseFolder();
                      if (!chosen && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(l10n.settingsDriveConnectFailed),
                          ),
                        );
                      }
                    },
                    child: Text(l10n.settingsDriveConnect),
                  ),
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
                ? l10n.settingsLastBackupAt(settings!.lastBackupAt!.toString())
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
                  onPressed: connected
                      ? () => _backupNow(context, controller)
                      : null,
                  child: Text(l10n.settingsBackupNow),
                ),
                TextButton(
                  key: const Key('settings_drive_restore'),
                  onPressed: connected
                      ? () => _restore(context, controller)
                      : null,
                  child: Text(l10n.driveRestoreAction),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _backupNow(
    BuildContext context,
    BackupDestinationController controller,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final result = await controller.backupNow();
    messenger.showSnackBar(
      SnackBar(
        content: Text(switch (result) {
          Success<void>() => l10n.driveBackupSucceeded,
          FailureResult<void>(:final failure) => driveFailureMessage(
            l10n,
            failure,
          ),
        }),
      ),
    );
  }

  Future<void> _restore(
    BuildContext context,
    BackupDestinationController controller,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final result = await showDriveRestoreFlow(
      context: context,
      controller: controller,
    );
    // `null` means the user backed out of the picker or the confirmation;
    // saying nothing is the right feedback for a deliberate cancellation.
    if (result == null) {
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(switch (result) {
          Success<void>() => l10n.driveRestoreSucceeded,
          FailureResult<void>(:final failure) => driveFailureMessage(
            l10n,
            failure,
          ),
        }),
      ),
    );
  }
}
