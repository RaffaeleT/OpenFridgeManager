import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../data/sync/drive_file_id.dart';
import '../../../data/sync/drive_pantry_membership.dart';
import '../../../data/sync/sync_engine.dart';
import '../../../l10n/generated/app_localizations.dart';

/// A yes/no confirmation whose yes is destructive. `false` when dismissed.
Future<bool> confirmSharingAction(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(child: Text(body)),
      actions: [
        TextButton(
          key: const Key('sharing_confirm_cancel'),
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(AppLocalizations.of(context)!.actionCancel),
        ),
        TextButton(
          key: const Key('sharing_confirm_ok'),
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(action),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// The user's answer to [showOwnPantryDialog].
sealed class OwnPantryChoice {
  const OwnPantryChoice();
}

/// Join this pantry of the connected account.
final class JoinOwnPantry extends OwnPantryChoice {
  const JoinOwnPantry(this.fileId);

  final String fileId;
}

/// Paste the code of another pantry instead.
final class UsePantryCode extends OwnPantryChoice {
  const UsePantryCode();
}

/// Offers the [pantries] the account already created, when creating
/// ([offerCode] `false`) or joining. `null` when dismissed.
Future<OwnPantryChoice?> showOwnPantryDialog(
  BuildContext context, {
  required List<DrivePantryFile> pantries,
  required bool offerCode,
}) {
  return showDialog<OwnPantryChoice>(
    context: context,
    builder: (context) {
      final l10n = AppLocalizations.of(context)!;
      final locale = Localizations.localeOf(context).toString();
      return AlertDialog(
        title: Text(
          offerCode ? l10n.sharingFoundTitle : l10n.sharingExistingTitle,
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                offerCode ? l10n.sharingFoundBody : l10n.sharingExistingBody,
              ),
              for (final pantry in pantries)
                ListTile(
                  key: Key('sharing_own_${pantry.id}'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(switch (pantry.createdAt) {
                    null => l10n.sharingFoundUnknownDate,
                    final createdAt => l10n.sharingFoundCreatedAt(
                      DateFormat.yMMMd(locale)
                          .add_Hm()
                          .format(createdAt.toLocal()),
                    ),
                  }),
                  trailing: Text(l10n.sharingJoin),
                  onTap: () =>
                      Navigator.of(context).pop(JoinOwnPantry(pantry.id)),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.actionCancel),
          ),
          if (offerCode)
            TextButton(
              key: const Key('sharing_use_code'),
              onPressed: () => Navigator.of(context).pop(const UsePantryCode()),
              child: Text(l10n.sharingUseCode),
            ),
        ],
      );
    },
  );
}

/// Asks for an invitation code or link; returns the file id, or `null`.
///
/// Says that the code works only for an account already invited, and which
/// account this app uses ([accountEmail], when known): access comes from the
/// invitation, not from the code (ADR-11, E10).
Future<String?> showPantryCodeDialog(
  BuildContext context, {
  String? accountEmail,
}) => showDialog<String>(
  context: context,
  builder: (context) => _PantryCodeDialog(accountEmail: accountEmail),
);

class _PantryCodeDialog extends StatefulWidget {
  const _PantryCodeDialog({this.accountEmail});

  final String? accountEmail;

  @override
  State<_PantryCodeDialog> createState() => _PantryCodeDialogState();
}

class _PantryCodeDialogState extends State<_PantryCodeDialog> {
  final TextEditingController _controller = TextEditingController();
  bool _invalid = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final fileId = extractDriveFileId(_controller.text);
    if (fileId == null) {
      setState(() => _invalid = true);
      return;
    }
    Navigator.of(context).pop(fileId);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.sharingCodeDialogTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              key: const Key('sharing_code_dialog_hint'),
              l10n.sharingCodeDialogHint,
            ),
            if (widget.accountEmail case final email?)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  key: const Key('sharing_code_account'),
                  l10n.sharingCodeDialogAccount(email),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            TextField(
              key: const Key('sharing_code_field'),
              controller: _controller,
              autofocus: true,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: l10n.sharingCodeFieldLabel,
                errorText: _invalid ? l10n.sharingCodeInvalid : null,
                errorMaxLines: 3,
              ),
              onSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.actionCancel),
        ),
        TextButton(
          key: const Key('sharing_code_ok'),
          onPressed: _submit,
          child: Text(l10n.sharingContinue),
        ),
      ],
    );
  }
}

/// "Unisci o Sostituisci" (ADR-11, D6): **no default** — nothing is selected
/// and "continue" is disabled until the user picks one. `null` when
/// dismissed.
Future<JoinMode?> showJoinModeDialog(
  BuildContext context,
  JoinPreview preview,
) => showDialog<JoinMode>(
  context: context,
  builder: (context) => _JoinModeDialog(preview),
);

class _JoinModeDialog extends StatefulWidget {
  const _JoinModeDialog(this.preview);

  final JoinPreview preview;

  @override
  State<_JoinModeDialog> createState() => _JoinModeDialogState();
}

class _JoinModeDialogState extends State<_JoinModeDialog> {
  JoinMode? _mode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final preview = widget.preview;
    return AlertDialog(
      title: Text(l10n.sharingChoiceTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.sharingChoiceCounts(
                preview.localProducts,
                preview.localCategories,
                preview.localLocations,
                preview.remoteProducts,
                preview.remoteCategories,
                preview.remoteLocations,
              ),
            ),
            if (preview.localModifiedBuiltIns > 0)
              Text(
                l10n.sharingChoiceModifiedBuiltIns(
                  preview.localModifiedBuiltIns,
                ),
              ),
            const SizedBox(height: 8),
            RadioGroup<JoinMode>(
              groupValue: _mode,
              onChanged: (mode) => setState(() => _mode = mode),
              child: Column(
                children: [
                  RadioListTile<JoinMode>(
                    key: const Key('sharing_mode_merge'),
                    contentPadding: EdgeInsets.zero,
                    value: JoinMode.merge,
                    title: Text(l10n.sharingMerge),
                    subtitle: Text(l10n.sharingMergeHint),
                  ),
                  RadioListTile<JoinMode>(
                    key: const Key('sharing_mode_replace'),
                    contentPadding: EdgeInsets.zero,
                    value: JoinMode.replace,
                    title: Text(l10n.sharingReplace),
                    subtitle: Text(l10n.sharingReplaceHint),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.actionCancel),
        ),
        TextButton(
          key: const Key('sharing_mode_continue'),
          onPressed: _mode == null
              ? null
              : () => Navigator.of(context).pop(_mode),
          child: Text(l10n.sharingContinue),
        ),
      ],
    );
  }
}

/// How the user confirmed a "Sostituisci".
enum ReplaceConfirmation { backupFirst, withoutBackup }

/// The confirmation of "Sostituisci": after a successful backup, or
/// explicitly without one (ADR-11, D6). `null` when dismissed.
Future<ReplaceConfirmation?> showReplaceConfirmDialog(
  BuildContext context, {
  required bool canBackup,
}) {
  return showDialog<ReplaceConfirmation>(
    context: context,
    builder: (context) {
      final l10n = AppLocalizations.of(context)!;
      return AlertDialog(
        title: Text(l10n.sharingReplaceTitle),
        content: SingleChildScrollView(child: Text(l10n.sharingReplaceBody)),
        actions: [
          TextButton(
            key: const Key('sharing_replace_cancel'),
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.actionCancel),
          ),
          TextButton(
            key: const Key('sharing_replace_without_backup'),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () =>
                Navigator.of(context).pop(ReplaceConfirmation.withoutBackup),
            child: Text(l10n.sharingReplaceWithoutBackup),
          ),
          if (canBackup)
            TextButton(
              key: const Key('sharing_replace_with_backup'),
              onPressed: () =>
                  Navigator.of(context).pop(ReplaceConfirmation.backupFirst),
              child: Text(l10n.sharingReplaceWithBackup),
            ),
        ],
      );
    },
  );
}
