import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../scan_add_controller.dart';
import '../scan_add_state.dart';

/// Card with the expiry-date picker.
///
/// Shares the same locked/edit contract as [ScanProductCard]: locked by
/// default for a recognized product (tap to unlock), already unlocked when
/// the product was not recognized. Open Food Facts carries no expiry date of
/// its own, so this card is never prefilled by the lookup — "locked" here
/// only means "requires an explicit tap before picking a date", to keep the
/// two cards' interaction model consistent rather than because there is
/// prefilled data to protect from an accidental edit.
class ScanExpiryCard extends StatelessWidget {
  /// Creates the expiry card, reading/writing through [controller].
  const ScanExpiryCard({
    required this.controller,
    required this.state,
    super.key,
  });

  /// The controller owning the form state.
  final ScanAddController controller;

  /// The current form state.
  final ScanAddState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locked = state.isLocked;
    final expiryDate = state.expiryDate;
    final dateText = expiryDate == null
        ? l10n.scanExpiryDateNotSet
        : DateFormat.yMMMd().format(expiryDate);

    return Card(
      key: const Key('scan_expiry_card'),
      child: InkWell(
        key: const Key('scan_expiry_card_tap'),
        onTap: locked ? controller.unlock : null,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.scanExpiryCardTitle,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (locked)
                    Text(
                      l10n.scanTapToEdit,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${l10n.scanExpiryDateLabel}: $dateText',
                      key: const Key('scan_expiry_date_text'),
                    ),
                  ),
                  TextButton(
                    key: const Key('scan_pick_date_button'),
                    onPressed: locked
                        ? null
                        : () => _pickDate(context, controller),
                    child: Text(l10n.scanPickDate),
                  ),
                  if (expiryDate != null)
                    TextButton(
                      key: const Key('scan_clear_date_button'),
                      onPressed: locked ? null : controller.clearExpiryDate,
                      child: Text(l10n.scanClearDate),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickDate(
    BuildContext context,
    ScanAddController controller,
  ) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: state.expiryDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
    );
    if (picked != null) {
      controller.setExpiryDate(picked);
    }
  }
}
