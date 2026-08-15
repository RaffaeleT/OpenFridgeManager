import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/result.dart';
import '../../../data/repositories/repository_providers.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../backup_destination_controller.dart';
import '../settings_providers.dart';
import 'backup_restore_dialog.dart';

/// Options offered by the retention selector, mapped onto
/// `app_settings.retained_snapshots`.
///
/// `0` means "never delete old snapshots", not "keep zero" — see the column
/// doc in `lib/data/db/tables/app_settings.dart`. Kept as an explicit list
/// (rather than derived from arbitrary user input) so the selector can only
/// ever produce one of these four well-understood values.
const List<int> _retentionOptions = [1, 5, 10, 0];

/// Settings section: backup destination status, choose/change/forget folder,
/// snapshot retention, automatic backup toggle, and last backup timestamp.
class BackupDestinationSection extends ConsumerWidget {
  const BackupDestinationSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final repository = ref.watch(appSettingsRepositoryProvider);
    final controller = ref.watch(backupDestinationControllerProvider);
    final settingsAsync = ref.watch(watchAppSettingsProvider);
    final settings = settingsAsync.value;
    // A non-null `backupFolderUri` is what "a backup destination is
    // configured" means; `backupFolderName` is the human-readable label to
    // show, falling back to the URI on the off chance the name was not
    // captured (the schema allows it to be null while the URI is not).
    final folderUri = settings?.backupFolderUri;
    final folderChosen = folderUri != null;
    final folderLabel = settings?.backupFolderName ?? folderUri;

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
            folderChosen
                ? l10n.settingsBackupFolderChosen(folderLabel!)
                : l10n.settingsBackupFolderNotChosen,
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 8,
              children: [
                FilledButton(
                  key: const Key('settings_backup_choose_folder'),
                  onPressed: () => _chooseFolder(context, controller),
                  child: Text(
                    folderChosen
                        ? l10n.settingsBackupChangeFolder
                        : l10n.settingsBackupChooseFolder,
                  ),
                ),
                if (folderChosen)
                  OutlinedButton(
                    key: const Key('settings_backup_forget_folder'),
                    onPressed: () async {
                      await controller.forgetFolder();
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
                  onPressed: folderChosen
                      ? () => _backupNow(context, controller)
                      : null,
                  child: Text(l10n.settingsBackupNow),
                ),
                TextButton(
                  key: const Key('settings_backup_restore'),
                  onPressed: folderChosen
                      ? () => _restore(context, controller)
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
          Success<void>() => l10n.backupUploadSucceeded,
          FailureResult<void>(:final failure) => backupFailureMessage(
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
    final result = await showBackupRestoreFlow(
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
          Success<void>() => l10n.backupRestoreSucceeded,
          FailureResult<void>(:final failure) => backupFailureMessage(
            l10n,
            failure,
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
