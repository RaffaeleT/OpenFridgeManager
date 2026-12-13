import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'data/backup/auto_backup_provider.dart';
import 'data/sync/sync_scheduler_provider.dart';
import 'l10n/generated/app_localizations.dart';

/// The root widget of the application.
///
/// Wires up localization, theming, and the [GoRouter]-based app shell (see
/// `lib/core/router/app_router.dart`).
///
/// Also the single place where the app keeps the automatic-backup and
/// shared-pantry subscriptions alive and tells them about the lifecycle — see
/// [_OpenFridgeManagerAppState] for why both live here rather than in the
/// router or in a page.
class OpenFridgeManagerApp extends ConsumerStatefulWidget {
  const OpenFridgeManagerApp({super.key});

  @override
  ConsumerState<OpenFridgeManagerApp> createState() =>
      _OpenFridgeManagerAppState();
}

class _OpenFridgeManagerAppState extends ConsumerState<OpenFridgeManagerApp> {
  AppLifecycleListener? _lifecycleListener;

  @override
  void initState() {
    super.initState();
    // Forces any pending debounced backup to run immediately when the app is
    // backgrounded — the moment the process is most likely to be killed. See
    // `BackupScheduler.flush` for why the debounce alone is not enough.
    _lifecycleListener = AppLifecycleListener(
      onStateChange: (state) {
        if (state == AppLifecycleState.paused) {
          ref.read(autoBackupSchedulerProvider).flush();
          ref.read(syncSchedulerProvider).enterBackground();
        } else if (state == AppLifecycleState.resumed) {
          ref.read(syncSchedulerProvider).enterForeground();
        }
      },
    );
    // The app starts in the foreground without a lifecycle event.
    ref.read(syncSchedulerProvider).start();
  }

  @override
  void dispose() {
    _lifecycleListener?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    // Keeps `autoBackupTriggerProvider`'s subscription to inventory changes
    // alive for the lifetime of the app: nobody else watches it, and an
    // unwatched `@Riverpod(keepAlive: true)` provider is disposed as soon as
    // its last listener drops, silently turning the automatic backup off.
    //
    // Watched as an `AsyncValue` rather than awaited: the provider's `Future`
    // never actually resolves (its body sets up a subscription and returns),
    // and an error inside it — e.g. the database failing to open — must not
    // propagate out of `build` and take the whole app down with it, nor block
    // the router from rendering. The trigger failing only means automatic
    // backup stays off; every other feature must keep working.
    ref.watch(autoBackupTriggerProvider);
    // Same reason: the shared pantry's view of local changes. Its errors stay
    // in the provider, like the backup trigger's.
    ref.watch(syncChangeListenerProvider);
    return MaterialApp.router(
      title: 'Open Fridge Manager',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
    );
  }
}
