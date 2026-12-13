import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/result.dart';
import '../../../data/backup/backup_failure_reason.dart';
import '../../../data/backup/backup_snapshot.dart';
import '../../../domain/entities/entities.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../backup_destination_controller.dart';

/// Lets the user pick a snapshot and confirm replacing their local data.
///
/// # Why the flow is two steps
///
/// Restoring is irreversible and destroys data the user cannot get back from
/// anywhere else. Picking from a list and confirming are therefore kept as two
/// distinct, separately-dismissible decisions: the list answers "which
/// backup", the confirmation answers "yes, I accept losing what is here now"
/// and names the snapshot's date so the second decision is made with the
/// consequence in view, not from memory of what was tapped.
///
/// The confirm button is deliberately *not* styled as the safe default; the
/// dialog spells out what is lost rather than saying "are you sure?".
class BackupRestoreDialog extends StatefulWidget {
  /// Creates the restore picker for [controller].
  const BackupRestoreDialog({required this.controller, super.key});

  /// The controller used to list snapshots and perform the restore.
  final BackupDestinationController controller;

  @override
  State<BackupRestoreDialog> createState() => _BackupRestoreDialogState();
}

class _BackupRestoreDialogState extends State<BackupRestoreDialog> {
  late Future<Result<List<BackupSnapshot>>> _snapshots;

  @override
  void initState() {
    super.initState();
    _snapshots = widget.controller.listSnapshots();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.backupRestoreTitle),
      content: SizedBox(
        width: double.maxFinite,
        child: FutureBuilder<Result<List<BackupSnapshot>>>(
          future: _snapshots,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final result = snapshot.data!;
            return switch (result) {
              FailureResult<List<BackupSnapshot>>(:final failure) => Text(
                backupFailureMessage(l10n, failure),
              ),
              Success<List<BackupSnapshot>>(:final value) when value.isEmpty =>
                Text(l10n.backupRestoreEmpty),
              Success<List<BackupSnapshot>>(:final value) => ListView.builder(
                shrinkWrap: true,
                itemCount: value.length,
                itemBuilder: (context, index) =>
                    _snapshotTile(context, value[index]),
              ),
            };
          },
        ),
      ),
      actions: [
        TextButton(
          key: const Key('backup_restore_cancel'),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.actionCancel),
        ),
      ],
    );
  }

  Widget _snapshotTile(BuildContext context, BackupSnapshot snapshot) {
    final l10n = AppLocalizations.of(context)!;
    return ListTile(
      key: Key('backup_snapshot_${snapshot.uri}'),
      title: Text(formatSnapshotDate(context, snapshot.createdAt)),
      subtitle: Text(
        l10n.backupRestoreSnapshotSubtitle(
          formatBytes(snapshot.sizeBytes),
          '${snapshot.schemaVersion ?? '?'}',
          snapshot.deviceId ?? '?',
        ),
      ),
      onTap: () => Navigator.of(context).pop(snapshot),
    );
  }
}

/// Shows the picker, then the destructive confirmation, then restores.
///
/// Returns the [Result] of the restore, or `null` when the user backed out at
/// either step.
///
/// With [sharedPantry] the confirmation also says that the restore takes this
/// device back, not the pantry (ADR-11, D7).
Future<Result<void>?> showBackupRestoreFlow({
  required BuildContext context,
  required BackupDestinationController controller,
  bool sharedPantry = false,
}) async {
  final selected = await showDialog<BackupSnapshot>(
    context: context,
    builder: (_) => BackupRestoreDialog(controller: controller),
  );
  if (selected == null || !context.mounted) {
    return null;
  }

  final l10n = AppLocalizations.of(context)!;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.backupRestoreConfirmTitle),
      content: SingleChildScrollView(
        child: Text(
          [
            l10n.backupRestoreConfirmBody(
              formatSnapshotDate(dialogContext, selected.createdAt),
            ),
            if (sharedPantry) l10n.backupRestoreConfirmShared,
          ].join('\n\n'),
        ),
      ),
      actions: [
        TextButton(
          key: const Key('backup_restore_confirm_cancel'),
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.actionCancel),
        ),
        TextButton(
          key: const Key('backup_restore_confirm_ok'),
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(dialogContext).colorScheme.error,
          ),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(l10n.backupRestoreAction),
        ),
      ],
    ),
  );
  if (confirmed != true) {
    return null;
  }

  return controller.restore(selected);
}

/// Formats [instant] (stored in UTC) in the user's local time and locale.
String formatSnapshotDate(BuildContext context, DateTime instant) {
  final locale = Localizations.localeOf(context).toString();
  return DateFormat.yMMMd(locale).add_Hm().format(instant.toLocal());
}

/// Formats a byte count for display.
String formatBytes(int bytes) {
  if (bytes < 1024) {
    return '$bytes B';
  }
  if (bytes < 1024 * 1024) {
    return '${(bytes / 1024).toStringAsFixed(0)} KB';
  }
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

/// Maps a backup [failure] onto a localized, actionable message.
///
/// Switches on the typed [BackupFailureReason] rather than the message text so
/// the user is told the one thing that differs between these cases: what *they*
/// can do about it. `folderNotChosen` and `permissionRevoked` each name the
/// specific remedy (choose a folder, re-grant access) rather than falling back
/// to the generic "unexpected" message, since both are recoverable by a
/// concrete action available right here in Settings.
///
/// [destination] is the active destination, when the caller knows it: the
/// remedy for `permissionRevoked` differs — choose the SAF folder again, or
/// reconnect Google Drive, which recreates a missing folder (ADR-11, D1).
String backupFailureMessage(
  AppLocalizations l10n,
  Failure failure, {
  BackupDestination? destination,
}) {
  return switch (failure.cause) {
    BackupFailureReason.folderNotChosen => l10n.backupErrorFolderNotChosen,
    BackupFailureReason.permissionRevoked
        when destination is DriveBackupDestination =>
      l10n.backupErrorDriveFolderUnavailable,
    BackupFailureReason.permissionRevoked => l10n.backupErrorPermissionRevoked,
    BackupFailureReason.authorizationRequired =>
      l10n.backupErrorAuthorizationRequired,
    BackupFailureReason.corruptedSnapshot => l10n.backupErrorCorruptedSnapshot,
    BackupFailureReason.incompatibleSchema =>
      l10n.backupErrorIncompatibleSchema,
    BackupFailureReason.io => l10n.backupErrorIo,
    BackupFailureReason.snapshotNotFound => l10n.backupErrorSnapshotNotFound,
    _ => l10n.backupErrorUnexpected,
  };
}
