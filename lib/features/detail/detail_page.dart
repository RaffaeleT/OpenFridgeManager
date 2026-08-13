import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';

/// Product detail page, reached from the Home/Overview/Inventory lists.
///
/// This is a placeholder for T4 (app shell & navigation); the real detail
/// screen is built in T5.
class DetailPage extends StatelessWidget {
  const DetailPage({required this.itemId, super.key});

  /// The id of the [ProductItem] being displayed.
  final String itemId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navDetail)),
      body: Center(child: Text('${l10n.navDetail}: $itemId')),
    );
  }
}
