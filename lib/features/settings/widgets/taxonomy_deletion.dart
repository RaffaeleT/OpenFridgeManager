import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';

/// Attempts to delete a built-in-or-referenced-safe taxonomy row (a
/// [StorageLocation]/[ProductCategory]/[StatusRule]), guarding against the two
/// ways deletion is refused:
///
/// - the row is built-in ([isBuiltIn]): the repository's `remove` always
///   returns `false` for it (see `LocationsDao.softDelete` /
///   `CategoriesDao.softDelete`), so this never even attempts the call;
/// - the row is still referenced by at least one product
///   ([countProductsIn]): checked up front so the user gets an explanatory
///   message instead of a silently-ignored deletion or, if the check were
///   skipped, an `onDelete: restrict` `SqliteException` bubbling out of a
///   repository call.
///
/// Mutations always go through the repository's soft `remove`, never raw SQL;
/// this helper only decides whether it is safe to call it, and reports why not
/// when it isn't.
Future<void> confirmAndDeleteTaxonomyRow({
  required BuildContext context,
  required String name,
  required bool isBuiltIn,
  required Future<int> Function() countProductsIn,
  required Future<bool> Function() remove,
}) async {
  final l10n = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.of(context);

  if (isBuiltIn) {
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.settingsDeleteBuiltInDenied(name))),
    );
    return;
  }

  final referencingCount = await countProductsIn();
  if (!context.mounted) {
    return;
  }
  if (referencingCount > 0) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.settingsDeleteInUseDenied(name, referencingCount)),
      ),
    );
    return;
  }

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.settingsDeleteConfirmTitle(name)),
      content: Text(l10n.settingsDeleteConfirmBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.actionCancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(l10n.settingsDeleteAction),
        ),
      ],
    ),
  );

  if (confirmed != true) {
    return;
  }

  await remove();
}
