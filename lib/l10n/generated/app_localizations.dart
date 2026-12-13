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

  /// Settings section header: backup destination and options
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get settingsSectionBackup;

  /// Settings: backup destination status when no folder has been chosen yet
  ///
  /// In en, this message translates to:
  /// **'No backup folder chosen'**
  String get settingsBackupFolderNotChosen;

  /// Settings: backup destination status showing the chosen folder's name
  ///
  /// In en, this message translates to:
  /// **'Backup folder: {folderName}'**
  String settingsBackupFolderChosen(String folderName);

  /// Settings: button to pick the backup destination folder for the first time
  ///
  /// In en, this message translates to:
  /// **'Choose folder'**
  String get settingsBackupChooseFolder;

  /// Settings: button to pick a different backup destination folder
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get settingsBackupChangeFolder;

  /// Settings: button to clear the chosen backup destination folder
  ///
  /// In en, this message translates to:
  /// **'Forget'**
  String get settingsBackupForgetFolder;

  /// Settings: toggle label for automatic backup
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

  /// Settings: label for the snapshot retention selector
  ///
  /// In en, this message translates to:
  /// **'Keep old backups'**
  String get settingsBackupRetentionLabel;

  /// Settings: retention option that deletes older snapshots beyond the given count
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Keep last 1 backup} other{Keep last {count} backups}}'**
  String settingsBackupRetentionCount(int count);

  /// Settings: retention option that keeps every snapshot forever (retainedSnapshots = 0)
  ///
  /// In en, this message translates to:
  /// **'Never delete old backups'**
  String get settingsBackupRetentionNever;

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

  /// Settings: label for the category's default storage location dropdown
  ///
  /// In en, this message translates to:
  /// **'Default location'**
  String get settingsDefaultLocationLabel;

  /// Settings: option meaning "no default location" in the default location dropdown
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get settingsDefaultLocationNone;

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

  /// Settings: indicator shown when the user's own OFF credentials are configured and will be used for contributions
  ///
  /// In en, this message translates to:
  /// **'Contributions are sent under your own account.'**
  String get settingsOffAccountUser;

  /// Settings: indicator shown when no user OFF credentials are configured and contributions fall back to the developer's shared account
  ///
  /// In en, this message translates to:
  /// **'Contributions are sent under the app\'s shared account.'**
  String get settingsOffAccountFallback;

  /// Settings: indicator shown when neither the user's OFF credentials nor a fallback account are available
  ///
  /// In en, this message translates to:
  /// **'No account configured: contributions cannot be sent.'**
  String get settingsOffAccountNone;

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

  /// Home: message shown when no product is expiring or expired
  ///
  /// In en, this message translates to:
  /// **'Nothing expiring soon'**
  String get homeEmptyTitle;

  /// Home: message shown when the expiring-soon list fails to load
  ///
  /// In en, this message translates to:
  /// **'Could not load your inventory.'**
  String get homeErrorLoading;

  /// Home/Detail: relative days-until-expiry subtitle for a non-expired product
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =0{Expires today} one{Expires in 1 day} other{Expires in {days} days}}'**
  String homeDaysUntilExpiry(int days);

  /// Home/Detail: relative days-since-expiry subtitle for an already expired product
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{Expired 1 day ago} other{Expired {days} days ago}}'**
  String homeDaysSinceExpiry(int days);

  /// Overview: section header for the per-location summary tiles
  ///
  /// In en, this message translates to:
  /// **'By location'**
  String get overviewByLocation;

  /// Overview: section header for the per-status summary tiles
  ///
  /// In en, this message translates to:
  /// **'By status'**
  String get overviewByStatus;

  /// Overview: message shown when the summary counts fail to load
  ///
  /// In en, this message translates to:
  /// **'Could not load the inventory summary.'**
  String get overviewErrorLoading;

  /// Inventory: label for the location filter chip/dropdown
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get inventoryFilterLocation;

  /// Inventory: label for the status filter chip/dropdown
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get inventoryFilterStatus;

  /// Inventory: label for the category filter chip/dropdown
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get inventoryFilterCategory;

  /// Inventory: option meaning "no constraint" for a filter dimension
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get inventoryFilterAll;

  /// Inventory: button to reset every filter
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get inventoryClearFilters;

  /// Inventory: count of products matching the current filters
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No products} one{1 product} other{{count} products}}'**
  String inventoryResultCount(int count);

  /// Inventory: message shown when the filtered list is empty
  ///
  /// In en, this message translates to:
  /// **'No products match these filters'**
  String get inventoryEmptyTitle;

  /// Inventory: message shown when the product list fails to load
  ///
  /// In en, this message translates to:
  /// **'Could not load the inventory.'**
  String get inventoryErrorLoading;

  /// Detail: label for the brand field
  ///
  /// In en, this message translates to:
  /// **'Brand'**
  String get detailFieldBrand;

  /// Detail: label for the category field
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get detailFieldCategory;

  /// Detail: label for the storage location field
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get detailFieldLocation;

  /// Detail: label for the quantity/unit field
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get detailFieldQuantity;

  /// Detail: label for the expiry date field
  ///
  /// In en, this message translates to:
  /// **'Expiry date'**
  String get detailFieldExpiryDate;

  /// Detail: shown in place of the expiry date when the product has none
  ///
  /// In en, this message translates to:
  /// **'No expiry date'**
  String get detailFieldNoExpiryDate;

  /// Detail: label for the free-form notes field
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get detailFieldNotes;

  /// Detail: label for the barcode field
  ///
  /// In en, this message translates to:
  /// **'Barcode'**
  String get detailFieldBarcode;

  /// Detail: title of the edit dialog/screen
  ///
  /// In en, this message translates to:
  /// **'Edit product'**
  String get detailEditTitle;

  /// Detail: button to remove the product
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get detailRemove;

  /// Detail: snackbar message shown after removing a product
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" was removed.'**
  String detailRemoved(String name);

  /// Detail: snackbar action to undo a removal
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get detailUndo;

  /// Detail: message shown when the requested product id does not exist or was removed
  ///
  /// In en, this message translates to:
  /// **'This product no longer exists.'**
  String get detailNotFound;

  /// Detail: message shown when saving an edit fails
  ///
  /// In en, this message translates to:
  /// **'Could not save changes.'**
  String get detailSaveFailed;

  /// Detail: message shown when removing the product fails
  ///
  /// In en, this message translates to:
  /// **'Could not remove this product.'**
  String get detailRemoveFailed;

  /// Detail: message shown when undoing a removal fails
  ///
  /// In en, this message translates to:
  /// **'Could not undo the removal.'**
  String get detailRestoreFailed;

  /// Detail: snackbar message shown after successfully saving an edit
  ///
  /// In en, this message translates to:
  /// **'Changes saved.'**
  String get detailSaved;

  /// Scan: hint shown near the focus rectangle while looking for a barcode
  ///
  /// In en, this message translates to:
  /// **'Point the camera at a barcode'**
  String get scanFocusHint;

  /// Scan: shown while the camera is initializing
  ///
  /// In en, this message translates to:
  /// **'Starting camera…'**
  String get scanCameraStarting;

  /// Scan: tooltip for the button that expands the collapsed camera strip back to full height
  ///
  /// In en, this message translates to:
  /// **'Expand the camera'**
  String get scanCameraExpand;

  /// Scan: tooltip for the button that collapses the full-height camera to a thin strip
  ///
  /// In en, this message translates to:
  /// **'Collapse the camera'**
  String get scanCameraCollapse;

  /// Scan: shown when the camera permission was denied
  ///
  /// In en, this message translates to:
  /// **'Camera access was denied. Allow camera access to scan a barcode.'**
  String get scanCameraPermissionDenied;

  /// Scan: shown when the camera permission was permanently denied
  ///
  /// In en, this message translates to:
  /// **'Camera access is blocked. Enable it from the system settings to scan a barcode.'**
  String get scanCameraPermissionPermanentlyDenied;

  /// Scan: shown when no camera hardware is available (e.g. an emulator)
  ///
  /// In en, this message translates to:
  /// **'No camera is available on this device.'**
  String get scanCameraUnavailable;

  /// Scan: shown for an unspecified camera failure
  ///
  /// In en, this message translates to:
  /// **'The camera could not be started.'**
  String get scanCameraError;

  /// Scan: button to retry starting the camera after a failure
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get scanRetryCamera;

  /// Scan: title of the product description/category card
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get scanProductCardTitle;

  /// Scan: title of the expiry date card
  ///
  /// In en, this message translates to:
  /// **'Expiry date'**
  String get scanExpiryCardTitle;

  /// Scan: hint shown on a locked (recognized-product) card
  ///
  /// In en, this message translates to:
  /// **'Tap to edit'**
  String get scanTapToEdit;

  /// Scan: label for the product name text field
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get scanNameLabel;

  /// Scan: validation error when the product name field is empty
  ///
  /// In en, this message translates to:
  /// **'Enter a product name.'**
  String get scanNameRequired;

  /// Scan: label for the brand text field
  ///
  /// In en, this message translates to:
  /// **'Brand (optional)'**
  String get scanBrandLabel;

  /// Scan: label for the category dropdown
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get scanCategoryLabel;

  /// Scan: label for the storage location dropdown
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get scanLocationLabel;

  /// Scan: label for the quantity text field
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get scanQuantityLabel;

  /// Scan: validation error for the quantity field
  ///
  /// In en, this message translates to:
  /// **'Enter a quantity greater than zero.'**
  String get scanQuantityInvalid;

  /// Scan: label for the unit text field
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get scanUnitLabel;

  /// Scan: validation error when the unit field is empty
  ///
  /// In en, this message translates to:
  /// **'Enter a unit.'**
  String get scanUnitRequired;

  /// Scan: label for the expiry date picker field
  ///
  /// In en, this message translates to:
  /// **'Expiry date'**
  String get scanExpiryDateLabel;

  /// Scan: shown when no expiry date has been picked yet
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get scanExpiryDateNotSet;

  /// Scan: button to open the expiry date picker
  ///
  /// In en, this message translates to:
  /// **'Pick date'**
  String get scanPickDate;

  /// Scan: button to clear the picked expiry date
  ///
  /// In en, this message translates to:
  /// **'Clear date'**
  String get scanClearDate;

  /// Manual date entry: button, next to the calendar picker, that opens the type-a-date dialog
  ///
  /// In en, this message translates to:
  /// **'Type date'**
  String get manualDateAction;

  /// Manual date entry: title of the type-a-date dialog
  ///
  /// In en, this message translates to:
  /// **'Type the date'**
  String get manualDateTitle;

  /// Manual date entry: label of the text field in the type-a-date dialog
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get manualDateFieldLabel;

  /// Manual date entry: helper text explaining the accepted digit-only formats
  ///
  /// In en, this message translates to:
  /// **'8 digits, e.g. 17012028, 01172028 or 20280117 for 17 Jan 2028.'**
  String get manualDateHelper;

  /// Manual date entry: confirm button of the type-a-date dialog
  ///
  /// In en, this message translates to:
  /// **'Set date'**
  String get manualDateConfirm;

  /// Manual date entry: error shown when the field contains no digits
  ///
  /// In en, this message translates to:
  /// **'Enter a date.'**
  String get manualDateErrorEmpty;

  /// Manual date entry: error shown when the field does not contain exactly 8 digits
  ///
  /// In en, this message translates to:
  /// **'Enter exactly 8 digits: day, month and 4-digit year.'**
  String get manualDateErrorWrongLength;

  /// Manual date entry: error shown when the 8 digits form no valid or plausible calendar date
  ///
  /// In en, this message translates to:
  /// **'That is not a valid date. Check the day, the month and the year.'**
  String get manualDateErrorInvalid;

  /// Scan: shows the scanned barcode next to the manually-edited product
  ///
  /// In en, this message translates to:
  /// **'Barcode: {barcode}'**
  String scanBarcodeLabel(String barcode);

  /// Scan: shown when the barcode lookup returns "not found"
  ///
  /// In en, this message translates to:
  /// **'This product is not in Open Food Facts yet. Fill in the details manually.'**
  String get scanNotFound;

  /// Scan: shown when the recognized product data comes from a stale cache entry
  ///
  /// In en, this message translates to:
  /// **'Showing locally saved data; could not confirm it is up to date.'**
  String get scanStaleData;

  /// Scan: shown when offline/timeout and there is no cached product to fall back to
  ///
  /// In en, this message translates to:
  /// **'No internet connection and no saved data for this product. Fill in the details manually.'**
  String get scanOfflineNoCache;

  /// Scan: shown for a lookup failure other than not-found/offline/timeout (e.g. server error)
  ///
  /// In en, this message translates to:
  /// **'Could not look up this product. Fill in the details manually.'**
  String get scanLookupFailed;

  /// Scan: button to save the scanned product to the inventory
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get scanSaveAction;

  /// Scan: confirmation shown after a product was saved
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" was added to the inventory.'**
  String scanSaveSuccess(String name);

  /// Scan: error shown when saving the product fails
  ///
  /// In en, this message translates to:
  /// **'Could not save this product: {message}'**
  String scanSaveFailed(String message);

  /// Settings/Backup: title of the restore snapshot picker
  ///
  /// In en, this message translates to:
  /// **'Restore from backup'**
  String get backupRestoreTitle;

  /// Settings/Backup: button label opening the restore picker, and confirming the restore
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get backupRestoreAction;

  /// Settings/Backup: shown when the backup folder holds no snapshot
  ///
  /// In en, this message translates to:
  /// **'No backups found in this folder.'**
  String get backupRestoreEmpty;

  /// Settings/Backup: secondary line of a snapshot entry in the restore picker
  ///
  /// In en, this message translates to:
  /// **'{size} · schema v{schemaVersion} · device {deviceId}'**
  String backupRestoreSnapshotSubtitle(
    String size,
    String schemaVersion,
    String deviceId,
  );

  /// Settings/Backup: title of the destructive restore confirmation dialog
  ///
  /// In en, this message translates to:
  /// **'Replace all local data?'**
  String get backupRestoreConfirmTitle;

  /// Settings/Backup: body of the destructive restore confirmation, stating exactly what is lost
  ///
  /// In en, this message translates to:
  /// **'The backup from {createdAt} will replace the inventory currently on this device.\n\nProducts, locations and categories added or changed since that backup will be permanently lost. This cannot be undone.\n\nThis device\'s settings, including where backups are saved, stay as they are.'**
  String backupRestoreConfirmBody(String createdAt);

  /// Settings/Backup: confirmation after a successful restore
  ///
  /// In en, this message translates to:
  /// **'Backup restored.'**
  String get backupRestoreSucceeded;

  /// Settings/Backup: confirmation after a successful manual backup
  ///
  /// In en, this message translates to:
  /// **'Backup completed.'**
  String get backupUploadSucceeded;

  /// Settings/Backup: no backup folder has been chosen yet
  ///
  /// In en, this message translates to:
  /// **'Choose a backup folder first.'**
  String get backupErrorFolderNotChosen;

  /// Settings/Backup: the persisted access grant to the chosen folder is no longer valid
  ///
  /// In en, this message translates to:
  /// **'Open Fridge Manager no longer has permission to use this backup folder. Choose it again.'**
  String get backupErrorPermissionRevoked;

  /// Settings/Backup: the downloaded snapshot failed validation
  ///
  /// In en, this message translates to:
  /// **'This backup is damaged and cannot be restored. Your data has not been changed.'**
  String get backupErrorCorruptedSnapshot;

  /// Settings/Backup: the snapshot schema is newer than this build supports
  ///
  /// In en, this message translates to:
  /// **'This backup was made by a newer version of the app. Update Open Fridge Manager before restoring it.'**
  String get backupErrorIncompatibleSchema;

  /// Settings/Backup: local filesystem failure
  ///
  /// In en, this message translates to:
  /// **'Could not read or write the database file on this device.'**
  String get backupErrorIo;

  /// Settings/Backup: the chosen snapshot was deleted before it could be restored
  ///
  /// In en, this message translates to:
  /// **'This backup no longer exists.'**
  String get backupErrorSnapshotNotFound;

  /// Settings/Backup: unclassified backup failure
  ///
  /// In en, this message translates to:
  /// **'The backup folder returned an unexpected error.'**
  String get backupErrorUnexpected;

  /// Scan (remove): title shown when the scanned barcode matches no product currently in the inventory
  ///
  /// In en, this message translates to:
  /// **'No matching product'**
  String get scanRemoveNoMatchTitle;

  /// Scan (remove): message shown when the scanned barcode matches no product currently in the inventory
  ///
  /// In en, this message translates to:
  /// **'No product with this barcode was found in your inventory.'**
  String get scanRemoveNoMatch;

  /// Scan (remove): button shown after a no-match/removed outcome, letting the user scan again without leaving the page
  ///
  /// In en, this message translates to:
  /// **'Scan another barcode'**
  String get scanRemoveScanAnother;

  /// Scan (remove): title of the disambiguation list when more than one product matches the scanned barcode
  ///
  /// In en, this message translates to:
  /// **'Multiple matches'**
  String get scanRemoveDisambiguationTitle;

  /// Scan (remove): explanatory text above the disambiguation list
  ///
  /// In en, this message translates to:
  /// **'Several products match this barcode. Choose which one to remove; the one closest to expiring is listed first.'**
  String get scanRemoveDisambiguationHint;

  /// Scan (remove): title of the confirmation dialog before removing the matched product
  ///
  /// In en, this message translates to:
  /// **'Remove this product?'**
  String get scanRemoveConfirmTitle;

  /// Scan (remove): body of the confirmation dialog, summarizing which product is about to be removed
  ///
  /// In en, this message translates to:
  /// **'{name} · {location} · {expiry}'**
  String scanRemoveConfirmBody(String name, String location, String expiry);

  /// Scan (remove): confirm button in the removal confirmation dialog
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get scanRemoveConfirmAction;

  /// Scan (remove): cancel button in the removal confirmation dialog
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get scanRemoveCancelAction;

  /// Scan (remove): snackbar message shown after removing the matched product
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" was removed from the inventory.'**
  String scanRemoveSuccess(String name);

  /// Scan (remove): error shown when removing the matched product fails
  ///
  /// In en, this message translates to:
  /// **'Could not remove this product: {message}'**
  String scanRemoveFailed(String message);

  /// Scan (remove): snackbar action to undo a removal
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get scanRemoveUndo;

  /// Scan (remove): message shown when undoing a removal fails
  ///
  /// In en, this message translates to:
  /// **'Could not undo the removal.'**
  String get scanRemoveUndoFailed;

  /// Scan (expiry flow): shown before a barcode has been scanned, prompting the user to scan one first
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the product\'s barcode to find it in your inventory.'**
  String get scanExpiryScanBarcodeHint;

  /// Scan (expiry flow): shown when the scanned barcode matches no product in the inventory
  ///
  /// In en, this message translates to:
  /// **'This product is not in your inventory. Add it first, then scan again to set its expiry date.'**
  String get scanExpiryProductNotFound;

  /// Scan (expiry flow): shown when the scanned barcode matches more than one product in the inventory
  ///
  /// In en, this message translates to:
  /// **'More than one product in your inventory has this barcode. Open the product from its detail page to set its expiry date.'**
  String get scanExpiryAmbiguousProduct;

  /// Scan (expiry flow): button to capture a photo of the expiry date print for OCR
  ///
  /// In en, this message translates to:
  /// **'Take photo of expiry date'**
  String get scanExpiryCaptureAction;

  /// Scan (expiry flow): shown when OCR ran but no plausible date was found in the photo
  ///
  /// In en, this message translates to:
  /// **'No date was recognized in the photo. Enter it manually below.'**
  String get scanExpiryNoDateRecognized;

  /// Scan (expiry flow): shown when the photo could not be captured or processed
  ///
  /// In en, this message translates to:
  /// **'Could not read the photo. Enter the date manually below.'**
  String get scanExpiryCaptureFailed;

  /// Scan (mode-less session): verb button that adds one unit of the lot in focus
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get scanAddVerb;

  /// Scan (mode-less session): verb button that removes one unit of the lot in focus
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get scanRemoveVerb;

  /// Scan (mode-less session, choosing step): summary of how many units are on hand and when the earliest lot expires
  ///
  /// In en, this message translates to:
  /// **'You have {total} · first expires {expiry}'**
  String scanChoosingSummary(String total, String expiry);

  /// Scan (mode-less session, choosing step): identifies the lot picked by FEFO ordering by its expiry date
  ///
  /// In en, this message translates to:
  /// **'from the {expiry} lot'**
  String scanFefoLotLabel(String expiry);

  /// Scan (mode-less session, choosing step): button to focus a different lot than the one picked by FEFO ordering
  ///
  /// In en, this message translates to:
  /// **'change'**
  String get scanChangeLotAction;

  /// Scan (mode-less session, focused step): title showing the name of the lot just committed or picked
  ///
  /// In en, this message translates to:
  /// **'Added · {name}'**
  String scanFocusedAddedTitle(String name);

  /// Scan (mode-less session): current value of the quantity stepper
  ///
  /// In en, this message translates to:
  /// **'{quantity} {unit}'**
  String scanQuantityStepperLabel(String quantity, String unit);

  /// Scan (mode-less session): link that expands the full product form
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get scanDetailsLink;

  /// Scan (mode-less session, expiry slot): button that opens the type-a-date dialog
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get scanExpiryTypeAction;

  /// Scan (mode-less session, expiry slot): button that opens the calendar date picker
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get scanExpiryCalendarAction;

  /// Scan (expiry slot): inline confirmation, also announced to screen readers, shown after the expiry date was written onto the lot
  ///
  /// In en, this message translates to:
  /// **'Expiry date saved'**
  String get scanExpiryDateSaved;

  /// Scan (expiry slot): semantic label of the small progress indicator shown while the expiry date is being written
  ///
  /// In en, this message translates to:
  /// **'Saving expiry date'**
  String get scanExpiryDateSaving;

  /// Settings: backup destination status when backups go to Google Drive, with the Google account email
  ///
  /// In en, this message translates to:
  /// **'Google Drive: {account}'**
  String settingsBackupDriveChosen(String account);

  /// Settings: backup destination status when backups go to Google Drive and the account email is unknown
  ///
  /// In en, this message translates to:
  /// **'Google Drive'**
  String get settingsBackupDriveChosenNoAccount;

  /// Settings: button that connects Google Drive and makes it the backup destination
  ///
  /// In en, this message translates to:
  /// **'Use Google Drive'**
  String get settingsBackupUseDrive;

  /// Settings: button that re-authorizes Google Drive and recreates the backup folder if it is missing
  ///
  /// In en, this message translates to:
  /// **'Reconnect Google Drive'**
  String get settingsBackupReconnectDrive;

  /// Settings: warning shown when a backup failed because Google Drive must be authorized again
  ///
  /// In en, this message translates to:
  /// **'Google Drive needs to be reconnected: backups cannot be saved until you do.'**
  String get settingsBackupDriveReconnectNeeded;

  /// Settings/Backup: confirmation after Google Drive became the backup destination
  ///
  /// In en, this message translates to:
  /// **'Backups will be saved to Google Drive.'**
  String get backupDriveConnected;

  /// Settings/Backup: Google Drive could not be used without authorizing the app again
  ///
  /// In en, this message translates to:
  /// **'Google Drive needs to be reconnected. Tap “Reconnect Google Drive”.'**
  String get backupErrorAuthorizationRequired;

  /// Settings/Backup: the Google Drive backup folder was deleted, trashed or is no longer writable
  ///
  /// In en, this message translates to:
  /// **'The backup folder on Google Drive is no longer available. Reconnect Google Drive to create it again.'**
  String get backupErrorDriveFolderUnavailable;

  /// Settings/Backup: connecting Google Drive or preparing its backup folder failed
  ///
  /// In en, this message translates to:
  /// **'Could not connect Google Drive.'**
  String get backupErrorDriveConnect;

  /// Settings/Sharing: section title
  ///
  /// In en, this message translates to:
  /// **'Sharing'**
  String get sharingTitle;

  /// Settings/Sharing: status when not a member
  ///
  /// In en, this message translates to:
  /// **'You are not in a shared pantry.'**
  String get sharingNotMember;

  /// Settings/Sharing: explanation when not a member
  ///
  /// In en, this message translates to:
  /// **'Share the inventory through a file on Google Drive: create a pantry, or join one you have been invited to.'**
  String get sharingIntro;

  /// Settings/Sharing: create button
  ///
  /// In en, this message translates to:
  /// **'Create pantry'**
  String get sharingCreate;

  /// Settings/Sharing: join button
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get sharingJoin;

  /// Settings/Sharing: status of the owner
  ///
  /// In en, this message translates to:
  /// **'You own this shared pantry.'**
  String get sharingOwner;

  /// Settings/Sharing: status of a member, owner unknown
  ///
  /// In en, this message translates to:
  /// **'You are a member of a shared pantry.'**
  String get sharingMember;

  /// Settings/Sharing: status of a member
  ///
  /// In en, this message translates to:
  /// **'You are a member of the pantry shared by {owner}.'**
  String sharingMemberOf(String owner);

  /// Settings/Sharing: status while the role is not known
  ///
  /// In en, this message translates to:
  /// **'You are in a shared pantry.'**
  String get sharingInPantry;

  /// Settings/Sharing: last completed sync
  ///
  /// In en, this message translates to:
  /// **'Last sync: {dateTime}'**
  String sharingLastSync(String dateTime);

  /// Settings/Sharing: no completed sync yet
  ///
  /// In en, this message translates to:
  /// **'Never synced'**
  String get sharingNeverSynced;

  /// Settings/Sharing: manual sync button
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get sharingSyncNow;

  /// Settings/Sharing: manual sync succeeded
  ///
  /// In en, this message translates to:
  /// **'Pantry synced.'**
  String get sharingSyncDone;

  /// Settings/Sharing: authorize Google again
  ///
  /// In en, this message translates to:
  /// **'Reconnect'**
  String get sharingReconnect;

  /// Settings/Sharing: retry loading from Drive
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get sharingRetry;

  /// Settings/Sharing: heading above the code and link buttons
  ///
  /// In en, this message translates to:
  /// **'Invitation'**
  String get sharingCodeTitle;

  /// Settings/Sharing: how to use the code, after the invitation
  ///
  /// In en, this message translates to:
  /// **'Then send them the code or the link, to paste under Join. They grant no access by themselves: they only work for someone already invited.'**
  String get sharingCodeHint;

  /// Settings/Sharing: copy the invitation code
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get sharingCopyCode;

  /// Settings/Sharing: copy the file link
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get sharingCopyLink;

  /// Settings/Sharing: after copying
  ///
  /// In en, this message translates to:
  /// **'Copied to the clipboard.'**
  String get sharingCopied;

  /// Settings/Sharing: above the invitation field; the invitation, not the code, grants access
  ///
  /// In en, this message translates to:
  /// **'Access comes from the invitation: enter the email of the Google account the other person uses in the app on their phone.'**
  String get sharingInviteHint;

  /// Settings/Sharing: invite field
  ///
  /// In en, this message translates to:
  /// **'Google email of the person to invite'**
  String get sharingInviteLabel;

  /// Settings/Sharing: invite button
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get sharingInvite;

  /// Settings/Sharing: invalid email
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get sharingInviteInvalid;

  /// Settings/Sharing: invitation succeeded
  ///
  /// In en, this message translates to:
  /// **'Invitation sent to {email}. Now send them the code or the link.'**
  String sharingInviteSent(String email);

  /// Settings/Sharing: drive.file limitation shown to the owner (build option SYNC_DRIVE_SCOPE=file)
  ///
  /// In en, this message translates to:
  /// **'With this build of the app a Google account different from yours cannot open the pantry, even when invited.'**
  String get sharingInviteLimit;

  /// Settings/Sharing: members heading
  ///
  /// In en, this message translates to:
  /// **'People with access'**
  String get sharingMembersTitle;

  /// Settings/Sharing: role label
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get sharingMemberRoleOwner;

  /// Settings/Sharing: member without name and email
  ///
  /// In en, this message translates to:
  /// **'Unknown account'**
  String get sharingMemberUnknown;

  /// Settings/Sharing: remove member tooltip
  ///
  /// In en, this message translates to:
  /// **'Remove access'**
  String get sharingRemoveMember;

  /// Settings/Sharing: remove member dialog title
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String sharingRemoveMemberTitle(String name);

  /// Settings/Sharing: remove member dialog body
  ///
  /// In en, this message translates to:
  /// **'This person will stop receiving changes. They keep the copy of the inventory already on their device.'**
  String get sharingRemoveMemberBody;

  /// Settings/Sharing: member whose access is inherited from the folder
  ///
  /// In en, this message translates to:
  /// **'Access from the Drive folder'**
  String get sharingMemberFromFolder;

  /// Settings/Sharing: shown under the members when some access comes from the folder
  ///
  /// In en, this message translates to:
  /// **'Access inherited from the Drive folder that holds the pantry cannot be removed from the app: remove it on drive.google.com, in the sharing settings of the folder. Anyone with access to the folder can also see the backups saved on Drive.'**
  String get sharingFolderAccessHint;

  /// Settings/Sharing: removing a member was denied
  ///
  /// In en, this message translates to:
  /// **'Drive refused to remove the access. If it comes from the folder that holds the pantry, remove it on drive.google.com.'**
  String get sharingRemoveMemberRefused;

  /// Settings/Sharing: removing a member failed
  ///
  /// In en, this message translates to:
  /// **'The access could not be removed. Try again later.'**
  String get sharingRemoveMemberFailed;

  /// Settings/Sharing: leave button
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get sharingLeave;

  /// Settings/Sharing: leave dialog title
  ///
  /// In en, this message translates to:
  /// **'Leave the shared pantry?'**
  String get sharingLeaveTitle;

  /// Settings/Sharing: leave dialog body
  ///
  /// In en, this message translates to:
  /// **'The inventory stays on this device and is no longer synced. If you later join another pantry choosing Merge, these products are added to it.'**
  String get sharingLeaveBody;

  /// Settings/Sharing: after leaving
  ///
  /// In en, this message translates to:
  /// **'You left the shared pantry.'**
  String get sharingLeft;

  /// Settings/Sharing: delete button (owner)
  ///
  /// In en, this message translates to:
  /// **'Delete pantry'**
  String get sharingDelete;

  /// Settings/Sharing: delete dialog title
  ///
  /// In en, this message translates to:
  /// **'Delete the shared pantry?'**
  String get sharingDeleteTitle;

  /// Settings/Sharing: delete dialog body
  ///
  /// In en, this message translates to:
  /// **'The shared file is moved to the Drive trash and members stop syncing. The inventory on each device stays.'**
  String get sharingDeleteBody;

  /// Settings/Sharing: after deleting
  ///
  /// In en, this message translates to:
  /// **'Shared pantry deleted.'**
  String get sharingDeleted;

  /// Settings/Sharing: after creating
  ///
  /// In en, this message translates to:
  /// **'Shared pantry created.'**
  String get sharingCreated;

  /// Settings/Sharing: title when the account already owns one
  ///
  /// In en, this message translates to:
  /// **'You already have a shared pantry'**
  String get sharingExistingTitle;

  /// Settings/Sharing: body when creating
  ///
  /// In en, this message translates to:
  /// **'This Google account already created a shared pantry. Join it instead of creating another one.'**
  String get sharingExistingBody;

  /// Settings/Sharing: title when joining and the account owns one
  ///
  /// In en, this message translates to:
  /// **'Pantry found'**
  String get sharingFoundTitle;

  /// Settings/Sharing: body when joining
  ///
  /// In en, this message translates to:
  /// **'This Google account has a shared pantry. Join it, or paste the code of another one.'**
  String get sharingFoundBody;

  /// Settings/Sharing: creation date of a found pantry
  ///
  /// In en, this message translates to:
  /// **'Created on {dateTime}'**
  String sharingFoundCreatedAt(String dateTime);

  /// Settings/Sharing: found pantry without a date
  ///
  /// In en, this message translates to:
  /// **'Shared pantry'**
  String get sharingFoundUnknownDate;

  /// Settings/Sharing: paste another code instead
  ///
  /// In en, this message translates to:
  /// **'Use a code'**
  String get sharingUseCode;

  /// Settings/Sharing: paste dialog title
  ///
  /// In en, this message translates to:
  /// **'Join a pantry'**
  String get sharingCodeDialogTitle;

  /// Settings/Sharing: paste dialog, above the field
  ///
  /// In en, this message translates to:
  /// **'It only works if the owner has already invited the Google account you use in this app.'**
  String get sharingCodeDialogHint;

  /// Settings/Sharing: paste dialog, the Google account of this app
  ///
  /// In en, this message translates to:
  /// **'Account in use: {email}'**
  String sharingCodeDialogAccount(String email);

  /// Settings/Sharing: paste field
  ///
  /// In en, this message translates to:
  /// **'Invitation code or link'**
  String get sharingCodeFieldLabel;

  /// Settings/Sharing: invalid pasted text
  ///
  /// In en, this message translates to:
  /// **'This is not a pantry code or a Drive file link.'**
  String get sharingCodeInvalid;

  /// Settings/Sharing: continue button
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get sharingContinue;

  /// Settings/Sharing: merge or replace dialog title
  ///
  /// In en, this message translates to:
  /// **'This device already has data'**
  String get sharingChoiceTitle;

  /// Settings/Sharing: counts before joining
  ///
  /// In en, this message translates to:
  /// **'On this device: {localProducts} products, {localCategories} categories, {localLocations} locations.\nIn the shared pantry: {remoteProducts} products, {remoteCategories} categories, {remoteLocations} locations.'**
  String sharingChoiceCounts(
    int localProducts,
    int localCategories,
    int localLocations,
    int remoteProducts,
    int remoteCategories,
    int remoteLocations,
  );

  /// Settings/Sharing: modified built-ins count
  ///
  /// In en, this message translates to:
  /// **'Built-in items you changed: {count}.'**
  String sharingChoiceModifiedBuiltIns(int count);

  /// Settings/Sharing: merge choice
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get sharingMerge;

  /// Settings/Sharing: merge explanation
  ///
  /// In en, this message translates to:
  /// **'Your products, including any left from a previous pantry, become visible to every member.'**
  String get sharingMergeHint;

  /// Settings/Sharing: replace choice
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get sharingReplace;

  /// Settings/Sharing: replace explanation
  ///
  /// In en, this message translates to:
  /// **'The inventory on this device is deleted and replaced by the shared one.'**
  String get sharingReplaceHint;

  /// Settings/Sharing: replace confirmation title
  ///
  /// In en, this message translates to:
  /// **'Replace the inventory on this device?'**
  String get sharingReplaceTitle;

  /// Settings/Sharing: replace confirmation body
  ///
  /// In en, this message translates to:
  /// **'Products, categories and locations on this device are permanently deleted and replaced by those of the shared pantry. This cannot be undone.'**
  String get sharingReplaceBody;

  /// Settings/Sharing: replace after a backup
  ///
  /// In en, this message translates to:
  /// **'Back up and replace'**
  String get sharingReplaceWithBackup;

  /// Settings/Sharing: replace without a backup
  ///
  /// In en, this message translates to:
  /// **'Replace without backup'**
  String get sharingReplaceWithoutBackup;

  /// Settings/Sharing: backup before replace failed
  ///
  /// In en, this message translates to:
  /// **'The backup failed, so nothing was replaced. {reason}'**
  String sharingReplaceBackupFailed(String reason);

  /// Settings/Sharing: after joining
  ///
  /// In en, this message translates to:
  /// **'You joined the shared pantry.'**
  String get sharingJoined;

  /// Settings/Sharing: joined but the upload failed
  ///
  /// In en, this message translates to:
  /// **'You joined the shared pantry. Your changes will be sent at the next sync.'**
  String get sharingJoinedUploadPending;

  /// Settings/Sharing: notFound and accessDenied
  ///
  /// In en, this message translates to:
  /// **'The pantry is no longer accessible, or you are not allowed to open it. Your data stays on this device.'**
  String get sharingErrorNotAccessible;

  /// Settings/Sharing: notFound and accessDenied while joining
  ///
  /// In en, this message translates to:
  /// **'Pantry not found, or not accessible with this account. Ask the owner to invite the Google account you use in this app: the code alone is not enough.'**
  String get sharingErrorNotInvited;

  /// Settings/Sharing: added to the above with the drive.file scope
  ///
  /// In en, this message translates to:
  /// **'If your Google account is not the one that created it, this build of the app cannot open it even if you were invited.'**
  String get sharingErrorOtherAccountLimit;

  /// Settings/Sharing: authorizationRequired
  ///
  /// In en, this message translates to:
  /// **'Google Drive needs to be reconnected.'**
  String get sharingErrorAuthorizationRequired;

  /// Settings/Sharing: payloadTooNew
  ///
  /// In en, this message translates to:
  /// **'The pantry was written by a newer version of the app. Update Open Fridge Manager to keep syncing.'**
  String get sharingErrorPayloadTooNew;

  /// Settings/Sharing: invalidFile and integrity
  ///
  /// In en, this message translates to:
  /// **'The file is not a valid shared pantry of this app. Nothing was changed.'**
  String get sharingErrorInvalidFile;

  /// Settings/Sharing: wrongPantry
  ///
  /// In en, this message translates to:
  /// **'The file now holds a different pantry. Leave and join again.'**
  String get sharingErrorWrongPantry;

  /// Settings/Sharing: network
  ///
  /// In en, this message translates to:
  /// **'Google Drive could not be reached. Try again later.'**
  String get sharingErrorNetwork;

  /// Settings/Sharing: suspended
  ///
  /// In en, this message translates to:
  /// **'A restore is in progress. Try again when it has finished.'**
  String get sharingErrorBusy;

  /// Settings/Sharing: anything else
  ///
  /// In en, this message translates to:
  /// **'The operation on the shared pantry failed.'**
  String get sharingErrorUnexpected;

  /// Settings/Sharing: added under an access error; details are untranslated HTTP status, Drive reason, account and scope
  ///
  /// In en, this message translates to:
  /// **'Technical details: {details}'**
  String sharingErrorDetails(String details);

  /// Settings/Sharing: copies the technical details of an error
  ///
  /// In en, this message translates to:
  /// **'Copy details'**
  String get sharingCopyDetails;

  /// Restore confirmation: extra paragraph for a pantry member
  ///
  /// In en, this message translates to:
  /// **'You are in a shared pantry: the restore takes this device back, not the pantry. The next sync brings back the newer versions from the pantry, and restored items the pantry has never seen are shared with it.'**
  String get backupRestoreConfirmShared;

  /// A category or location another member of the shared pantry deleted while a product still uses it (ADR-11, D3): its last name, marked as deleted
  ///
  /// In en, this message translates to:
  /// **'{name} (deleted)'**
  String taxonomyDeletedName(String name);

  /// Detail: validation message when saving a product whose category was deleted
  ///
  /// In en, this message translates to:
  /// **'This category was deleted: choose another one.'**
  String get detailCategoryDeleted;

  /// Detail: validation message when saving a product whose location was deleted
  ///
  /// In en, this message translates to:
  /// **'This location was deleted: choose another one.'**
  String get detailLocationDeleted;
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
