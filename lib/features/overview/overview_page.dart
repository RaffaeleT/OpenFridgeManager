import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';

/// Overview page: summary tiles by location and status.
///
/// This is a placeholder for T4 (app shell & navigation); the real tiles are
/// built in T5.
class OverviewPage extends StatelessWidget {
  const OverviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navOverview)),
      body: Center(child: Text(l10n.navOverview)),
    );
  }
}
