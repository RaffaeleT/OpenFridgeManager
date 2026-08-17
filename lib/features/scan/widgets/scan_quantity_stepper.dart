import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';

/// The `[-] N pz [+]` stepper shared by every step of [ScanFocusPanel] that
/// needs a quantity: `choosing` (how many `TOGLI`/`AGGIUNGI` will move) and
/// `focused` (the lot just committed, for a further bump).
///
/// The floor of `1` is enforced by
/// `ScanSessionController.setQuantity`/`decrementQuantity`, not here: this
/// widget only ever asks the controller to change the value, it never clamps
/// it itself, so there is exactly one place the rule lives.
class ScanQuantityStepper extends StatelessWidget {
  /// Creates the stepper, showing [quantity] and [unit].
  const ScanQuantityStepper({
    required this.quantity,
    required this.unit,
    required this.onIncrement,
    required this.onDecrement,
    this.enabled = true,
    super.key,
  });

  /// The current stepper value.
  final double quantity;

  /// The unit label shown next to the number (e.g. `pcs`).
  final String unit;

  /// Called when `+` is pressed.
  final VoidCallback onIncrement;

  /// Called when `-` is pressed.
  final VoidCallback onDecrement;

  /// Whether the stepper responds to taps. `false` while a mutation is in
  /// flight, so a double tap cannot queue a second commit.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    // Trims a trailing `.0`: the controller keeps quantity as a double
    // throughout (fractional units exist, e.g. `kg`), but a whole number
    // reading "1.0 pz" would look like a typo rather than a unit.
    final quantityText = quantity == quantity.roundToDouble()
        ? quantity.toStringAsFixed(0)
        : quantity.toString();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          key: const Key('scan_quantity_decrement'),
          onPressed: enabled ? onDecrement : null,
          icon: const Icon(Icons.remove),
        ),
        Text(
          l10n.scanQuantityStepperLabel(quantityText, unit),
          key: const Key('scan_quantity_value'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        IconButton(
          key: const Key('scan_quantity_increment'),
          onPressed: enabled ? onIncrement : null,
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}
