import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/off/off_contribution_providers.dart';
import '../../../data/repositories/repository_providers.dart';
import '../../../data/secure/off_credentials_resolver.dart';
import '../../../data/secure/off_credentials_store.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../settings_providers.dart';

/// Settings section: opt-in to contribute newly added products to Open Food
/// Facts, plus the OFF account credentials used to submit them.
///
/// The opt-in toggle is persisted in `app_settings.contributeToOff`.
/// Credentials never touch the database or a log: they are written straight
/// to [OffCredentialsStore] (`flutter_secure_storage` in production), and the
/// password field is always [obscureText]. The actual submission to Open Food
/// Facts is T12's responsibility; this section only collects and stores the
/// opt-in and the credentials T12 will read.
class OffContributionSection extends ConsumerStatefulWidget {
  const OffContributionSection({super.key});

  @override
  ConsumerState<OffContributionSection> createState() =>
      _OffContributionSectionState();
}

class _OffContributionSectionState
    extends ConsumerState<OffContributionSection> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loadedExisting = false;

  /// Bumped after every save/clear so the [FutureBuilder] backing the account
  /// indicator below re-runs [OffCredentialsResolver.currentAccountKind]
  /// instead of showing the stale result from before the write.
  int _accountKindRefreshToken = 0;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Pre-fills the form with the credentials the *user* saved, once.
  ///
  /// [store] must be the raw user store ([offCredentialsStoreProvider]), never
  /// an [OffCredentialsResolver]: the resolver's `read()` returns the
  /// build-time fallback account when the user has none, which would land the
  /// fallback password in the password field and be written to the user's
  /// keystore by the next "Save" — permanently promoting a shared developer
  /// account to the user's own credentials. The assert makes that contract
  /// fail loudly in debug if a future refactor rewires the provider.
  Future<void> _loadExistingCredentials(OffCredentialsStore store) async {
    assert(
      store is! OffCredentialsResolver,
      'Settings must use the raw user credentials store, not the resolver: '
      'the resolver would leak the build-time fallback password into the '
      'form and the next save would persist it as the user\'s own.',
    );
    if (_loadedExisting) {
      return;
    }
    _loadedExisting = true;
    final existing = await store.read();
    if (existing != null && mounted) {
      setState(() {
        _usernameController.text = existing.username;
        _passwordController.text = existing.password;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final settingsRepository = ref.watch(appSettingsRepositoryProvider);
    final credentialsStore = ref.watch(offCredentialsStoreProvider);
    // Separate from credentialsStore above, and read-only here: this is only
    // for the account indicator below. See _loadExistingCredentials for why
    // the form itself must never read or write through the resolver.
    final credentialsResolver = ref.watch(offCredentialsResolverProvider);
    final settingsAsync = ref.watch(watchAppSettingsProvider);
    final settings = settingsAsync.value;

    _loadExistingCredentials(credentialsStore);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.settingsSectionOff,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          SwitchListTile(
            key: const Key('settings_contribute_to_off'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.settingsContributeToOff),
            value: settings?.contributeToOff ?? false,
            onChanged: (value) =>
                settingsRepository.setContributeToOff(enabled: value),
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('settings_off_username'),
            controller: _usernameController,
            decoration: InputDecoration(
              labelText: l10n.settingsOffUsernameLabel,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('settings_off_password'),
            controller: _passwordController,
            obscureText: true,
            decoration: InputDecoration(
              labelText: l10n.settingsOffPasswordLabel,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton(
                key: const Key('settings_off_save_credentials'),
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  await credentialsStore.save(
                    OffCredentials(
                      username: _usernameController.text,
                      password: _passwordController.text,
                    ),
                  );
                  messenger.showSnackBar(
                    SnackBar(content: Text(l10n.settingsOffCredentialsSaved)),
                  );
                  setState(() => _accountKindRefreshToken++);
                },
                child: Text(l10n.settingsOffCredentialsSave),
              ),
              TextButton(
                key: const Key('settings_off_clear_credentials'),
                onPressed: () async {
                  await credentialsStore.clear();
                  setState(() {
                    _usernameController.clear();
                    _passwordController.clear();
                    _accountKindRefreshToken++;
                  });
                },
                child: Text(l10n.settingsOffCredentialsClear),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _OffAccountIndicator(
            key: ValueKey(_accountKindRefreshToken),
            resolver: credentialsResolver,
          ),
        ],
      ),
    );
  }
}

/// Shows which Open Food Facts account contributions are currently
/// attributed to: the user's own, the app's shared fallback, or none.
///
/// Rebuilt (via its [Key]) whenever the parent bumps
/// `_accountKindRefreshToken`, so it always reflects the latest save/clear
/// instead of the stale kind from before the write.
class _OffAccountIndicator extends StatelessWidget {
  const _OffAccountIndicator({super.key, required this.resolver});

  final OffCredentialsResolver resolver;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return FutureBuilder<OffAccountKind>(
      future: resolver.currentAccountKind(),
      builder: (context, snapshot) {
        final kind = snapshot.data;
        final text = switch (kind) {
          OffAccountKind.user => l10n.settingsOffAccountUser,
          OffAccountKind.fallback => l10n.settingsOffAccountFallback,
          OffAccountKind.none || null => l10n.settingsOffAccountNone,
        };
        return Text(text, style: Theme.of(context).textTheme.bodySmall);
      },
    );
  }
}
