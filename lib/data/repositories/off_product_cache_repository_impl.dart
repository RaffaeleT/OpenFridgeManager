import '../../domain/entities/entities.dart';
import '../../domain/repositories/off_product_cache_repository.dart';
import '../db/daos/off_product_cache_dao.dart';
import 'mappers.dart';

/// [OffProductCacheRepository] backed by [OffProductCacheDao].
class OffProductCacheRepositoryImpl implements OffProductCacheRepository {
  /// Creates a repository backed by [_dao].
  OffProductCacheRepositoryImpl(this._dao);

  final OffProductCacheDao _dao;

  @override
  Future<OffCachedProduct?> findByBarcode(String barcode) async {
    final row = await _dao.findByBarcode(barcode);
    return row == null ? null : offCachedProductFromRow(row);
  }

  @override
  Future<OffCachedProduct?> findFresh(
    String barcode, {
    Duration ttl = OffProductCacheDao.defaultTtl,
    DateTime? now,
  }) async {
    final row = await _dao.findFresh(barcode, ttl: ttl, now: now);
    return row == null ? null : offCachedProductFromRow(row);
  }

  @override
  Future<void> upsert(OffCachedProduct product) =>
      _dao.upsert(offCachedProductToCompanion(product));

  @override
  Future<int> deleteByBarcode(String barcode) => _dao.deleteByBarcode(barcode);

  @override
  Future<int> evictOlderThan(DateTime cutoff) => _dao.evictOlderThan(cutoff);

  @override
  Future<int> clear() => _dao.clear();
}
