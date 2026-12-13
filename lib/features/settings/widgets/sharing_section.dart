import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/result.dart';
import '../../../data/google/google_auth_providers.dart';
import '../../../data/google/google_scopes.dart';
import '../../../data/repositories/repository_providers.dart';
import '../../../data/sync/drive_pantry_membership.dart';
import '../../../data/sync/sync_engine.dart';
import '../../../data/sync/sync_providers.dart';
import '../../../data/sync/sync_transport.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../backup_destination_controller.dart';
import '../sharing_controller.dart';
import '../sharing_providers.dart';
import 'backup_restore_dialog.dart';
import 'sharing_dialogs.dart';

/// Settings section of the shared pantry (ADR-11, D6): state, create, join,
/// invite, members, leave and delete.
///
/// Absent, like the Drive backup, in a build without Google configured (D8).
/// A device that is not in a pantry reads only its database: Google is
/// reached only when the user taps a button.
class SharingSection extends ConsumerStatefulWidget {
  const SharingSection({super.key});

  @override
  ConsumerState<SharingSection> createState() => _SharingSectionState();
}

class _SharingSectionState extends ConsumerState<SharingSection> {
  final TextEditingController _email = TextEditingController();
  String? _emailError;

  /// An action is under way, dialogs included: the buttons are disabled.
  bool _busy = false;

  /// Waiting for Drive or the database, not for the user: progress is shown.
  bool _working = false;

  SharingController get _controller => ref.read(sharingControllerProvider);

  AppLocalizations get _l10n => AppLocalizations.of(context)!;

  /// Whether the pantry asks for `drive.file` only (build option
  /// `SYNC_DRIVE_SCOPE=file`), with which another account cannot open the
  /// file even when invited (ADR-11, E5 and E10).
  bool get _limitedScope =>
      !ref.read(pantryScopesProvider).contains(googleDriveScope);

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(googleAuthServiceProvider).isAvailable) {
      return const SizedBox.shrink();
    }
    final l10n = _l10n;
    final membership = ref.watch(syncMembershipProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.sharingTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              if (_working) const LinearProgressIndicator(),
              // Nothing until the database answered: never offer "create" to
              // a member.
              if (membership.hasValue)
                ...switch (membership.value) {
                  null => _notMember(),
                  final member => _member(member),
                },
            ],
          ),
        ),
        const Divider(),
      ],
    );
  }

  List<Widget> _notMember() {
    final l10n = _l10n;
    return [
      Text(key: const Key('sharing_status'), l10n.sharingNotMember),
      const SizedBox(height: 4),
      Text(l10n.sharingIntro, style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          FilledButton(
            key: const Key('sharing_create'),
            onPressed: _busy ? null : () => _run(_create),
            child: Text(l10n.sharingCreate),
          ),
          FilledButton.tonal(
            key: const Key('sharing_join'),
            onPressed: _busy ? null : () => _run(_join),
            child: Text(l10n.sharingJoin),
          ),
        ],
      ),
    ];
  }

  List<Widget> _member(SyncMembership member) {
    final l10n = _l10n;
    final theme = Theme.of(context);
    final file = ref.watch(pantryFileProvider(member.fileId));
    final status = ref.watch(sharingSyncStatusProvider);
    final info = file.hasError ? null : file.value;
    final owner = info?.ownedByMe ?? false;
    // The running cycle's failure, or else what reading the file said.
    final failure =
        status.failure ??
        switch (file.error) {
          null => null,
          final error => _reasonOfError(error),
        };
    final technical = failure == null
        ? null
        : _technicalDetails(
            failure,
            status.failure != null
                ? _httpOfFailure(status.lastResult!.failureOrNull!)
                : _httpOfError(file.error!),
          );

    return [
      Text(key: const Key('sharing_status'), switch (info) {
        null => l10n.sharingInPantry,
        DrivePantryFile(ownedByMe: true) => l10n.sharingOwner,
        DrivePantryFile(:final ownerEmail?) => l10n.sharingMemberOf(ownerEmail),
        _ => l10n.sharingMember,
      }),
      const SizedBox(height: 4),
      Text(key: const Key('sharing_last_sync'), switch (member.lastSyncAt) {
        null => l10n.sharingNeverSynced,
        final at => l10n.sharingLastSync(_formatDate(at)),
      }, style: theme.textTheme.bodySmall),
      if (failure != null) ...[
        const SizedBox(height: 8),
        Text(
          key: const Key('sharing_error'),
          _errorMessage(failure),
          style: TextStyle(color: theme.colorScheme.error),
        ),
        if (technical != null) _detailsText(technical),
      ],
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          FilledButton(
            key: const Key('sharing_sync_now'),
            onPressed: _busy || status.running ? null : () => _run(_syncNow),
            child: Text(l10n.sharingSyncNow),
          ),
          if (failure == SyncFailureReason.authorizationRequired)
            FilledButton.tonal(
              key: const Key('sharing_reconnect'),
              onPressed: _busy ? null : () => _run(() => _reconnect(member)),
              child: Text(l10n.sharingReconnect),
            ),
          if (file.hasError)
            OutlinedButton(
              key: const Key('sharing_retry'),
              onPressed: () =>
                  ref.invalidate(pantryFileProvider(member.fileId)),
              child: Text(l10n.sharingRetry),
            ),
        ],
      ),
      if (owner) ..._ownerControls(member),
      const SizedBox(height: 16),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          OutlinedButton(
            key: const Key('sharing_leave'),
            onPressed: _busy ? null : () => _run(_leave),
            child: Text(l10n.sharingLeave),
          ),
          if (owner)
            TextButton(
              key: const Key('sharing_delete'),
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
              ),
              onPressed: _busy ? null : () => _run(() => _delete(member)),
              child: Text(l10n.sharingDelete),
            ),
        ],
      ),
    ];
  }

  List<Widget> _ownerControls(SyncMembership member) {
    final l10n = _l10n;
    final theme = Theme.of(context);
    final members = ref.watch(pantryMembersProvider(member.fileId));
    // Invitation first, code after: the invitation is what grants access
    // (ADR-11, E10), the code only finds the file for whoever has it.
    return [
      const SizedBox(height: 16),
      Text(l10n.sharingCodeTitle, style: theme.textTheme.titleSmall),
      Text(
        key: const Key('sharing_invite_hint'),
        l10n.sharingInviteHint,
        style: theme.textTheme.bodySmall,
      ),
      TextField(
        key: const Key('sharing_invite_email'),
        controller: _email,
        keyboardType: TextInputType.emailAddress,
        autocorrect: false,
        decoration: InputDecoration(
          labelText: l10n.sharingInviteLabel,
          errorText: _emailError,
        ),
      ),
      if (_limitedScope) ...[
        const SizedBox(height: 4),
        Text(
          key: const Key('sharing_invite_limit'),
          l10n.sharingInviteLimit,
          style: theme.textTheme.bodySmall,
        ),
      ],
      const SizedBox(height: 4),
      FilledButton.tonal(
        key: const Key('sharing_invite'),
        onPressed: _busy ? null : () => _run(() => _invite(member)),
        child: Text(l10n.sharingInvite),
      ),
      const SizedBox(height: 8),
      Text(
        key: const Key('sharing_code_hint'),
        l10n.sharingCodeHint,
        style: theme.textTheme.bodySmall,
      ),
      const SizedBox(height: 4),
      Wrap(
        spacing: 8,
        children: [
          OutlinedButton(
            key: const Key('sharing_copy_code'),
            onPressed: () => _copy(member.fileId),
            child: Text(l10n.sharingCopyCode),
          ),
          OutlinedButton(
            key: const Key('sharing_copy_link'),
            onPressed: () =>
                _copy('https://drive.google.com/file/d/${member.fileId}/view'),
            child: Text(l10n.sharingCopyLink),
          ),
        ],
      ),
      const SizedBox(height: 16),
      Text(l10n.sharingMembersTitle, style: theme.textTheme.titleSmall),
      ...switch (members) {
        AsyncValue(hasError: true, :final error?) => [
          Text(_errorMessage(_reasonOfError(error))),
          if (_technicalDetails(_reasonOfError(error), _httpOfError(error))
              case final technical?)
            _detailsText(technical),
          TextButton(
            onPressed: () =>
                ref.invalidate(pantryMembersProvider(member.fileId)),
            child: Text(l10n.sharingRetry),
          ),
        ],
        AsyncValue(:final value?) => [
          for (final person in value) _memberTile(member, person),
          if (value.any((person) => person.fromFolder))
            Text(
              key: const Key('sharing_folder_access'),
              l10n.sharingFolderAccessHint,
              style: theme.textTheme.bodySmall,
            ),
        ],
        _ => const [LinearProgressIndicator()],
      },
    ];
  }

  Widget _memberTile(SyncMembership member, DrivePantryMember person) {
    final l10n = _l10n;
    final name =
        person.displayName ?? person.email ?? l10n.sharingMemberUnknown;
    final details = [
      if (person.isOwner)
        l10n.sharingMemberRoleOwner
      else if (person.displayName != null && person.email != null)
        person.email!,
      if (person.fromFolder) l10n.sharingMemberFromFolder,
    ];
    return ListTile(
      key: Key('sharing_member_${person.permissionId}'),
      contentPadding: EdgeInsets.zero,
      title: Text(name),
      subtitle: details.isEmpty ? null : Text(details.join('\n')),
      trailing: person.isOwner || person.fromFolder
          ? null
          : IconButton(
              key: Key('sharing_remove_${person.permissionId}'),
              tooltip: l10n.sharingRemoveMember,
              icon: const Icon(Icons.person_remove_outlined),
              onPressed: _busy
                  ? null
                  : () => _run(() => _remove(member, person, name)),
            ),
    );
  }

  /// Runs one action at a time, disabling the buttons meanwhile.
  Future<void> _run(Future<void> Function() action) async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  /// Shows the progress bar while [operation] runs.
  Future<T> _progress<T>(Future<T> operation) async {
    setState(() => _working = true);
    try {
      return await operation;
    } finally {
      if (mounted) {
        setState(() => _working = false);
      }
    }
  }

  /// Shows [message]. With [technical] details the snack bar stays until
  /// closed, so that they can be read and copied.
  void _say(String message, {String? technical}) {
    ScaffoldMessenger.of(context)
      // The latest outcome, not the queue of the previous ones.
      ..hideCurrentSnackBar()
      ..showSnackBar(
        technical == null
            ? SnackBar(content: Text(message))
            : SnackBar(
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [Text(message), _detailsText(technical)],
                ),
                showCloseIcon: true,
                action: SnackBarAction(
                  label: _l10n.sharingCopyDetails,
                  onPressed: () => _copy(technical),
                ),
              ),
      );
  }

  /// Says [message] for [failure], with its technical details if it has any.
  void _sayFailure(String message, Failure failure) => _say(
    message,
    technical: _technicalDetails(
      _reasonOfFailure(failure),
      _httpOfFailure(failure),
    ),
  );

  Widget _detailsText(String technical) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: SelectableText(
      key: const Key('sharing_error_details'),
      technical,
      style: const TextStyle(fontSize: 12),
    ),
  );

  /// What tells apart the causes behind one message of an access error: the
  /// HTTP answer, the account asking and the scope asked for. `null` for the
  /// other errors.
  String? _technicalDetails(SyncFailureReason reason, SyncHttpError? http) {
    switch (reason) {
      case SyncFailureReason.notFound ||
          SyncFailureReason.accessDenied ||
          SyncFailureReason.authorizationRequired ||
          SyncFailureReason.unexpected:
        break;
      default:
        return null;
    }
    final email = ref.read(googleAuthServiceProvider).currentAccount?.email;
    final scopes = ref
        .read(pantryScopesProvider)
        .map((scope) => scope.split('/').last);
    return _l10n.sharingErrorDetails(
      [
        if (http != null) 'HTTP ${http.statusCode}',
        if (http != null && http.reasons.isNotEmpty)
          'reason: ${http.reasons.join(', ')}',
        if (email != null) 'account: $email',
        'scope: ${scopes.join(', ')}',
      ].join(' · '),
    );
  }

  /// Shows the error of [result]; returns its value, or `null` on failure.
  T? _unwrap<T>(Result<T> result) {
    switch (result) {
      case Success<T>(:final value):
        return value;
      case FailureResult<T>(:final failure):
        _sayFailure(_errorMessage(_reasonOfFailure(failure)), failure);
        return null;
    }
  }

  Future<void> _create() async {
    final found = await _progress(_controller.findOwnPantries());
    if (!mounted) {
      return;
    }
    final pantries = _unwrap(found);
    // `null`: failed, already reported, or canceled in the Google UI.
    if (pantries == null) {
      return;
    }
    if (pantries.isNotEmpty) {
      final choice = await showOwnPantryDialog(
        context,
        pantries: pantries,
        offerCode: false,
      );
      if (choice is JoinOwnPantry && mounted) {
        await _joinFile(choice.fileId);
      }
      return;
    }
    final result = await _progress(_controller.createPantry());
    if (mounted && _unwrap(result) != null) {
      _say(_l10n.sharingCreated);
    }
  }

  Future<void> _join() async {
    final found = await _progress(_controller.findOwnPantries());
    if (!mounted) {
      return;
    }
    final pantries = _unwrap(found);
    if (pantries == null) {
      return;
    }
    OwnPantryChoice? choice = const UsePantryCode();
    if (pantries.isNotEmpty) {
      choice = await showOwnPantryDialog(
        context,
        pantries: pantries,
        offerCode: true,
      );
    }
    if (!mounted) {
      return;
    }
    final fileId = switch (choice) {
      null => null,
      JoinOwnPantry(:final fileId) => fileId,
      UsePantryCode() => await showPantryCodeDialog(
        context,
        accountEmail: ref.read(googleAuthServiceProvider).currentAccount?.email,
      ),
    };
    if (fileId != null && mounted) {
      await _joinFile(fileId);
    }
  }

  Future<void> _joinFile(String fileId) async {
    final previewed = await _progress(_controller.previewJoin(fileId));
    if (!mounted) {
      return;
    }
    final JoinPreview preview;
    switch (previewed) {
      case Success(:final value):
        preview = value;
      case FailureResult(:final failure):
        _sayFailure(_joinErrorMessage(_reasonOfFailure(failure)), failure);
        return;
    }
    var mode = JoinMode.merge;
    if (preview.requiresChoice) {
      final chosen = await showJoinModeDialog(context, preview);
      if (chosen == null || !mounted) {
        return;
      }
      mode = chosen;
    }
    if (mode == JoinMode.replace && !await _confirmReplace()) {
      return;
    }
    if (!mounted) {
      return;
    }
    final result = await _progress(_controller.join(fileId, mode));
    if (!mounted) {
      return;
    }
    final failure = result.failureOrNull;
    if (failure != null) {
      _sayFailure(_joinErrorMessage(_reasonOfFailure(failure)), failure);
      return;
    }
    final report = result.valueOrNull;
    if (report != null) {
      _say(
        report.uploadPending
            ? _l10n.sharingJoinedUploadPending
            : _l10n.sharingJoined,
      );
    }
  }

  /// Confirms "Sostituisci", backing up first if asked. `false` to abort.
  Future<bool> _confirmReplace() async {
    final settings = await ref
        .read(appSettingsRepositoryProvider)
        .ensureSettings();
    if (!mounted) {
      return false;
    }
    final confirmation = await showReplaceConfirmDialog(
      context,
      canBackup: settings.backupDestination != null,
    );
    if (confirmation == null || !mounted) {
      return false;
    }
    if (confirmation == ReplaceConfirmation.withoutBackup) {
      return true;
    }
    final destination = settings.backupDestination;
    final backup = await _progress(
      ref.read(backupDestinationControllerProvider).backupNow(),
    );
    if (!mounted) {
      return false;
    }
    final failure = backup.failureOrNull;
    if (failure != null) {
      _say(
        _l10n.sharingReplaceBackupFailed(
          backupFailureMessage(_l10n, failure, destination: destination),
        ),
      );
      return false;
    }
    return true;
  }

  Future<void> _syncNow() async {
    final result = await _progress(_controller.syncNow());
    if (mounted && result != null && _unwrap(result) != null) {
      _say(_l10n.sharingSyncDone);
    }
  }

  Future<void> _reconnect(SyncMembership member) async {
    final result = await _progress(_controller.reconnect());
    if (!mounted) {
      return;
    }
    if (_unwrap(result) ?? false) {
      ref
        ..invalidate(pantryFileProvider(member.fileId))
        ..invalidate(pantryMembersProvider(member.fileId));
    }
  }

  Future<void> _invite(SyncMembership member) async {
    final email = _email.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() => _emailError = _l10n.sharingInviteInvalid);
      return;
    }
    setState(() => _emailError = null);
    final result = await _progress(_controller.invite(member.fileId, email));
    if (!mounted) {
      return;
    }
    if (result.isFailure) {
      _unwrap(result);
      return;
    }
    _email.clear();
    ref.invalidate(pantryMembersProvider(member.fileId));
    _say(_l10n.sharingInviteSent(email));
  }

  Future<void> _remove(
    SyncMembership member,
    DrivePantryMember person,
    String name,
  ) async {
    final confirmed = await confirmSharingAction(
      context,
      title: _l10n.sharingRemoveMemberTitle(name),
      body: _l10n.sharingRemoveMemberBody,
      action: _l10n.sharingRemoveMember,
    );
    if (!confirmed || !mounted) {
      return;
    }
    final result = await _progress(
      _controller.removeMember(member.fileId, person.permissionId),
    );
    if (!mounted) {
      return;
    }
    final failure = result.failureOrNull;
    if (failure != null) {
      _sayFailure(_removalErrorMessage(_reasonOfFailure(failure)), failure);
      return;
    }
    ref.invalidate(pantryMembersProvider(member.fileId));
  }

  Future<void> _leave() async {
    final confirmed = await confirmSharingAction(
      context,
      title: _l10n.sharingLeaveTitle,
      body: _l10n.sharingLeaveBody,
      action: _l10n.sharingLeave,
    );
    if (!confirmed || !mounted) {
      return;
    }
    final result = await _progress(_controller.leave());
    if (mounted && _unwrap(result) != null) {
      _say(_l10n.sharingLeft);
    }
  }

  Future<void> _delete(SyncMembership member) async {
    final confirmed = await confirmSharingAction(
      context,
      title: _l10n.sharingDeleteTitle,
      body: _l10n.sharingDeleteBody,
      action: _l10n.sharingDelete,
    );
    if (!confirmed || !mounted) {
      return;
    }
    final result = await _progress(_controller.deletePantry(member.fileId));
    if (mounted && _unwrap(result) != null) {
      _say(_l10n.sharingDeleted);
    }
  }

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      _say(_l10n.sharingCopied);
    }
  }

  SyncFailureReason _reasonOfFailure(Failure failure) {
    final cause = failure.cause;
    return cause is SyncFailureReason ? cause : SyncFailureReason.unexpected;
  }

  SyncHttpError? _httpOfFailure(Failure failure) {
    final details = failure.details;
    return details is SyncHttpError ? details : null;
  }

  SyncHttpError? _httpOfError(Object error) =>
      error is SyncTransportException ? error.http : null;

  /// The reason behind an error of a Drive provider.
  SyncFailureReason _reasonOfError(Object error) =>
      error is SyncTransportException
      ? syncFailureReasonOf(error.kind)
      : SyncFailureReason.unexpected;

  String _errorMessage(SyncFailureReason reason) {
    final l10n = _l10n;
    return switch (reason) {
      SyncFailureReason.notFound || SyncFailureReason.accessDenied =>
        _limitedScope
            ? '${l10n.sharingErrorNotAccessible} '
                  '${l10n.sharingErrorOtherAccountLimit}'
            : l10n.sharingErrorNotAccessible,
      SyncFailureReason.authorizationRequired =>
        l10n.sharingErrorAuthorizationRequired,
      SyncFailureReason.payloadTooNew => l10n.sharingErrorPayloadTooNew,
      SyncFailureReason.invalidFile ||
      SyncFailureReason.integrity => l10n.sharingErrorInvalidFile,
      SyncFailureReason.wrongPantry => l10n.sharingErrorWrongPantry,
      SyncFailureReason.network => l10n.sharingErrorNetwork,
      SyncFailureReason.suspended => l10n.sharingErrorBusy,
      SyncFailureReason.notMember ||
      SyncFailureReason.alreadyMember ||
      SyncFailureReason.unexpected => l10n.sharingErrorUnexpected,
    };
  }

  /// The error of a failed join. A file this account cannot see is, for the
  /// one joining, almost always a missing invitation, or one sent to another
  /// account: the code alone grants nothing (ADR-11, E10).
  String _joinErrorMessage(SyncFailureReason reason) => switch (reason) {
    SyncFailureReason.notFound || SyncFailureReason.accessDenied =>
      _limitedScope
          ? '${_l10n.sharingErrorNotInvited} '
                '${_l10n.sharingErrorOtherAccountLimit}'
          : _l10n.sharingErrorNotInvited,
    _ => _errorMessage(reason),
  };

  /// The error of a failed removal: it is the removal that did not work, not
  /// the pantry that cannot be reached.
  String _removalErrorMessage(SyncFailureReason reason) => switch (reason) {
    SyncFailureReason.network ||
    SyncFailureReason.authorizationRequired => _errorMessage(reason),
    SyncFailureReason.accessDenied => _l10n.sharingRemoveMemberRefused,
    _ => _l10n.sharingRemoveMemberFailed,
  };

  String _formatDate(DateTime instant) {
    final locale = Localizations.localeOf(context).toString();
    return DateFormat.yMMMd(locale).add_Hm().format(instant.toLocal());
  }
}
