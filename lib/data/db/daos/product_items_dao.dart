import 'package:drift/drift.dart';

import '../app_database.dart';
import '../sync_write.dart';
import '../tables/product_items.dart';

part 'product_items_dao.g.dart';

/// Data access for the inventory.
///
/// # Soft delete
///
/// Every read exposed here filters out tombstones (`deleted_at IS NULL`). The
/// filter lives in the DAO, not in the callers, precisely so that no future
/// screen can forget it and start showing deleted products. The only way to see
/// tombstones is [getAllIncludingDeleted] / [watchAllIncludingDeleted], whose
/// names make the intent explicit; they exist for the sync layer, which *must*
/// see deletions in order to propagate them.
///
/// # Sync metadata
///
/// Callers never set `updatedAt`, `syncVersion` or `sourceDeviceId`: those are
/// stamped centrally by the mutation methods. Leaving it to the caller would
/// guarantee that some code path eventually forgets, producing a record that
/// silently loses the next sync merge.
@DriftAccessor(tables: [ProductItems])
class ProductItemsDao extends DatabaseAccessor<AppDatabase>
    with _$ProductItemsDaoMixin {
  /// Creates the DAO for [db].
  ProductItemsDao(super.db);

  /// Returns every product currently in the inventory.
  Future<List<ProductItem>> getAll() =>
      (select(productItems)..where((t) => t.deletedAt.isNull())).get();

  /// Watches every product currently in the inventory.
  Stream<List<ProductItem>> watchAll() =>
      (select(productItems)..where((t) => t.deletedAt.isNull())).watch();

  /// Returns every row, tombstones included. For the sync layer only.
  Future<List<ProductItem>> getAllIncludingDeleted() =>
      select(productItems).get();

  /// Watches every row, tombstones included. For the sync layer only.
  Stream<List<ProductItem>> watchAllIncludingDeleted() =>
      select(productItems).watch();

  /// Returns the product with [id], or `null` if it does not exist or has been
  /// soft deleted.
  Future<ProductItem?> findById(String id) =>
      (select(productItems)
            ..where((t) => t.id.equals(id) & t.deletedAt.isNull())
            ..limit(1))
          .getSingleOrNull();

  /// Watches the product with [id].
  Stream<ProductItem?> watchById(String id) =>
      (select(productItems)
            ..where((t) => t.id.equals(id) & t.deletedAt.isNull())
            ..limit(1))
          .watchSingleOrNull();

  /// Returns the non-deleted products carrying [barcode].
  Future<List<ProductItem>> findByBarcode(String barcode) => (select(
    productItems,
  )..where((t) => t.barcode.equals(barcode) & t.deletedAt.isNull())).get();

  /// Returns the non-deleted products stored in [locationId].
  Future<List<ProductItem>> findByLocation(String locationId) =>
      (select(productItems)..where(
            (t) => t.locationId.equals(locationId) & t.deletedAt.isNull(),
          ))
          .get();

  /// Returns the non-deleted products belonging to [categoryId].
  Future<List<ProductItem>> findByCategory(String categoryId) =>
      (select(productItems)..where(
            (t) => t.categoryId.equals(categoryId) & t.deletedAt.isNull(),
          ))
          .get();

  /// Inserts [item], stamping the sync metadata.
  ///
  /// [deviceId] identifies this installation and is recorded as the origin of
  /// the write. `addedAt` defaults to the insertion time when not supplied.
  Future<void> insertItem(
    ProductItemsCompanion item, {
    required String deviceId,
    DateTime? now,
  }) {
    final timestamp = now ?? DateTime.now();
    return into(productItems).insert(
      item.copyWith(
        updatedAt: Value(timestamp),
        addedAt: item.addedAt.present ? item.addedAt : Value(timestamp),
        syncVersion: const Value(1),
        sourceDeviceId: Value(deviceId),
        deletedAt: const Value(null),
      ),
    );
  }

  /// Applies [changes] to the product with [id].
  ///
  /// Returns `true` when a row was actually updated. Any sync metadata present
  /// in [changes] is ignored and replaced by a centrally generated stamp.
  ///
  /// The data write and the metadata stamp share one transaction so a row can
  /// never end up with new content but a stale `syncVersion`.
  Future<bool> updateItem(
    String id,
    ProductItemsCompanion changes, {
    required String deviceId,
    DateTime? now,
  }) {
    return transaction(() async {
      if (userColumnsOf(changes).isNotEmpty) {
        final affected =
            await (update(productItems)..where((t) => t.id.equals(id))).write(
              changes.copyWith(
                updatedAt: const Value.absent(),
                syncVersion: const Value.absent(),
                sourceDeviceId: const Value.absent(),
              ),
            );
        if (affected == 0) {
          return false;
        }
      }

      final stamped = await stampSyncMetadata(
        this,
        tableName: productItems.actualTableName,
        table: productItems,
        rowId: id,
        deviceId: deviceId,
        now: now,
      );
      return stamped > 0;
    });
  }

  /// Soft deletes the product with [id] by setting its tombstone.
  ///
  /// Returns `true` when a row was affected. The statement additionally
  /// requires `deleted_at IS NULL`, which makes a double tap on the delete
  /// button idempotent instead of refreshing the tombstone timestamp.
  Future<bool> softDelete(
    String id, {
    required String deviceId,
    DateTime? now,
  }) async {
    final affected = await softDeleteRow(
      this,
      tableName: productItems.actualTableName,
      table: productItems,
      rowId: id,
      deviceId: deviceId,
      now: now,
    );
    return affected > 0;
  }

  /// Restores a soft deleted product.
  Future<bool> restore(
    String id, {
    required String deviceId,
    DateTime? now,
  }) async {
    final affected = await restoreRow(
      this,
      tableName: productItems.actualTableName,
      table: productItems,
      rowId: id,
      deviceId: deviceId,
      now: now,
    );
    return affected > 0;
  }

  /// Permanently removes tombstones older than [cutoff].
  ///
  /// Only safe once the deletions have been propagated to every peer, which is
  /// why it is kept separate from [softDelete] and never called implicitly.
  Future<int> purgeDeletedBefore(DateTime cutoff) =>
      (delete(productItems)..where(
            (t) =>
                t.deletedAt.isNotNull() &
                t.deletedAt.isSmallerThanValue(cutoff),
          ))
          .go();
}
