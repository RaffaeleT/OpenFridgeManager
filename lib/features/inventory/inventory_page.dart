import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';

/// Inventory page: filterable list of all products.
///
/// This is a placeholder for T4 (app shell & navigation); the real list and
/// filters are built in T5.
class InventoryPage extends StatelessWidget {
  const InventoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navInventory)),
      body: Center(child: Text(l10n.navInventory)),
    );
  }
}
