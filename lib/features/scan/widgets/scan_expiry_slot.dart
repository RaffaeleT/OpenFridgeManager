import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/widgets/manual_date_dialog.dart';
import '../scan_expiry_state.dart' show ScanExpiryOcrNotice;

/// The expiry-date slot: the protagonist of `ScanStep.focused` (ADR-10), not
/// an icon tucked away in a `Wrap` the way the three flows this replaces drew
/// it.
///
/// Three actions, all already existing elsewhere in the app and only wired
/// together here: `Scatta` runs [capturePhoto] then [onCapture] (which the
/// caller wires to `ScanSessionController.recognizeExpiryDate`), `Scrivi`
/// opens [showManualDateDialog], `Calendario` opens [showDatePicker].
class ScanExpirySlot extends StatelessWidget {
  /// Creates the expiry slot.
  const ScanExpirySlot({
    required this.expiryDate,
    required this.capturePhoto,
    required this.onCapture,
    required this.onDatePicked,
    this.isRecognizingText = false,
    this.ocrNotice,
    super.key,
  });

  /// The date currently on the lot in focus, or `null`.
  final DateTime? expiryDate;

  /// Captures a still photo of the package's expiry print and returns its
  /// file path, or `null` if no photo could be captured. Mirrors
  /// `ScanExpiryCard.capturePhoto`.
  final Future<String?> Function() capturePhoto;

  /// Called with the captured photo's path once [capturePhoto] returns one,
  /// so the caller can run OCR on it (`recognizeExpiryDate`).
  final void Function(String imagePath) onCapture;

  /// Called with a date picked either from [showManualDateDialog] or
  /// [showDatePicker].
  final void Function(DateTime date) onDatePicked;

  /// Whether OCR + parsing is in flight for a photo just captured.
  final bool isRecognizingText;

  /// Why no date came out of the last completed OCR attempt, if any.
  final ScanExpiryOcrNotice? ocrNotice;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final dateText = expiryDate == null
        ? l10n.scanExpiryDateNotSet
        : DateFormat.yMMMd().format(expiryDate!);

    return Card(
      key: const Key('scan_expiry_slot'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${l10n.scanExpiryDateLabel}: $dateText',
              key: const Key('scan_expiry_slot_date_text'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                FilledButton.icon(
                  key: const Key('scan_expiry_capture'),
                  onPressed: isRecognizingText
                      ? null
                      : () => _capture(context),
                  icon: const Icon(Icons.camera_alt),
                  label: Text(l10n.scanExpiryCaptureAction),
                ),
                OutlinedButton.icon(
                  key: const Key('scan_expiry_type'),
                  onPressed: isRecognizingText
                      ? null
                      : () => _typeDate(context),
                  icon: const Icon(Icons.edit_outlined),
                  label: Text(l10n.scanExpiryTypeAction),
                ),
                OutlinedButton.icon(
                  key: const Key('scan_expiry_calendar'),
                  onPressed: isRecognizingText
                      ? null
                      : () => _pickDate(context),
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: Text(l10n.scanExpiryCalendarAction),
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
            if (ocrNotice == ScanExpiryOcrNotice.noDateRecognized) ...[
              const SizedBox(height: 12),
              Text(
                l10n.scanExpiryNoDateRecognized,
                key: const Key('scan_expiry_no_date_notice'),
              ),
            ],
            if (ocrNotice == ScanExpiryOcrNotice.captureFailed) ...[
              const SizedBox(height: 12),
              Text(
                l10n.scanExpiryCaptureFailed,
                key: const Key('scan_expiry_capture_failed_notice'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _capture(BuildContext context) async {
    final imagePath = await capturePhoto();
    if (imagePath == null) {
      return;
    }
    onCapture(imagePath);
  }

  Future<void> _typeDate(BuildContext context) async {
    final typed = await showManualDateDialog(context, initialDate: expiryDate);
    if (typed != null) {
      onDatePicked(typed);
    }
  }

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: expiryDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
    );
    if (picked != null) {
      onDatePicked(picked);
    }
  }
}
