import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_it.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('it'),
  ];

  /// Bottom/rail navigation label for the Home screen
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// Bottom/rail navigation label for the Overview screen
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get navOverview;

  /// Bottom/rail navigation label for the Inventory screen
  ///
  /// In en, this message translates to:
  /// **'Inventory'**
  String get navInventory;

  /// Bottom/rail navigation label for the Settings screen
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// Title for the product detail screen
  ///
  /// In en, this message translates to:
  /// **'Detail'**
  String get navDetail;

  /// Title for the scan screen
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get navScan;

  /// Tooltip/semantics label for the primary FAB that starts a scan to add a product
  ///
  /// In en, this message translates to:
  /// **'Add product'**
  String get fabAdd;

  /// Tooltip/semantics label for the secondary FAB that starts a scan to recognize an expiry date
  ///
  /// In en, this message translates to:
  /// **'Scan expiry date'**
  String get fabExpiry;

  /// Tooltip/semantics label for the secondary FAB that starts a scan to remove a product
  ///
  /// In en, this message translates to:
  /// **'Remove product'**
  String get fabRemove;

  /// Title shown on the fallback error page for unknown/invalid routes
  ///
  /// In en, this message translates to:
  /// **'Page not found'**
  String get routeNotFoundTitle;

  /// Product status: recently added, well within date
  ///
  /// In en, this message translates to:
  /// **'Fresh'**
  String get statusFresh;

  /// Product status: approaching its expiration date
  ///
  /// In en, this message translates to:
  /// **'Expiring'**
  String get statusExpiring;

  /// Product status: past its expiration date
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get statusExpired;

  /// Storage location: fridge
  ///
  /// In en, this message translates to:
  /// **'Fridge'**
  String get locationFridge;

  /// Storage location: freezer
  ///
  /// In en, this message translates to:
  /// **'Freezer'**
  String get locationFreezer;

  /// Storage location: pantry
  ///
  /// In en, this message translates to:
  /// **'Pantry'**
  String get locationPantry;

  /// Storage location: cellar
  ///
  /// In en, this message translates to:
  /// **'Cellar'**
  String get locationCellar;

  /// Action label: add an item
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get actionAdd;

  /// Action label: remove an item
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get actionRemove;

  /// Action label: save changes
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get actionSave;

  /// Action label: cancel/discard changes
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get actionCancel;

  /// Action label: edit an item
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get actionEdit;

  /// Settings section header: Google Drive account
  ///
  /// In en, this message translates to:
  /// **'Google Drive account'**
  String get settingsSectionDrive;

  /// Settings: Drive account status when signed out
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get settingsDriveNotConnected;

  /// Settings: Drive account status when signed in
  ///
  /// In en, this message translates to:
  /// **'Connected as {email}'**
  String settingsDriveConnectedAs(String email);

  /// Settings: button to connect the Drive account
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get settingsDriveConnect;

  /// Settings: button to disconnect the Drive account
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get settingsDriveDisconnect;

  /// Settings: error shown when connecting to Drive fails
  ///
  /// In en, this message translates to:
  /// **'Could not connect to Google Drive.'**
  String get settingsDriveConnectFailed;

  /// Settings: toggle label for automatic Drive backup
  ///
  /// In en, this message translates to:
  /// **'Automatic backup'**
  String get settingsAutoBackup;

  /// Settings: timestamp of the last successful backup
  ///
  /// In en, this message translates to:
  /// **'Last backup: {dateTime}'**
  String settingsLastBackupAt(String dateTime);

  /// Settings: shown when no backup has ever completed
  ///
  /// In en, this message translates to:
  /// **'No backup yet'**
  String get settingsLastBackupNever;

  /// Settings: button to trigger an on-demand backup
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get settingsBackupNow;

  /// Settings section header: status rules (expiring threshold)
  ///
  /// In en, this message translates to:
  /// **'Status thresholds'**
  String get settingsSectionStatusRules;

  /// Settings: label for the expiring-threshold number field
  ///
  /// In en, this message translates to:
  /// **'\"Expiring\" within (days)'**
  String get settingsExpiringThresholdLabel;

  /// Settings: explanatory text under the expiring-threshold field
  ///
  /// In en, this message translates to:
  /// **'Items are shown as expiring when they are within this many days of their expiry date.'**
  String get settingsExpiringThresholdHint;

  /// Settings: validation error for the expiring-threshold field
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number of zero or more days.'**
  String get settingsExpiringThresholdInvalid;

  /// Settings section header: product categories management
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get settingsSectionCategories;

  /// Settings section header: storage locations management
  ///
  /// In en, this message translates to:
  /// **'Storage locations'**
  String get settingsSectionLocations;

  /// Settings: button/dialog title to add a category
  ///
  /// In en, this message translates to:
  /// **'Add category'**
  String get settingsAddCategory;

  /// Settings: button/dialog title to add a location
  ///
  /// In en, this message translates to:
  /// **'Add location'**
  String get settingsAddLocation;

  /// Settings: dialog title to rename a category
  ///
  /// In en, this message translates to:
  /// **'Edit category'**
  String get settingsEditCategory;

  /// Settings: dialog title to rename a location
  ///
  /// In en, this message translates to:
  /// **'Edit location'**
  String get settingsEditLocation;

  /// Settings: label for a name text field
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get settingsNameLabel;

  /// Settings: validation error when the name field is empty
  ///
  /// In en, this message translates to:
  /// **'Enter a name.'**
  String get settingsNameRequired;

  /// Settings: label for the OFF category tag text field
  ///
  /// In en, this message translates to:
  /// **'Open Food Facts tag (optional)'**
  String get settingsOffTagLabel;

  /// Settings: badge shown next to a built-in taxonomy row
  ///
  /// In en, this message translates to:
  /// **'Built-in'**
  String get settingsBuiltInBadge;

  /// Settings: message shown when trying to delete a built-in taxonomy row
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" is a built-in entry and cannot be deleted.'**
  String settingsDeleteBuiltInDenied(String name);

  /// Settings: message shown when trying to delete a taxonomy row still referenced by products
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" is used by {count} product(s) and cannot be deleted.'**
  String settingsDeleteInUseDenied(String name, int count);

  /// Settings: confirmation dialog title before deleting a taxonomy row
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"?'**
  String settingsDeleteConfirmTitle(String name);

  /// Settings: confirmation dialog body before deleting a taxonomy row
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone.'**
  String get settingsDeleteConfirmBody;

  /// Settings: destructive action label to delete a taxonomy row
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get settingsDeleteAction;

  /// Settings section header: OFF contribution opt-in and credentials
  ///
  /// In en, this message translates to:
  /// **'Open Food Facts contribution'**
  String get settingsSectionOff;

  /// Settings: toggle label for the OFF contribution opt-in
  ///
  /// In en, this message translates to:
  /// **'Contribute new products to Open Food Facts'**
  String get settingsContributeToOff;

  /// Settings: label for the OFF username text field
  ///
  /// In en, this message translates to:
  /// **'Open Food Facts username'**
  String get settingsOffUsernameLabel;

  /// Settings: label for the OFF password text field
  ///
  /// In en, this message translates to:
  /// **'Open Food Facts password'**
  String get settingsOffPasswordLabel;

  /// Settings: confirmation shown after saving OFF credentials
  ///
  /// In en, this message translates to:
  /// **'Credentials saved.'**
  String get settingsOffCredentialsSaved;

  /// Settings: button to save OFF credentials
  ///
  /// In en, this message translates to:
  /// **'Save credentials'**
  String get settingsOffCredentialsSave;

  /// Settings: button to remove stored OFF credentials
  ///
  /// In en, this message translates to:
  /// **'Clear credentials'**
  String get settingsOffCredentialsClear;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'it'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'it':
      return AppLocalizationsIt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
