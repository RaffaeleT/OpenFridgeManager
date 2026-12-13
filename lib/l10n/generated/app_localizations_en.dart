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
  String get settingsSectionBackup => 'Backup';

  @override
  String get settingsBackupFolderNotChosen => 'No backup folder chosen';

  @override
  String settingsBackupFolderChosen(String folderName) {
    return 'Backup folder: $folderName';
  }

  @override
  String get settingsBackupChooseFolder => 'Choose folder';

  @override
  String get settingsBackupChangeFolder => 'Change';

  @override
  String get settingsBackupForgetFolder => 'Forget';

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
  String get settingsBackupRetentionLabel => 'Keep old backups';

  @override
  String settingsBackupRetentionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Keep last $count backups',
      one: 'Keep last 1 backup',
    );
    return '$_temp0';
  }

  @override
  String get settingsBackupRetentionNever => 'Never delete old backups';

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
  String get settingsDefaultLocationLabel => 'Default location';

  @override
  String get settingsDefaultLocationNone => 'None';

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
  String get settingsOffAccountUser =>
      'Contributions are sent under your own account.';

  @override
  String get settingsOffAccountFallback =>
      'Contributions are sent under the app\'s shared account.';

  @override
  String get settingsOffAccountNone =>
      'No account configured: contributions cannot be sent.';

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
  String get scanCameraExpand => 'Expand the camera';

  @override
  String get scanCameraCollapse => 'Collapse the camera';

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
  String get manualDateAction => 'Type date';

  @override
  String get manualDateTitle => 'Type the date';

  @override
  String get manualDateFieldLabel => 'Date';

  @override
  String get manualDateHelper =>
      '8 digits, e.g. 17012028, 01172028 or 20280117 for 17 Jan 2028.';

  @override
  String get manualDateConfirm => 'Set date';

  @override
  String get manualDateErrorEmpty => 'Enter a date.';

  @override
  String get manualDateErrorWrongLength =>
      'Enter exactly 8 digits: day, month and 4-digit year.';

  @override
  String get manualDateErrorInvalid =>
      'That is not a valid date. Check the day, the month and the year.';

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
  String get backupRestoreTitle => 'Restore from backup';

  @override
  String get backupRestoreAction => 'Restore';

  @override
  String get backupRestoreEmpty => 'No backups found in this folder.';

  @override
  String backupRestoreSnapshotSubtitle(
    String size,
    String schemaVersion,
    String deviceId,
  ) {
    return '$size · schema v$schemaVersion · device $deviceId';
  }

  @override
  String get backupRestoreConfirmTitle => 'Replace all local data?';

  @override
  String backupRestoreConfirmBody(String createdAt) {
    return 'The backup from $createdAt will replace the inventory currently on this device.\n\nProducts, locations and categories added or changed since that backup will be permanently lost. This cannot be undone.\n\nThis device\'s settings, including where backups are saved, stay as they are.';
  }

  @override
  String get backupRestoreSucceeded => 'Backup restored.';

  @override
  String get backupUploadSucceeded => 'Backup completed.';

  @override
  String get backupErrorFolderNotChosen => 'Choose a backup folder first.';

  @override
  String get backupErrorPermissionRevoked =>
      'Open Fridge Manager no longer has permission to use this backup folder. Choose it again.';

  @override
  String get backupErrorCorruptedSnapshot =>
      'This backup is damaged and cannot be restored. Your data has not been changed.';

  @override
  String get backupErrorIncompatibleSchema =>
      'This backup was made by a newer version of the app. Update Open Fridge Manager before restoring it.';

  @override
  String get backupErrorIo =>
      'Could not read or write the database file on this device.';

  @override
  String get backupErrorSnapshotNotFound => 'This backup no longer exists.';

  @override
  String get backupErrorUnexpected =>
      'The backup folder returned an unexpected error.';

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

  @override
  String get scanAddVerb => 'Add';

  @override
  String get scanRemoveVerb => 'Remove';

  @override
  String scanChoosingSummary(String total, String expiry) {
    return 'You have $total · first expires $expiry';
  }

  @override
  String scanFefoLotLabel(String expiry) {
    return 'from the $expiry lot';
  }

  @override
  String get scanChangeLotAction => 'change';

  @override
  String scanFocusedAddedTitle(String name) {
    return 'Added · $name';
  }

  @override
  String scanQuantityStepperLabel(String quantity, String unit) {
    return '$quantity $unit';
  }

  @override
  String get scanDetailsLink => 'Details';

  @override
  String get scanExpiryTypeAction => 'Type';

  @override
  String get scanExpiryCalendarAction => 'Calendar';

  @override
  String get scanExpiryDateSaved => 'Expiry date saved';

  @override
  String get scanExpiryDateSaving => 'Saving expiry date';

  @override
  String settingsBackupDriveChosen(String account) {
    return 'Google Drive: $account';
  }

  @override
  String get settingsBackupDriveChosenNoAccount => 'Google Drive';

  @override
  String get settingsBackupUseDrive => 'Use Google Drive';

  @override
  String get settingsBackupReconnectDrive => 'Reconnect Google Drive';

  @override
  String get settingsBackupDriveReconnectNeeded =>
      'Google Drive needs to be reconnected: backups cannot be saved until you do.';

  @override
  String get backupDriveConnected => 'Backups will be saved to Google Drive.';

  @override
  String get backupErrorAuthorizationRequired =>
      'Google Drive needs to be reconnected. Tap “Reconnect Google Drive”.';

  @override
  String get backupErrorDriveFolderUnavailable =>
      'The backup folder on Google Drive is no longer available. Reconnect Google Drive to create it again.';

  @override
  String get backupErrorDriveConnect => 'Could not connect Google Drive.';

  @override
  String get sharingTitle => 'Sharing';

  @override
  String get sharingNotMember => 'You are not in a shared pantry.';

  @override
  String get sharingIntro =>
      'Share the inventory through a file on Google Drive: create a pantry, or join one you have been invited to.';

  @override
  String get sharingCreate => 'Create pantry';

  @override
  String get sharingJoin => 'Join';

  @override
  String get sharingOwner => 'You own this shared pantry.';

  @override
  String get sharingMember => 'You are a member of a shared pantry.';

  @override
  String sharingMemberOf(String owner) {
    return 'You are a member of the pantry shared by $owner.';
  }

  @override
  String get sharingInPantry => 'You are in a shared pantry.';

  @override
  String sharingLastSync(String dateTime) {
    return 'Last sync: $dateTime';
  }

  @override
  String get sharingNeverSynced => 'Never synced';

  @override
  String get sharingSyncNow => 'Sync now';

  @override
  String get sharingSyncDone => 'Pantry synced.';

  @override
  String get sharingReconnect => 'Reconnect';

  @override
  String get sharingRetry => 'Retry';

  @override
  String get sharingCodeTitle => 'Invitation';

  @override
  String get sharingCodeHint =>
      'Then send them the code or the link, to paste under Join. They grant no access by themselves: they only work for someone already invited.';

  @override
  String get sharingCopyCode => 'Copy code';

  @override
  String get sharingCopyLink => 'Copy link';

  @override
  String get sharingCopied => 'Copied to the clipboard.';

  @override
  String get sharingInviteHint =>
      'Access comes from the invitation: enter the email of the Google account the other person uses in the app on their phone.';

  @override
  String get sharingInviteLabel => 'Google email of the person to invite';

  @override
  String get sharingInvite => 'Invite';

  @override
  String get sharingInviteInvalid => 'Enter a valid email address.';

  @override
  String sharingInviteSent(String email) {
    return 'Invitation sent to $email. Now send them the code or the link.';
  }

  @override
  String get sharingInviteLimit =>
      'With this build of the app a Google account different from yours cannot open the pantry, even when invited.';

  @override
  String get sharingMembersTitle => 'People with access';

  @override
  String get sharingMemberRoleOwner => 'Owner';

  @override
  String get sharingMemberUnknown => 'Unknown account';

  @override
  String get sharingRemoveMember => 'Remove access';

  @override
  String sharingRemoveMemberTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get sharingRemoveMemberBody =>
      'This person will stop receiving changes. They keep the copy of the inventory already on their device.';

  @override
  String get sharingMemberFromFolder => 'Access from the Drive folder';

  @override
  String get sharingFolderAccessHint =>
      'Access inherited from the Drive folder that holds the pantry cannot be removed from the app: remove it on drive.google.com, in the sharing settings of the folder. Anyone with access to the folder can also see the backups saved on Drive.';

  @override
  String get sharingRemoveMemberRefused =>
      'Drive refused to remove the access. If it comes from the folder that holds the pantry, remove it on drive.google.com.';

  @override
  String get sharingRemoveMemberFailed =>
      'The access could not be removed. Try again later.';

  @override
  String get sharingLeave => 'Leave';

  @override
  String get sharingLeaveTitle => 'Leave the shared pantry?';

  @override
  String get sharingLeaveBody =>
      'The inventory stays on this device and is no longer synced. If you later join another pantry choosing Merge, these products are added to it.';

  @override
  String get sharingLeft => 'You left the shared pantry.';

  @override
  String get sharingDelete => 'Delete pantry';

  @override
  String get sharingDeleteTitle => 'Delete the shared pantry?';

  @override
  String get sharingDeleteBody =>
      'The shared file is moved to the Drive trash and members stop syncing. The inventory on each device stays.';

  @override
  String get sharingDeleted => 'Shared pantry deleted.';

  @override
  String get sharingCreated => 'Shared pantry created.';

  @override
  String get sharingExistingTitle => 'You already have a shared pantry';

  @override
  String get sharingExistingBody =>
      'This Google account already created a shared pantry. Join it instead of creating another one.';

  @override
  String get sharingFoundTitle => 'Pantry found';

  @override
  String get sharingFoundBody =>
      'This Google account has a shared pantry. Join it, or paste the code of another one.';

  @override
  String sharingFoundCreatedAt(String dateTime) {
    return 'Created on $dateTime';
  }

  @override
  String get sharingFoundUnknownDate => 'Shared pantry';

  @override
  String get sharingUseCode => 'Use a code';

  @override
  String get sharingCodeDialogTitle => 'Join a pantry';

  @override
  String get sharingCodeDialogHint =>
      'It only works if the owner has already invited the Google account you use in this app.';

  @override
  String sharingCodeDialogAccount(String email) {
    return 'Account in use: $email';
  }

  @override
  String get sharingCodeFieldLabel => 'Invitation code or link';

  @override
  String get sharingCodeInvalid =>
      'This is not a pantry code or a Drive file link.';

  @override
  String get sharingContinue => 'Continue';

  @override
  String get sharingChoiceTitle => 'This device already has data';

  @override
  String sharingChoiceCounts(
    int localProducts,
    int localCategories,
    int localLocations,
    int remoteProducts,
    int remoteCategories,
    int remoteLocations,
  ) {
    return 'On this device: $localProducts products, $localCategories categories, $localLocations locations.\nIn the shared pantry: $remoteProducts products, $remoteCategories categories, $remoteLocations locations.';
  }

  @override
  String sharingChoiceModifiedBuiltIns(int count) {
    return 'Built-in items you changed: $count.';
  }

  @override
  String get sharingMerge => 'Merge';

  @override
  String get sharingMergeHint =>
      'Your products, including any left from a previous pantry, become visible to every member.';

  @override
  String get sharingReplace => 'Replace';

  @override
  String get sharingReplaceHint =>
      'The inventory on this device is deleted and replaced by the shared one.';

  @override
  String get sharingReplaceTitle => 'Replace the inventory on this device?';

  @override
  String get sharingReplaceBody =>
      'Products, categories and locations on this device are permanently deleted and replaced by those of the shared pantry. This cannot be undone.';

  @override
  String get sharingReplaceWithBackup => 'Back up and replace';

  @override
  String get sharingReplaceWithoutBackup => 'Replace without backup';

  @override
  String sharingReplaceBackupFailed(String reason) {
    return 'The backup failed, so nothing was replaced. $reason';
  }

  @override
  String get sharingJoined => 'You joined the shared pantry.';

  @override
  String get sharingJoinedUploadPending =>
      'You joined the shared pantry. Your changes will be sent at the next sync.';

  @override
  String get sharingErrorNotAccessible =>
      'The pantry is no longer accessible, or you are not allowed to open it. Your data stays on this device.';

  @override
  String get sharingErrorNotInvited =>
      'Pantry not found, or not accessible with this account. Ask the owner to invite the Google account you use in this app: the code alone is not enough.';

  @override
  String get sharingErrorOtherAccountLimit =>
      'If your Google account is not the one that created it, this build of the app cannot open it even if you were invited.';

  @override
  String get sharingErrorAuthorizationRequired =>
      'Google Drive needs to be reconnected.';

  @override
  String get sharingErrorPayloadTooNew =>
      'The pantry was written by a newer version of the app. Update Open Fridge Manager to keep syncing.';

  @override
  String get sharingErrorInvalidFile =>
      'The file is not a valid shared pantry of this app. Nothing was changed.';

  @override
  String get sharingErrorWrongPantry =>
      'The file now holds a different pantry. Leave and join again.';

  @override
  String get sharingErrorNetwork =>
      'Google Drive could not be reached. Try again later.';

  @override
  String get sharingErrorBusy =>
      'A restore is in progress. Try again when it has finished.';

  @override
  String get sharingErrorUnexpected =>
      'The operation on the shared pantry failed.';

  @override
  String sharingErrorDetails(String details) {
    return 'Technical details: $details';
  }

  @override
  String get sharingCopyDetails => 'Copy details';

  @override
  String get backupRestoreConfirmShared =>
      'You are in a shared pantry: the restore takes this device back, not the pantry. The next sync brings back the newer versions from the pantry, and restored items the pantry has never seen are shared with it.';

  @override
  String taxonomyDeletedName(String name) {
    return '$name (deleted)';
  }

  @override
  String get detailCategoryDeleted =>
      'This category was deleted: choose another one.';

  @override
  String get detailLocationDeleted =>
      'This location was deleted: choose another one.';
}
