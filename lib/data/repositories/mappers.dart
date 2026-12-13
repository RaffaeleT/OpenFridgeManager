/// Maps Drift row classes onto domain entities and vice versa.
///
/// Kept in one file, separate from the repositories, so the row-to-entity
/// shape is defined exactly once and repositories stay focused on
/// orchestrating DAO calls.
library;

import 'package:drift/drift.dart' show Value;

import '../db/app_database.dart' as drift;
import '../db/tables/app_settings.dart' show AppSettings;
import '../../domain/entities/entities.dart' as domain;

/// Maps a Drift [drift.ProductItem] row onto a [domain.ProductItem].
domain.ProductItem productItemFromRow(drift.ProductItem row) {
  return domain.ProductItem(
    id: row.id,
    name: row.name,
    brand: row.brand,
    barcode: row.barcode,
    categoryId: row.categoryId,
    locationId: row.locationId,
    quantity: row.quantity,
    unit: row.unit,
    expiryDate: row.expiryDate,
    addedAt: row.addedAt,
    imagePath: row.imagePath,
    notes: row.notes,
    updatedAt: row.updatedAt,
    deletedAt: row.deletedAt,
    syncVersion: row.syncVersion,
    sourceDeviceId: row.sourceDeviceId,
  );
}

/// Maps a Drift [drift.Location] row onto a [domain.StorageLocation].
domain.StorageLocation locationFromRow(drift.Location row) {
  return domain.StorageLocation(
    id: row.id,
    name: row.name,
    colorKey: row.colorKey,
    isBuiltIn: row.isBuiltIn,
    sortOrder: row.sortOrder,
    updatedAt: row.updatedAt,
    deletedAt: row.deletedAt,
    syncVersion: row.syncVersion,
    sourceDeviceId: row.sourceDeviceId,
  );
}

/// Maps a Drift [drift.Category] row onto a [domain.ProductCategory].
domain.ProductCategory categoryFromRow(drift.Category row) {
  return domain.ProductCategory(
    id: row.id,
    name: row.name,
    offTag: row.offTag,
    defaultLocationId: row.defaultLocationId,
    isBuiltIn: row.isBuiltIn,
    sortOrder: row.sortOrder,
    updatedAt: row.updatedAt,
    deletedAt: row.deletedAt,
    syncVersion: row.syncVersion,
    sourceDeviceId: row.sourceDeviceId,
  );
}

/// Maps a Drift [drift.StatusRule] row onto a [domain.StatusRule].
domain.StatusRule statusRuleFromRow(drift.StatusRule row) {
  return domain.StatusRule(
    id: row.id,
    statusKey: row.statusKey,
    name: row.name,
    thresholdDays: row.thresholdDays,
    isBuiltIn: row.isBuiltIn,
    sortOrder: row.sortOrder,
    updatedAt: row.updatedAt,
    deletedAt: row.deletedAt,
    syncVersion: row.syncVersion,
    sourceDeviceId: row.sourceDeviceId,
  );
}

/// Maps a Drift [drift.OffProductCacheData] row onto a
/// [domain.OffCachedProduct].
domain.OffCachedProduct offCachedProductFromRow(drift.OffProductCacheData row) {
  return domain.OffCachedProduct(
    barcode: row.barcode,
    name: row.name,
    brand: row.brand,
    offCategoryTag: row.offCategoryTag,
    quantity: row.quantity,
    imageUrl: row.imageUrl,
    rawJson: row.rawJson,
    fetchedAt: row.fetchedAt,
  );
}

/// Maps a [domain.OffCachedProduct] onto a Drift insert/upsert companion.
drift.OffProductCacheCompanion offCachedProductToCompanion(
  domain.OffCachedProduct product,
) {
  return drift.OffProductCacheCompanion.insert(
    barcode: product.barcode,
    name: product.name,
    brand: Value(product.brand),
    offCategoryTag: Value(product.offCategoryTag),
    quantity: Value(product.quantity),
    imageUrl: Value(product.imageUrl),
    rawJson: Value(product.rawJson),
    fetchedAt: product.fetchedAt,
  );
}

/// Maps a Drift [drift.AppSetting] row onto a [domain.AppSettings].
domain.AppSettings appSettingsFromRow(drift.AppSetting row) {
  return domain.AppSettings(
    expiringThresholdDays: row.expiringThresholdDays,
    backupDestination: backupDestinationFromRow(row),
    retainedSnapshots: row.retainedSnapshots,
    autoBackup: row.autoBackup,
    lastBackupAt: row.lastBackupAt,
    contributeToOff: row.contributeToOff,
    deviceId: row.deviceId,
  );
}

/// Builds the typed backup destination of [row], or `null` when none is
/// configured.
///
/// A kind without its handle (`'saf'` with no URI, `'drive'` with no folder id)
/// or an unknown kind maps to `null` rather than to a destination that cannot
/// work: `AppSettingsDao.setBackupDestination` never writes such a row, so it
/// can only come from a bug or a hand-edited database, and "not configured"
/// is the state Settings can recover from.
domain.BackupDestination? backupDestinationFromRow(drift.AppSetting row) {
  switch (row.backupDestination) {
    case AppSettings.destinationSaf:
      final uri = row.backupFolderUri;
      return uri == null
          ? null
          : domain.SafBackupDestination(
              folderUri: uri,
              folderName: row.backupFolderName,
            );
    case AppSettings.destinationDrive:
      final folderId = row.driveBackupFolderId;
      return folderId == null
          ? null
          : domain.DriveBackupDestination(
              folderId: folderId,
              accountEmail: row.googleAccountEmail,
            );
    default:
      return null;
  }
}
