import 'package:drift/drift.dart';

import '../app_database.dart';
import '../sync_write.dart';
import '../tables/categories.dart';
import '../tables/product_items.dart';

part 'categories_dao.g.dart';

/// Data access for product categories.
@DriftAccessor(tables: [Categories, ProductItems])
class CategoriesDao extends DatabaseAccessor<AppDatabase>
    with _$CategoriesDaoMixin {
  /// Creates the DAO for [db].
  CategoriesDao(super.db);

  /// Returns the active categories, ordered for display.
  Future<List<Category>> getAll() =>
      (select(categories)
            ..where((t) => t.deletedAt.isNull())
            ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
          .get();

  /// Watches the active categories, ordered for display.
  Stream<List<Category>> watchAll() =>
      (select(categories)
            ..where((t) => t.deletedAt.isNull())
            ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
          .watch();

  /// Returns every row, tombstones included. For the sync layer only.
  Future<List<Category>> getAllIncludingDeleted() => select(categories).get();

  /// Watches every row, tombstones included, ordered for display.
  ///
  /// For **lookups by id** only, never to offer a choice: a live product may
  /// reference a deleted row after a sync (ADR-11, D3, "cancella categoria
  /// contro aggiungi prodotto"), and the UI shows it under its last name,
  /// marked as deleted, instead of hiding the product.
  Stream<List<Category>> watchAllIncludingDeleted() => (select(
    categories,
  )..orderBy([(t) => OrderingTerm.asc(t.sortOrder)])).watch();

  /// Returns the active category with [id], if any.
  Future<Category?> findById(String id) =>
      (select(categories)
            ..where((t) => t.id.equals(id) & t.deletedAt.isNull())
            ..limit(1))
          .getSingleOrNull();

  /// Returns the active category mapped to the Open Food Facts [offTag].
  ///
  /// Used to resolve a scanned product's OFF category onto a local one. Returns
  /// the lowest-sorted match if several categories share the tag, so the result
  /// is deterministic even though the column is not unique.
  Future<Category?> findByOffTag(String offTag) =>
      (select(categories)
            ..where((t) => t.offTag.equals(offTag) & t.deletedAt.isNull())
            ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)])
            ..limit(1))
          .getSingleOrNull();

  /// Inserts a user-created category.
  ///
  /// The sync metadata are stamped by `insertSyncRow`; any value [category]
  /// carries for them is ignored.
  Future<void> insertCategory(
    CategoriesCompanion category, {
    required String deviceId,
    DateTime? now,
  }) {
    return insertSyncRow(
      this,
      table: categories,
      row: category,
      deviceId: deviceId,
      now: now,
    );
  }

  /// Applies [changes] to the category [id], stamping the sync metadata.
  Future<bool> updateCategory(
    String id,
    CategoriesCompanion changes, {
    required String deviceId,
    DateTime? now,
  }) {
    return transaction(() async {
      if (userColumnsOf(changes).isNotEmpty) {
        final affected =
            await (update(categories)..where((t) => t.id.equals(id))).write(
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
        table: categories,
        rowId: id,
        deviceId: deviceId,
        now: now,
      );
      return stamped > 0;
    });
  }

  /// Soft deletes a category. Built-in categories are never deleted.
  Future<bool> softDelete(
    String id, {
    required String deviceId,
    DateTime? now,
  }) async {
    final existing = await findById(id);
    if (existing == null || existing.isBuiltIn) {
      return false;
    }
    final affected = await softDeleteRow(
      this,
      table: categories,
      rowId: id,
      deviceId: deviceId,
      now: now,
    );
    return affected > 0;
  }

  /// Counts the non-deleted products belonging to [categoryId].
  Future<int> countProductsIn(String categoryId) async {
    final count = countAll();
    final query = selectOnly(db.productItems)
      ..addColumns([count])
      ..where(
        db.productItems.categoryId.equals(categoryId) &
            db.productItems.deletedAt.isNull(),
      );
    final row = await query.getSingle();
    return row.read(count) ?? 0;
  }
}
