import '../entities/entities.dart';

/// Read/write access to the local Open Food Facts cache.
///
/// No sync metadata is involved: this is a rebuildable local cache, entries
/// are hard-inserted, hard-replaced and hard-deleted (see `OffProductCacheDao`).
abstract interface class OffProductCacheRepository {
  /// Returns the cached entry for [barcode], regardless of its age.
  Future<OffCachedProduct?> findByBarcode(String barcode);

  /// Returns the cached entry for [barcode] only if it is still fresh.
  Future<OffCachedProduct?> findFresh(
    String barcode, {
    Duration ttl,
    DateTime? now,
  });

  /// Inserts or replaces the cached entry for [product].fetchedAt defaults to
  /// "now" when [product.fetchedAt] is not meaningfully set by the caller.
  Future<void> upsert(OffCachedProduct product);

  /// Removes the cached entry for [barcode].
  Future<int> deleteByBarcode(String barcode);

  /// Evicts entries fetched before [cutoff].
  Future<int> evictOlderThan(DateTime cutoff);

  /// Empties the cache.
  Future<int> clear();
}
