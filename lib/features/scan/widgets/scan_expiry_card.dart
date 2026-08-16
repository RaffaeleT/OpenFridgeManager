import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/widgets/manual_date_dialog.dart';
import '../scan_add_controller.dart';
import '../scan_add_state.dart';
import '../scan_expiry_state.dart' show ScanExpiryOcrNotice;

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
    required this.capturePhoto,
    super.key,
  });

  /// The controller owning the form state.
  final ScanAddController controller;

  /// The current form state.
  final ScanAddState state;

  /// Captures a still photo of the package's expiry print and returns its
  /// file path, or `null` if no photo could be captured (cancelled, refused,
  /// or failed — all equivalent here). Mirrors the same-named parameter on
  /// `ScanExpiryBody`/`_ScanExpiryPanel`: the owning page builds and injects
  /// the real implementation, coordinating with the shared barcode scanner.
  final Future<String?> Function() capturePhoto;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locked = state.isLocked;
    final expiryDate = state.expiryDate;
    final dateText = expiryDate == null
        ? l10n.scanExpiryDateNotSet
        : DateFormat.yMMMd().format(expiryDate);
    final isRecognizingText = state.isRecognizingText ?? false;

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
              Text(
                '${l10n.scanExpiryDateLabel}: $dateText',
                key: const Key('scan_expiry_date_text'),
              ),
              // A [Wrap], not a [Row]: with the added "type date" action there
              // are up to four controls here, which overflow a [Row] on narrow
              // screens once the labels are localized (the Italian labels are
              // longer than the English ones).
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  IconButton(
                    key: const Key('scan_expiry_capture_button'),
                    onPressed: (locked || isRecognizingText)
                        ? null
                        : () => _capture(context),
                    icon: const Icon(Icons.camera_alt),
                    tooltip: l10n.scanExpiryCaptureAction,
                  ),
                  // Typed entry sits next to (not instead of) the calendar:
                  // see [showManualDateDialog].
                  TextButton(
                    key: const Key('scan_type_date_button'),
                    onPressed: locked
                        ? null
                        : () => _typeDate(context, controller),
                    child: Text(l10n.manualDateAction),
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
              if (isRecognizingText) ...[
                const SizedBox(height: 12),
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ],
              if (state.ocrNotice == ScanExpiryOcrNotice.noDateRecognized) ...[
                const SizedBox(height: 12),
                Text(
                  l10n.scanExpiryNoDateRecognized,
                  key: const Key('scan_expiry_no_date_notice'),
                ),
              ],
              if (state.ocrNotice == ScanExpiryOcrNotice.captureFailed) ...[
                const SizedBox(height: 12),
                Text(
                  l10n.scanExpiryCaptureFailed,
                  key: const Key('scan_expiry_capture_failed_notice'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _capture(BuildContext context) async {
    final imagePath = await capturePhoto();
    if (imagePath == null) {
      return;
    }
    await controller.recognizeExpiryDate(imagePath);
  }

  Future<void> _typeDate(
    BuildContext context,
    ScanAddController controller,
  ) async {
    final typed = await showManualDateDialog(
      context,
      initialDate: state.expiryDate,
    );
    if (typed != null) {
      controller.setExpiryDate(typed);
    }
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
