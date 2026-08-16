import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../date/manual_date_parser.dart';

/// Shows the "type a date" dialog and resolves to the entered date, or `null`
/// if the user cancelled.
///
/// Companion to (not a replacement for) `showDatePicker`: every call site
/// keeps its calendar affordance and gains this one next to it. See
/// [ManualDateDialog] for why the stock picker's `DatePickerEntryMode.input`
/// could not be used instead.
Future<DateTime?> showManualDateDialog(
  BuildContext context, {
  DateTime? initialDate,
}) {
  return showDialog<DateTime>(
    context: context,
    builder: (context) => ManualDateDialog(initialDate: initialDate),
  );
}

/// Dialog with a single text field that accepts a date typed as a bare run of
/// 8 digits (e.g. `17012028`), parsed by [ManualDateParser].
///
/// # Why not `DatePickerEntryMode.input`
/// Flutter's stock date picker does have a keyboard-entry mode, but its
/// internal `_InputDatePickerFormField` parses through
/// `MaterialLocalizations.parseCompactDate`, which accepts only the locale's
/// separated pattern and is not injectable. Accepting unseparated digits
/// therefore requires our own field; the alternative (forking the picker) is
/// far more surface for the same result.
///
/// # Validation timing
/// The input is parsed on every change, but the error message is shown **only
/// after a confirm attempt**, and cleared again as soon as the user edits:
/// validating as-you-type would flag `1` as "not 8 digits" before the user
/// has had a chance to type the other seven. The confirm button therefore
/// stays enabled even while the input is invalid, so pressing it surfaces the
/// reason rather than leaving a disabled button unexplained.
class ManualDateDialog extends StatefulWidget {
  /// Creates the dialog, prefilling the field from [initialDate] when given.
  const ManualDateDialog({this.initialDate, this.parser = const ManualDateParser(), super.key});

  /// The date to prefill the field with, if any.
  final DateTime? initialDate;

  /// The parser used to interpret the typed digits. Injectable for tests;
  /// production callers use the default.
  final ManualDateParser parser;

  @override
  State<ManualDateDialog> createState() => _ManualDateDialogState();
}

class _ManualDateDialogState extends State<ManualDateDialog> {
  late final TextEditingController _controller;
  /// Always the parse of the *current* field text — never `null`, so the
  /// empty-field case reports [ManualDateError.empty] like any other invalid
  /// input instead of silently doing nothing when confirm is pressed.
  late ManualDateResult _result;
  bool _showError = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _initialText());
    _result = widget.parser.parse(_controller.text);
  }

  String _initialText() {
    final date = widget.initialDate;
    if (date == null) {
      return '';
    }
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    // Prefilled in the day-first layout this parser prefers, so re-confirming
    // without editing round-trips to the same date.
    return '$day$month${date.year.toString().padLeft(4, '0')}';
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    setState(() {
      _result = widget.parser.parse(value);
      // Editing clears a previously-shown error: the message must not follow
      // the user keystroke by keystroke once they have started correcting it.
      _showError = false;
    });
  }

  void _submit() {
    if (_result.isSuccess) {
      Navigator.of(context).pop(_result.date);
      return;
    }
    setState(() => _showError = true);
  }

  String _errorText(AppLocalizations l10n, ManualDateError error) {
    return switch (error) {
      ManualDateError.empty => l10n.manualDateErrorEmpty,
      ManualDateError.wrongLength => l10n.manualDateErrorWrongLength,
      ManualDateError.invalidDate => l10n.manualDateErrorInvalid,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final error = _showError ? _result.error : null;

    return AlertDialog(
      key: const Key('manual_date_dialog'),
      title: Text(l10n.manualDateTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const Key('manual_date_field'),
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            // Digits are the documented input; separators are tolerated
            // (stripped by the parser) for users typing out of habit.
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9/\-. ]')),
              LengthLimitingTextInputFormatter(10),
            ],
            decoration: InputDecoration(
              labelText: l10n.manualDateFieldLabel,
              helperText: l10n.manualDateHelper,
              helperMaxLines: 3,
              errorText: error == null ? null : _errorText(l10n, error),
              errorMaxLines: 3,
            ),
            onChanged: _onChanged,
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          key: const Key('manual_date_cancel'),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          key: const Key('manual_date_confirm'),
          // Kept enabled while invalid so pressing it surfaces *why* the input
          // was refused; a disabled button would leave the user guessing.
          onPressed: _submit,
          child: Text(l10n.manualDateConfirm),
        ),
      ],
    );
  }
}
