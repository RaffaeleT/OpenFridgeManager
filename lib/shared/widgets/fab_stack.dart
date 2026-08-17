import 'package:flutter/material.dart';

import '../../features/scan/scan_session_state.dart';
import '../../l10n/generated/app_localizations.dart';

/// The 2-FAB stack present on every page of the app (ADR-10; see
/// `docs/housekeeping.md`, "struttura di navigazione"):
///
/// - primary FAB (`+`): starts a scan leading with `AGGIUNGI`.
/// - secondary FAB (`-`), 70% the size of the primary, positioned above it:
///   starts the same scan screen leading with `TOGLI`.
///
/// The calendar FAB is gone: setting the expiry date of a product already in
/// the inventory is now covered by the expiry slot of the mode-less scan
/// screen (ADR-10), reachable from either FAB without a third one dedicated
/// to it.
///
/// [onScan] is invoked with the [ScanIntent] matching the tapped FAB; callers
/// (the app shell) are responsible for navigating to the scan route.
class FabStack extends StatelessWidget {
  const FabStack({required this.onScan, super.key});

  /// Called with the [ScanIntent] of the FAB that was tapped.
  final ValueChanged<ScanIntent> onScan;

  /// The diameter of the primary (default Material) FAB.
  static const double _primaryDiameter = 56;

  /// Secondary FABs are 70% of the primary's size, per the spec.
  static const double _secondaryScale = 0.7;

  /// Vertical spacing between stacked FABs.
  static const double _spacing = 12;

  /// The [Scaffold]'s default margin around a floating action button.
  static const double _scaffoldFabMargin = 16;

  /// Bottom clearance a scrollable body should reserve so its last item
  /// isn't hidden behind this stack: the stack's own height (one secondary
  /// FAB + one primary + the spacing between them) plus the FAB's standard
  /// margin on each side. The stack floats in the app shell's [Scaffold],
  /// not the branch pages' own, so branch pages must reserve this
  /// themselves — nothing does it for them automatically.
  static const double clearanceBelowContent =
      _scaffoldFabMargin +
      _primaryDiameter +
      (_primaryDiameter * _secondaryScale) +
      _spacing +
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
        // Secondary FAB (remove): above the primary.
        SizedBox(
          width: secondaryDiameter,
          height: secondaryDiameter,
          child: FloatingActionButton(
            heroTag: 'fab_remove',
            tooltip: l10n.fabRemove,
            mini: true,
            onPressed: () => onScan(ScanIntent.remove),
            child: const Icon(Icons.remove),
          ),
        ),
        const SizedBox(height: _spacing),
        // Primary FAB (add).
        FloatingActionButton(
          heroTag: 'fab_add',
          tooltip: l10n.fabAdd,
          onPressed: () => onScan(ScanIntent.add),
          child: const Icon(Icons.add),
        ),
      ],
    );
  }
}
