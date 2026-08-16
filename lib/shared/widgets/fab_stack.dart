import 'package:flutter/material.dart';

import '../../core/router/scan_mode.dart';
import '../../l10n/generated/app_localizations.dart';

/// The 3-FAB stack present on every page of the app (see
/// `docs/housekeeping.md`, "struttura di navigazione"):
///
/// - primary FAB (`+`): starts a scan to add a product.
/// - secondary FAB 1 (calendar), 70% the size of the primary, positioned
///   above it: starts a scan to recognize the expiry date.
/// - secondary FAB 2 (`-`), 70% the size of the primary, positioned above
///   secondary FAB 1: starts a scan to remove a product.
///
/// [onScan] is invoked with the [ScanMode] matching the tapped FAB; callers
/// (the app shell) are responsible for navigating to the scan route.
class FabStack extends StatelessWidget {
  const FabStack({required this.onScan, super.key});

  /// Called with the [ScanMode] of the FAB that was tapped.
  final ValueChanged<ScanMode> onScan;

  /// The diameter of the primary (default Material) FAB.
  static const double _primaryDiameter = 56;

  /// Secondary FABs are 70% of the primary's size, per the spec.
  static const double _secondaryScale = 0.7;

  /// Vertical spacing between stacked FABs.
  static const double _spacing = 12;

  /// The [Scaffold]'s default margin around a floating action button.
  static const double _scaffoldFabMargin = 16;

  /// Bottom clearance a scrollable body should reserve so its last item
  /// isn't hidden behind this stack: the stack's own height (two secondary
  /// FABs + one primary + the spacing between them) plus the FAB's standard
  /// margin on each side. The stack floats in the app shell's [Scaffold],
  /// not the branch pages' own, so branch pages must reserve this
  /// themselves — nothing does it for them automatically.
  static const double clearanceBelowContent =
      _scaffoldFabMargin +
      _primaryDiameter +
      2 * (_primaryDiameter * _secondaryScale) +
      2 * _spacing +
      _scaffoldFabMargin;

  /// [clearanceBelowContent] più l'inset di sistema in basso (barra a 3
  /// pulsanti o handle gestuale). Flutter disegna edge-to-edge su Android per
  /// default, quindi un body scrollabile deve riservarselo: la costante da
  /// sola non basta, e il FAB stack stesso viene già spinto in su dall'inset.
  static double clearanceBelowContentOf(BuildContext context) =>
      clearanceBelowContent + MediaQuery.paddingOf(context).bottom;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    const secondaryDiameter = _primaryDiameter * _secondaryScale;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // Secondary FAB 2 (remove): topmost.
        SizedBox(
          width: secondaryDiameter,
          height: secondaryDiameter,
          child: FloatingActionButton(
            heroTag: 'fab_remove',
            tooltip: l10n.fabRemove,
            mini: true,
            onPressed: () => onScan(ScanMode.remove),
            child: const Icon(Icons.remove),
          ),
        ),
        const SizedBox(height: _spacing),
        // Secondary FAB 1 (expiry): above the primary.
        SizedBox(
          width: secondaryDiameter,
          height: secondaryDiameter,
          child: FloatingActionButton(
            heroTag: 'fab_expiry',
            tooltip: l10n.fabExpiry,
            mini: true,
            onPressed: () => onScan(ScanMode.expiry),
            child: const Icon(Icons.calendar_month),
          ),
        ),
        const SizedBox(height: _spacing),
        // Primary FAB (add).
        FloatingActionButton(
          heroTag: 'fab_add',
          tooltip: l10n.fabAdd,
          onPressed: () => onScan(ScanMode.add),
          child: const Icon(Icons.add),
        ),
      ],
    );
  }
}
