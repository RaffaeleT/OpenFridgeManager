import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/result.dart';
import '../../../data/drive/backup_failure_reason.dart';
import '../../../data/drive/backup_snapshot.dart';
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
class DriveRestoreDialog extends StatefulWidget {
  /// Creates the restore picker for [controller].
  const DriveRestoreDialog({required this.controller, super.key});

  /// The controller used to list snapshots and perform the restore.
  final BackupDestinationController controller;

  @override
  State<DriveRestoreDialog> createState() => _DriveRestoreDialogState();
}

class _DriveRestoreDialogState extends State<DriveRestoreDialog> {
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
      title: Text(l10n.driveRestoreTitle),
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
                driveFailureMessage(l10n, failure),
              ),
              Success<List<BackupSnapshot>>(:final value) when value.isEmpty =>
                Text(l10n.driveRestoreEmpty),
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
          key: const Key('drive_restore_cancel'),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.actionCancel),
        ),
      ],
    );
  }

  Widget _snapshotTile(BuildContext context, BackupSnapshot snapshot) {
    final l10n = AppLocalizations.of(context)!;
    return ListTile(
      key: Key('drive_snapshot_${snapshot.uri}'),
      title: Text(formatSnapshotDate(context, snapshot.createdAt)),
      subtitle: Text(
        l10n.driveRestoreSnapshotSubtitle(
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
Future<Result<void>?> showDriveRestoreFlow({
  required BuildContext context,
  required BackupDestinationController controller,
}) async {
  final selected = await showDialog<BackupSnapshot>(
    context: context,
    builder: (_) => DriveRestoreDialog(controller: controller),
  );
  if (selected == null || !context.mounted) {
    return null;
  }

  final l10n = AppLocalizations.of(context)!;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.driveRestoreConfirmTitle),
      content: Text(
        l10n.driveRestoreConfirmBody(
          formatSnapshotDate(dialogContext, selected.createdAt),
        ),
      ),
      actions: [
        TextButton(
          key: const Key('drive_restore_confirm_cancel'),
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.actionCancel),
        ),
        TextButton(
          key: const Key('drive_restore_confirm_ok'),
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(dialogContext).colorScheme.error,
          ),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(l10n.driveRestoreAction),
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
/// can do about it.
///
/// TODO(S5): `folderNotChosen` and `permissionRevoked` fall back to the
/// generic message below because the SAF-specific l10n strings for them do
/// not exist yet; wiring proper copy for those two reasons is S5's job, not
/// this storage-layer refactor's.
String driveFailureMessage(AppLocalizations l10n, Failure failure) {
  return switch (failure.cause) {
    BackupFailureReason.corruptedSnapshot => l10n.driveErrorCorruptedSnapshot,
    BackupFailureReason.incompatibleSchema => l10n.driveErrorIncompatibleSchema,
    BackupFailureReason.io => l10n.driveErrorIo,
    BackupFailureReason.snapshotNotFound => l10n.driveErrorSnapshotNotFound,
    _ => l10n.driveErrorUnexpected,
  };
}
