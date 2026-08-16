import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';

/// Small "Built-in" badge shown next to built-in categories/locations.
///
/// A plain [Chip] has a ~32px minimum height and default label padding, which
/// dwarfs the row it sits in; this is a compact, half-sized stand-in built
/// from a [Container] instead, since [Chip] has no way to shrink below its
/// built-in minimum tap target.
class BuiltInBadge extends StatelessWidget {
  const BuiltInBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        l10n.settingsBuiltInBadge,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: colorScheme.onSecondaryContainer,
        ),
      ),
    );
  }
}
