// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get navHome => 'Home';

  @override
  String get navOverview => 'Overview';

  @override
  String get navInventory => 'Inventory';

  @override
  String get navSettings => 'Settings';

  @override
  String get navDetail => 'Detail';

  @override
  String get navScan => 'Scan';

  @override
  String get fabAdd => 'Add product';

  @override
  String get fabExpiry => 'Scan expiry date';

  @override
  String get fabRemove => 'Remove product';

  @override
  String get routeNotFoundTitle => 'Page not found';

  @override
  String get statusFresh => 'Fresh';

  @override
  String get statusExpiring => 'Expiring';

  @override
  String get statusExpired => 'Expired';

  @override
  String get locationFridge => 'Fridge';

  @override
  String get locationFreezer => 'Freezer';

  @override
  String get locationPantry => 'Pantry';

  @override
  String get locationCellar => 'Cellar';

  @override
  String get actionAdd => 'Add';

  @override
  String get actionRemove => 'Remove';

  @override
  String get actionSave => 'Save';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionEdit => 'Edit';

  @override
  String get settingsSectionDrive => 'Google Drive account';

  @override
  String get settingsDriveNotConnected => 'Not connected';

  @override
  String settingsDriveConnectedAs(String email) {
    return 'Connected as $email';
  }

  @override
  String get settingsDriveConnect => 'Connect';

  @override
  String get settingsDriveDisconnect => 'Disconnect';

  @override
  String get settingsDriveConnectFailed => 'Could not connect to Google Drive.';

  @override
  String get settingsAutoBackup => 'Automatic backup';

  @override
  String settingsLastBackupAt(String dateTime) {
    return 'Last backup: $dateTime';
  }

  @override
  String get settingsLastBackupNever => 'No backup yet';

  @override
  String get settingsBackupNow => 'Back up now';

  @override
  String get settingsSectionStatusRules => 'Status thresholds';

  @override
  String get settingsExpiringThresholdLabel => '\"Expiring\" within (days)';

  @override
  String get settingsExpiringThresholdHint =>
      'Items are shown as expiring when they are within this many days of their expiry date.';

  @override
  String get settingsExpiringThresholdInvalid =>
      'Enter a whole number of zero or more days.';

  @override
  String get settingsSectionCategories => 'Categories';

  @override
  String get settingsSectionLocations => 'Storage locations';

  @override
  String get settingsAddCategory => 'Add category';

  @override
  String get settingsAddLocation => 'Add location';

  @override
  String get settingsEditCategory => 'Edit category';

  @override
  String get settingsEditLocation => 'Edit location';

  @override
  String get settingsNameLabel => 'Name';

  @override
  String get settingsNameRequired => 'Enter a name.';

  @override
  String get settingsOffTagLabel => 'Open Food Facts tag (optional)';

  @override
  String get settingsBuiltInBadge => 'Built-in';

  @override
  String settingsDeleteBuiltInDenied(String name) {
    return '\"$name\" is a built-in entry and cannot be deleted.';
  }

  @override
  String settingsDeleteInUseDenied(String name, int count) {
    return '\"$name\" is used by $count product(s) and cannot be deleted.';
  }

  @override
  String settingsDeleteConfirmTitle(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String get settingsDeleteConfirmBody => 'This cannot be undone.';

  @override
  String get settingsDeleteAction => 'Delete';

  @override
  String get settingsSectionOff => 'Open Food Facts contribution';

  @override
  String get settingsContributeToOff =>
      'Contribute new products to Open Food Facts';

  @override
  String get settingsOffUsernameLabel => 'Open Food Facts username';

  @override
  String get settingsOffPasswordLabel => 'Open Food Facts password';

  @override
  String get settingsOffCredentialsSaved => 'Credentials saved.';

  @override
  String get settingsOffCredentialsSave => 'Save credentials';

  @override
  String get settingsOffCredentialsClear => 'Clear credentials';
}
