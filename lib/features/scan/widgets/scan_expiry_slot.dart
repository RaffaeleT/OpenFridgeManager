import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:intl/intl.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/widgets/manual_date_dialog.dart';
import '../scan_notices.dart';
import '../scan_session_state.dart';

/// The expiry-date slot: the protagonist of `ScanStep.focused` (ADR-10), not
/// an icon tucked away in a `Wrap` the way the three flows this replaces drew
/// it.
///
/// Three actions, all already existing elsewhere in the app and only wired
/// together here: `Scatta` runs [capturePhoto] then [onCapture] (which the
/// caller wires to `ScanSessionController.recognizeExpiryDate`), `Scrivi`
/// opens [showManualDateDialog], `Calendario` opens [showDatePicker].
class ScanExpirySlot extends StatefulWidget {
  /// Creates the expiry slot.
  const ScanExpirySlot({
    required this.expiryDate,
    required this.capturePhoto,
    required this.onCapture,
    required this.onDatePicked,
    this.isRecognizingText = false,
    this.ocrNotice,
    this.dateConfirmation,
    this.isSavingDate = false,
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

  /// Confirmation that [expiryDate] was just written onto the lot shown, or
  /// `null`. The caller passes it only while it refers to this very lot. A
  /// new [ScanDateConfirmation.serial] retriggers the highlight and the
  /// accessibility announcement.
  final ScanDateConfirmation? dateConfirmation;

  /// Whether a date entered by the user is being written right now.
  final bool isSavingDate;

  @override
  State<ScanExpirySlot> createState() => _ScanExpirySlotState();
}

class _ScanExpirySlotState extends State<ScanExpirySlot> {
  DateTime? get expiryDate => widget.expiryDate;

  @override
  void didUpdateWidget(ScanExpirySlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    final confirmation = widget.dateConfirmation;
    if (confirmation != null &&
        confirmation.serial != oldWidget.dateConfirmation?.serial) {
      // Announced here, once per serial, and not from `build`, which can run
      // any number of times for the same confirmation.
      final message = AppLocalizations.of(context)!.scanExpiryDateSaved;
      final view = View.of(context);
      final direction = Directionality.of(context);
      SemanticsService.sendAnnouncement(view, message, direction);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final confirmation = widget.dateConfirmation;
    final isRecognizingText = widget.isRecognizingText;
    final ocrNotice = widget.ocrNotice;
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
            _DateRow(
              dateText: '${l10n.scanExpiryDateLabel}: $dateText',
              confirmation: confirmation,
              isSaving: widget.isSavingDate,
              savedLabel: l10n.scanExpiryDateSaved,
              savingLabel: l10n.scanExpiryDateSaving,
            ),
            const SizedBox(height: 12),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                FilledButton.icon(
                  key: const Key('scan_expiry_capture'),
                  onPressed: isRecognizingText ? null : () => _capture(context),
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

  // Each handler reads its callback *before* awaiting the photo/dialog, not
  // after: while it is open the camera keeps reading barcodes, and if the
  // focus moves this slot is rebuilt with the callback of the *new* lot. The
  // date belongs to the lot the user opened the dialog on.

  Future<void> _capture(BuildContext context) async {
    final onCapture = widget.onCapture;
    final imagePath = await widget.capturePhoto();
    if (imagePath == null) {
      return;
    }
    onCapture(imagePath);
  }

  Future<void> _typeDate(BuildContext context) async {
    final onDatePicked = widget.onDatePicked;
    final typed = await showManualDateDialog(context, initialDate: expiryDate);
    if (typed != null) {
      onDatePicked(typed);
    }
  }

  Future<void> _pickDate(BuildContext context) async {
    final onDatePicked = widget.onDatePicked;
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

/// The date line of the slot: the date text, a progress indicator while the
/// write is in flight, and — once it succeeded — a check with "saved" and a
/// highlight that fades out. The highlight is keyed by the confirmation's
/// serial, so setting the same date twice replays it.
class _DateRow extends StatelessWidget {
  const _DateRow({
    required this.dateText,
    required this.confirmation,
    required this.isSaving,
    required this.savedLabel,
    required this.savingLabel,
  });

  final String dateText;
  final ScanDateConfirmation? confirmation;
  final bool isSaving;
  final String savedLabel;
  final String savingLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final row = Row(
      children: [
        Flexible(
          child: Text(
            dateText,
            key: const Key('scan_expiry_slot_date_text'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        if (isSaving) ...[
          const SizedBox(width: 8),
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              key: const Key('scan_expiry_saving'),
              strokeWidth: 2,
              semanticsLabel: savingLabel,
            ),
          ),
        ] else if (confirmation != null) ...[
          const SizedBox(width: 8),
          Icon(Icons.check_circle, size: 20, color: scheme.primary),
          const SizedBox(width: 4),
          Text(
            savedLabel,
            key: const Key('scan_expiry_saved'),
            style: TextStyle(color: scheme.primary),
          ),
        ],
      ],
    );
    if (confirmation == null) {
      return row;
    }
    return TweenAnimationBuilder<double>(
      key: ValueKey<int>(confirmation!.serial),
      tween: Tween<double>(begin: 1, end: 0),
      duration: const Duration(milliseconds: 1500),
      builder: (context, t, child) => DecoratedBox(
        decoration: BoxDecoration(
          color: Color.lerp(Colors.transparent, scheme.primaryContainer, t),
          borderRadius: BorderRadius.circular(8),
        ),
        child: child,
      ),
      child: row,
    );
  }
}
