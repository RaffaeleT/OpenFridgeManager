import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'l10n/generated/app_localizations.dart';

/// The root widget of the application.
///
/// Wires up localization, theming, and (for now, until the router lands in
/// a later milestone) a simple placeholder home screen.
class OpenFridgeManagerApp extends StatelessWidget {
  const OpenFridgeManagerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Open Fridge Manager',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const _HomePlaceholder(),
    );
  }
}

class _HomePlaceholder extends StatelessWidget {
  const _HomePlaceholder();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navHome)),
      body: Center(child: Text(l10n.navHome)),
    );
  }
}
