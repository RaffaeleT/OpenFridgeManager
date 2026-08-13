import 'package:flutter/material.dart';

import '../../core/router/scan_mode.dart';
import '../../l10n/generated/app_localizations.dart';

/// Scan page, started from one of the FABs present on every page.
///
/// This is a placeholder for T4 (app shell & navigation); the real camera
/// scanning and recognition flow is built in T7.
class ScanPage extends StatelessWidget {
  const ScanPage({required this.mode, super.key});

  /// Which scan flow was requested (add / expiry / remove).
  final ScanMode mode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navScan)),
      body: Center(child: Text('${l10n.navScan}: ${mode.name}')),
    );
  }
}
