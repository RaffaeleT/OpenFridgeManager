import 'package:flutter/material.dart';

import '../../../domain/entities/entities.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Result of [showTaxonomyEditDialog]: the entered name, plus the OFF tag
/// when [showOffTag] is `true` and the default location when [locations] is
/// non-null.
class TaxonomyEditResult {
  const TaxonomyEditResult({
    required this.name,
    this.offTag,
    this.defaultLocationId,
  });

  /// The entered display name, already validated as non-empty.
  final String name;

  /// The entered Open Food Facts tag, or `null` when left blank or not shown.
  final String? offTag;

  /// The selected default location id, or `null` when "None" is selected or
  /// the picker was not shown.
  final String? defaultLocationId;
}

/// Shows a dialog to create or rename a category/location.
///
/// [showOffTag] enables the extra Open Food Facts tag field, used for
/// categories only. [locations] enables the default-location picker (also
/// categories only) when non-null; passing it as `null` hides the field
/// entirely, since locations themselves have no "default location" of their
/// own. Returns `null` if the user cancels.
Future<TaxonomyEditResult?> showTaxonomyEditDialog({
  required BuildContext context,
  required String title,
  String initialName = '',
  String? initialOffTag,
  bool showOffTag = false,
  List<StorageLocation>? locations,
  String? initialDefaultLocationId,
}) {
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController(text: initialName);
  final offTagController = TextEditingController(text: initialOffTag ?? '');
  final defaultLocationId = ValueNotifier<String?>(initialDefaultLocationId);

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
              if (locations != null)
                ValueListenableBuilder<String?>(
                  valueListenable: defaultLocationId,
                  builder: (context, value, _) =>
                      DropdownButtonFormField<String?>(
                        initialValue: value,
                        decoration: InputDecoration(
                          labelText: l10n.settingsDefaultLocationLabel,
                        ),
                        items: [
                          DropdownMenuItem<String?>(
                            child: Text(l10n.settingsDefaultLocationNone),
                          ),
                          for (final location in locations)
                            DropdownMenuItem<String?>(
                              value: location.id,
                              child: Text(location.name),
                            ),
                        ],
                        onChanged: (selected) =>
                            defaultLocationId.value = selected,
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
                  defaultLocationId: defaultLocationId.value,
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
