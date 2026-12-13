import 'package:drift/drift.dart';

import '../app_database.dart';
import '../sync_write.dart';
import '../tables/locations.dart';
import '../tables/product_items.dart';

part 'locations_dao.g.dart';

/// Data access for storage locations.
///
/// Reads exclude soft deleted rows unless the method name says otherwise; see
/// [ProductItemsDao] for the rationale.
@DriftAccessor(tables: [Locations, ProductItems])
class LocationsDao extends DatabaseAccessor<AppDatabase>
    with _$LocationsDaoMixin {
  /// Creates the DAO for [db].
  LocationsDao(super.db);

  /// Returns the active locations, ordered for display.
  Future<List<Location>> getAll() =>
      (select(locations)
            ..where((t) => t.deletedAt.isNull())
            ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
          .get();

  /// Watches the active locations, ordered for display.
  Stream<List<Location>> watchAll() =>
      (select(locations)
            ..where((t) => t.deletedAt.isNull())
            ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
          .watch();

  /// Returns every row, tombstones included. For the sync layer only.
  Future<List<Location>> getAllIncludingDeleted() => select(locations).get();

  /// Watches every row, tombstones included, ordered for display.
  ///
  /// For **lookups by id** only, never to offer a choice: a live product may
  /// reference a deleted row after a sync (ADR-11, D3, "cancella categoria
  /// contro aggiungi prodotto"), and the UI shows it under its last name,
  /// marked as deleted, instead of hiding the product.
  Stream<List<Location>> watchAllIncludingDeleted() => (select(
    locations,
  )..orderBy([(t) => OrderingTerm.asc(t.sortOrder)])).watch();

  /// Returns the active location with [id], if any.
  Future<Location?> findById(String id) =>
      (select(locations)
            ..where((t) => t.id.equals(id) & t.deletedAt.isNull())
            ..limit(1))
          .getSingleOrNull();

  /// Inserts a user-created location.
  ///
  /// The sync metadata are stamped by `insertSyncRow`; any value [location]
  /// carries for them is ignored.
  Future<void> insertLocation(
    LocationsCompanion location, {
    required String deviceId,
    DateTime? now,
  }) {
    return insertSyncRow(
      this,
      table: locations,
      row: location,
      deviceId: deviceId,
      now: now,
    );
  }

  /// Applies [changes] to the location [id], stamping the sync metadata.
  Future<bool> updateLocation(
    String id,
    LocationsCompanion changes, {
    required String deviceId,
    DateTime? now,
  }) {
    return transaction(() async {
      if (userColumnsOf(changes).isNotEmpty) {
        final affected =
            await (update(locations)..where((t) => t.id.equals(id))).write(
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
        table: locations,
        rowId: id,
        deviceId: deviceId,
        now: now,
      );
      return stamped > 0;
    });
  }

  /// Soft deletes a location.
  ///
  /// Built-in locations are never deleted: products may reference them, and a
  /// deleted-but-referenced taxonomy row would leave those products pointing at
  /// something the UI refuses to show. Returns `false` for a built-in row
  /// instead of throwing, so that a UI that wrongly offers the action degrades
  /// into a no-op rather than a crash.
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
      table: locations,
      rowId: id,
      deviceId: deviceId,
      now: now,
    );
    return affected > 0;
  }

  /// Counts the non-deleted products stored in [locationId].
  ///
  /// Callers use this before offering deletion, so the user can be warned that
  /// a location is still in use.
  Future<int> countProductsIn(String locationId) async {
    final count = countAll();
    final query = selectOnly(db.productItems)
      ..addColumns([count])
      ..where(
        db.productItems.locationId.equals(locationId) &
            db.productItems.deletedAt.isNull(),
      );
    final row = await query.getSingle();
    return row.read(count) ?? 0;
  }
}
