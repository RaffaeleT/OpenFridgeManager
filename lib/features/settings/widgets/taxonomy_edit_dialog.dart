import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';

/// Result of [showTaxonomyEditDialog]: the entered name, plus the OFF tag when
/// [showOffTag] is `true`.
class TaxonomyEditResult {
  const TaxonomyEditResult({required this.name, this.offTag});

  /// The entered display name, already validated as non-empty.
  final String name;

  /// The entered Open Food Facts tag, or `null` when left blank or not shown.
  final String? offTag;
}

/// Shows a dialog to create or rename a category/location.
///
/// [showOffTag] enables the extra Open Food Facts tag field, used for
/// categories only. Returns `null` if the user cancels.
Future<TaxonomyEditResult?> showTaxonomyEditDialog({
  required BuildContext context,
  required String title,
  String initialName = '',
  String? initialOffTag,
  bool showOffTag = false,
}) {
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController(text: initialName);
  final offTagController = TextEditingController(text: initialOffTag ?? '');

  return showDialog<TaxonomyEditResult>(
    context: context,
    builder: (dialogContext) {
      final l10n = AppLocalizations.of(dialogContext)!;
      return AlertDialog(
        title: Text(title),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                autofocus: true,
                decoration: InputDecoration(labelText: l10n.settingsNameLabel),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? l10n.settingsNameRequired
                    : null,
              ),
              if (showOffTag)
                TextFormField(
                  controller: offTagController,
                  decoration: InputDecoration(
                    labelText: l10n.settingsOffTagLabel,
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.actionCancel),
          ),
          TextButton(
            onPressed: () {
              if (!(formKey.currentState?.validate() ?? false)) {
                return;
              }
              final offTag = offTagController.text.trim();
              Navigator.of(dialogContext).pop(
                TaxonomyEditResult(
                  name: nameController.text.trim(),
                  offTag: offTag.isEmpty ? null : offTag,
                ),
              );
            },
            child: Text(l10n.actionSave),
          ),
        ],
      );
    },
  );
}
