import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/off_product_cache.dart';

part 'off_product_cache_dao.g.dart';

/// Data access for the Open Food Facts product cache.
///
/// No sync metadata is involved: this table is a rebuildable local cache, so
/// entries are hard-inserted, hard-replaced and hard-deleted.
@DriftAccessor(tables: [OffProductCache])
class OffProductCacheDao extends DatabaseAccessor<AppDatabase>
    with _$OffProductCacheDaoMixin {
  /// Creates the DAO for [db].
  OffProductCacheDao(super.db);

  /// How long a cached entry is considered usable.
  static const Duration defaultTtl = Duration(days: 30);

  /// Returns the cached entry for [barcode], regardless of its age.
  Future<OffProductCacheData?> findByBarcode(String barcode) =>
      (select(offProductCache)
            ..where((t) => t.barcode.equals(barcode))
            ..limit(1))
          .getSingleOrNull();

  /// Returns the cached entry for [barcode] only if it is still fresh.
  ///
  /// Staleness is evaluated in Dart against [ttl] rather than baked into SQL so
  /// that the caller can widen the TTL when offline: a stale name is far better
  /// than no name at all when the OFF API is unreachable.
  Future<OffProductCacheData?> findFresh(
    String barcode, {
    Duration ttl = defaultTtl,
    DateTime? now,
  }) async {
    final entry = await findByBarcode(barcode);
    if (entry == null) {
      return null;
    }
    final age = (now ?? DateTime.now()).difference(entry.fetchedAt);
    return age <= ttl ? entry : null;
  }

  /// Inserts or replaces the cached entry for a barcode.
  Future<void> upsert(OffProductCacheCompanion entry, {DateTime? now}) {
    return into(offProductCache).insertOnConflictUpdate(
      entry.copyWith(
        fetchedAt: entry.fetchedAt.present
            ? entry.fetchedAt
            : Value(now ?? DateTime.now()),
      ),
    );
  }

  /// Removes the cached entry for [barcode].
  Future<int> deleteByBarcode(String barcode) =>
      (delete(offProductCache)..where((t) => t.barcode.equals(barcode))).go();

  /// Evicts entries fetched before [cutoff], returning how many were removed.
  Future<int> evictOlderThan(DateTime cutoff) => (delete(
    offProductCache,
  )..where((t) => t.fetchedAt.isSmallerThanValue(cutoff))).go();

  /// Empties the cache.
  Future<int> clear() => delete(offProductCache).go();
}
