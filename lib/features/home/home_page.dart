import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';

/// Landing page: list of products expiring soon.
///
/// This is a placeholder for T4 (app shell & navigation); the real list is
/// built in T5.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navHome)),
      body: Center(child: Text(l10n.navHome)),
    );
  }
}
