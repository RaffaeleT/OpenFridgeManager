import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../shared/widgets/fab_stack.dart';
import 'widgets/backup_destination_section.dart';
import 'widgets/categories_section.dart';
import 'widgets/locations_section.dart';
import 'widgets/off_contribution_section.dart';
import 'widgets/status_rules_section.dart';

/// Settings page: backup destination, taxonomies management, and Open Food
/// Facts contribution preferences.
///
/// Each concern is delegated to its own section widget so the page itself
/// stays a simple layout shell:
/// - [BackupDestinationSection]: choose/change/forget folder, retention,
///   autoBackup, lastBackupAt.
/// - [StatusRulesSection]: the "expiring" threshold (days).
/// - [CategoriesSection] / [LocationsSection]: taxonomy CRUD, with built-in
///   and in-use rows protected from deletion.
/// - [OffContributionSection]: the OFF opt-in and credentials.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navSettings)),
      body: SingleChildScrollView(
        padding: EdgeInsets.only(
          bottom: FabStack.clearanceBelowContentOf(context),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BackupDestinationSection(),
            Divider(),
            StatusRulesSection(),
            Divider(),
            CategoriesSection(),
            Divider(),
            LocationsSection(),
            Divider(),
            OffContributionSection(),
          ],
        ),
      ),
    );
  }
}
