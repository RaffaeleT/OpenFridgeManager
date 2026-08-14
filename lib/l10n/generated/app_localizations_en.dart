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

  @override
  String get homeEmptyTitle => 'Nothing expiring soon';

  @override
  String get homeErrorLoading => 'Could not load your inventory.';

  @override
  String homeDaysUntilExpiry(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Expires in $days days',
      one: 'Expires in 1 day',
      zero: 'Expires today',
    );
    return '$_temp0';
  }

  @override
  String homeDaysSinceExpiry(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Expired $days days ago',
      one: 'Expired 1 day ago',
    );
    return '$_temp0';
  }

  @override
  String get overviewByLocation => 'By location';

  @override
  String get overviewByStatus => 'By status';

  @override
  String get overviewErrorLoading => 'Could not load the inventory summary.';

  @override
  String get inventoryFilterLocation => 'Location';

  @override
  String get inventoryFilterStatus => 'Status';

  @override
  String get inventoryFilterCategory => 'Category';

  @override
  String get inventoryFilterAll => 'All';

  @override
  String get inventoryClearFilters => 'Clear filters';

  @override
  String inventoryResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count products',
      one: '1 product',
      zero: 'No products',
    );
    return '$_temp0';
  }

  @override
  String get inventoryEmptyTitle => 'No products match these filters';

  @override
  String get inventoryErrorLoading => 'Could not load the inventory.';

  @override
  String get detailFieldBrand => 'Brand';

  @override
  String get detailFieldCategory => 'Category';

  @override
  String get detailFieldLocation => 'Location';

  @override
  String get detailFieldQuantity => 'Quantity';

  @override
  String get detailFieldExpiryDate => 'Expiry date';

  @override
  String get detailFieldNoExpiryDate => 'No expiry date';

  @override
  String get detailFieldNotes => 'Notes';

  @override
  String get detailFieldBarcode => 'Barcode';

  @override
  String get detailEditTitle => 'Edit product';

  @override
  String get detailRemove => 'Remove';

  @override
  String detailRemoved(String name) {
    return '\"$name\" was removed.';
  }

  @override
  String get detailUndo => 'Undo';

  @override
  String get detailNotFound => 'This product no longer exists.';

  @override
  String get detailSaveFailed => 'Could not save changes.';

  @override
  String get detailRemoveFailed => 'Could not remove this product.';

  @override
  String get detailRestoreFailed => 'Could not undo the removal.';

  @override
  String get detailSaved => 'Changes saved.';

  @override
  String get scanFocusHint => 'Point the camera at a barcode';

  @override
  String get scanCameraStarting => 'Starting camera…';

  @override
  String get scanCameraPermissionDenied =>
      'Camera access was denied. Allow camera access to scan a barcode.';

  @override
  String get scanCameraPermissionPermanentlyDenied =>
      'Camera access is blocked. Enable it from the system settings to scan a barcode.';

  @override
  String get scanCameraUnavailable => 'No camera is available on this device.';

  @override
  String get scanCameraError => 'The camera could not be started.';

  @override
  String get scanRetryCamera => 'Try again';

  @override
  String get scanProductCardTitle => 'Product';

  @override
  String get scanExpiryCardTitle => 'Expiry date';

  @override
  String get scanTapToEdit => 'Tap to edit';

  @override
  String get scanNameLabel => 'Name';

  @override
  String get scanNameRequired => 'Enter a product name.';

  @override
  String get scanBrandLabel => 'Brand (optional)';

  @override
  String get scanCategoryLabel => 'Category';

  @override
  String get scanLocationLabel => 'Location';

  @override
  String get scanQuantityLabel => 'Quantity';

  @override
  String get scanQuantityInvalid => 'Enter a quantity greater than zero.';

  @override
  String get scanUnitLabel => 'Unit';

  @override
  String get scanUnitRequired => 'Enter a unit.';

  @override
  String get scanExpiryDateLabel => 'Expiry date';

  @override
  String get scanExpiryDateNotSet => 'Not set';

  @override
  String get scanPickDate => 'Pick date';

  @override
  String get scanClearDate => 'Clear date';

  @override
  String scanBarcodeLabel(String barcode) {
    return 'Barcode: $barcode';
  }

  @override
  String get scanNotFound =>
      'This product is not in Open Food Facts yet. Fill in the details manually.';

  @override
  String get scanStaleData =>
      'Showing locally saved data; could not confirm it is up to date.';

  @override
  String get scanOfflineNoCache =>
      'No internet connection and no saved data for this product. Fill in the details manually.';

  @override
  String get scanLookupFailed =>
      'Could not look up this product. Fill in the details manually.';

  @override
  String get scanSaveAction => 'Save';

  @override
  String scanSaveSuccess(String name) {
    return '\"$name\" was added to the inventory.';
  }

  @override
  String scanSaveFailed(String message) {
    return 'Could not save this product: $message';
  }

  @override
  String get driveRestoreTitle => 'Restore from backup';

  @override
  String get driveRestoreAction => 'Restore';

  @override
  String get driveRestoreEmpty => 'No backups found in your Google Drive.';

  @override
  String get driveRestoreLoadFailed => 'Could not list your backups.';

  @override
  String driveRestoreSnapshotSubtitle(
    String size,
    String schemaVersion,
    String deviceId,
  ) {
    return '$size · schema v$schemaVersion · device $deviceId';
  }

  @override
  String get driveRestoreConfirmTitle => 'Replace all local data?';

  @override
  String driveRestoreConfirmBody(String createdAt) {
    return 'The backup from $createdAt will replace everything currently on this device.\n\nProducts, locations, categories and settings added or changed since that backup will be permanently lost. This cannot be undone.';
  }

  @override
  String get driveRestoreInProgress => 'Restoring backup…';

  @override
  String get driveRestoreSucceeded => 'Backup restored.';

  @override
  String get driveBackupSucceeded => 'Backup uploaded.';

  @override
  String get driveErrorNotAuthenticated => 'Connect a Google account first.';

  @override
  String get driveErrorNotAuthorized =>
      'Open Fridge Manager needs permission to use your Drive backup folder.';

  @override
  String get driveErrorNetwork => 'No connection to Google Drive.';

  @override
  String get driveErrorQuota =>
      'Your Google Drive is full, or the app hit a usage limit.';

  @override
  String get driveErrorCorruptedSnapshot =>
      'This backup is damaged and cannot be restored. Your data has not been changed.';

  @override
  String get driveErrorIncompatibleSchema =>
      'This backup was made by a newer version of the app. Update Open Fridge Manager before restoring it.';

  @override
  String get driveErrorIo =>
      'Could not read or write the database file on this device.';

  @override
  String get driveErrorSnapshotNotFound => 'This backup no longer exists.';

  @override
  String get driveErrorUnexpected =>
      'Google Drive returned an unexpected error.';

  @override
  String get scanRemoveNoMatchTitle => 'No matching product';

  @override
  String get scanRemoveNoMatch =>
      'No product with this barcode was found in your inventory.';

  @override
  String get scanRemoveScanAnother => 'Scan another barcode';

  @override
  String get scanRemoveDisambiguationTitle => 'Multiple matches';

  @override
  String get scanRemoveDisambiguationHint =>
      'Several products match this barcode. Choose which one to remove; the one closest to expiring is listed first.';

  @override
  String get scanRemoveConfirmTitle => 'Remove this product?';

  @override
  String scanRemoveConfirmBody(String name, String location, String expiry) {
    return '$name · $location · $expiry';
  }

  @override
  String get scanRemoveConfirmAction => 'Remove';

  @override
  String get scanRemoveCancelAction => 'Cancel';

  @override
  String scanRemoveSuccess(String name) {
    return '\"$name\" was removed from the inventory.';
  }

  @override
  String scanRemoveFailed(String message) {
    return 'Could not remove this product: $message';
  }

  @override
  String get scanRemoveUndo => 'Undo';

  @override
  String get scanRemoveUndoFailed => 'Could not undo the removal.';

  @override
  String get scanExpiryScanBarcodeHint =>
      'Point the camera at the product\'s barcode to find it in your inventory.';

  @override
  String get scanExpiryProductNotFound =>
      'This product is not in your inventory. Add it first, then scan again to set its expiry date.';

  @override
  String get scanExpiryAmbiguousProduct =>
      'More than one product in your inventory has this barcode. Open the product from its detail page to set its expiry date.';

  @override
  String get scanExpiryCaptureAction => 'Take photo of expiry date';

  @override
  String get scanExpiryNoDateRecognized =>
      'No date was recognized in the photo. Enter it manually below.';

  @override
  String get scanExpiryCaptureFailed =>
      'Could not read the photo. Enter the date manually below.';
}
