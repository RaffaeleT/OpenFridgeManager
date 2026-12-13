import 'package:flutter/material.dart';

import '../../core/theme/semantic_colors.dart';
import '../../domain/entities/entities.dart';
import '../../l10n/generated/app_localizations.dart';
import '../taxonomy_labels.dart';

/// A small colored dot representing a [StorageLocation].
///
/// The color is looked up from [SemanticColors] via [StorageLocation.colorKey]
/// (never hardcoded); a user-defined location without a recognized color key
/// falls back to the theme's default icon color. The dot is wrapped in a
/// [Tooltip] plus [Semantics] label carrying the location's localized display
/// name (falling back to [StorageLocation.name] for user-defined locations),
/// so the location is never conveyed by color alone. A deleted location (kept
/// only because a product still sits in it, ADR-11 D3) is labelled as such.
class LocationDot extends StatelessWidget {
  const LocationDot({required this.location, super.key});

  /// The location this dot represents.
  final StorageLocation location;

  static const double _diameter = 12;

  Color _colorFor(BuildContext context, SemanticColors colors) {
    return switch (location.colorKey) {
      'fridge' => colors.locationFridge,
      'freezer' => colors.locationFreezer,
      'pantry' => colors.locationPantry,
      'cellar' => colors.locationCellar,
      _ => Theme.of(context).colorScheme.outline,
    };
  }

  String _labelFor(AppLocalizations l10n) {
    if (location.isDeleted) {
      return locationLabel(l10n, location);
    }
    return switch (location.colorKey) {
      'fridge' => l10n.locationFridge,
      'freezer' => l10n.locationFreezer,
      'pantry' => l10n.locationPantry,
      'cellar' => l10n.locationCellar,
      _ => locationLabel(l10n, location),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors =
        Theme.of(context).extension<SemanticColors>() ?? SemanticColors.light;
    final label = _labelFor(l10n);

    return Tooltip(
      message: label,
      child: Semantics(
        // `container: true` keeps this as its own semantics node instead of
        // being merged into an ancestor's (e.g. `ListTile`'s single node),
        // so the location remains announced/queryable on its own rather than
        // only as part of a longer concatenated label.
        container: true,
        label: label,
        child: Container(
          width: _diameter,
          height: _diameter,
          decoration: BoxDecoration(
            color: _colorFor(context, colors),
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}
