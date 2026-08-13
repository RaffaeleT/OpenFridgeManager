import 'package:flutter/material.dart';

import '../../core/theme/semantic_colors.dart';
import '../../domain/entities/entities.dart';
import '../../l10n/generated/app_localizations.dart';

/// A small colored dot representing a [ProductStatus].
///
/// The color is looked up from [SemanticColors] (never hardcoded), and the
/// dot is wrapped in a [Tooltip] plus [Semantics] label carrying the
/// localized status name, so the status is never conveyed by color alone.
class StatusDot extends StatelessWidget {
  const StatusDot({required this.status, super.key});

  /// The status this dot represents.
  final ProductStatus status;

  static const double _diameter = 12;

  Color _colorFor(SemanticColors colors) => switch (status) {
    ProductStatus.fresh => colors.statusFresh,
    ProductStatus.expiring => colors.statusExpiring,
    ProductStatus.expired => colors.statusExpired,
  };

  String _labelFor(AppLocalizations l10n) => switch (status) {
    ProductStatus.fresh => l10n.statusFresh,
    ProductStatus.expiring => l10n.statusExpiring,
    ProductStatus.expired => l10n.statusExpired,
  };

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
        // so the status remains announced/queryable on its own rather than
        // only as part of a longer concatenated label.
        container: true,
        label: label,
        child: Container(
          width: _diameter,
          height: _diameter,
          decoration: BoxDecoration(
            color: _colorFor(colors),
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}
