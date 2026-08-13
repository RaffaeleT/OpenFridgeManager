import 'package:flutter/material.dart';

import '../../domain/entities/entities.dart';
import '../../domain/services/inventory_query_service.dart';
import '../../l10n/generated/app_localizations.dart';
import 'expiry_text.dart';
import 'location_dot.dart';
import 'status_dot.dart';

/// The master/detail list tile used across Home, Overview and Inventory: the
/// product name, a [StatusDot] and a [LocationDot], as required by
/// `docs/housekeeping.md`'s "comportamento elenchi master/detail".
///
/// Tapping the tile invokes [onTap], which callers use to push the detail
/// route for [entry].
class ProductListTile extends StatelessWidget {
  const ProductListTile({
    required this.entry,
    required this.location,
    this.onTap,
    super.key,
  });

  /// The product, its derived status and days-until-expiry.
  final InventoryEntry entry;

  /// The storage location the product is kept in.
  final StorageLocation location;

  /// Invoked when the tile is tapped; normally pushes the detail route.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final subtitle = expiryText(l10n, entry.daysUntilExpiry);
    return ListTile(
      title: Text(entry.item.name),
      subtitle: subtitle == null ? null : Text(subtitle),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StatusDot(status: entry.status),
          const SizedBox(width: 8),
          LocationDot(location: location),
        ],
      ),
      onTap: onTap,
    );
  }
}
