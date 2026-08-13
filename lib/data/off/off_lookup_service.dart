import '../../core/result.dart';
import '../../domain/entities/entities.dart';
import '../../domain/repositories/off_product_cache_repository.dart';
import 'off_client.dart';
import 'off_failure_reason.dart';
import 'off_lookup_result.dart';
import 'off_product.dart';
import 'off_product_mapper.dart';

/// Resolves a barcode to a product, combining the local cache with Open Food
/// Facts.
///
/// # Cache-then-network strategy
///
/// 1. A fresh cache hit (age <= [ttl]) is returned immediately, no network
///    call is made.
/// 2. Otherwise [OffClient.getProduct] is called:
///    - on success, the result is mapped and upserted into the cache (with a
///      fresh `fetchedAt`) and returned as non-stale.
///    - on [OffFailureReason.offline] or [OffFailureReason.timeout], a stale
///      (or missing) cache entry is used as a fallback rather than
///      surfacing the failure: the plan requires that scanning an
///      already-cached product still works in airplane mode. The returned
///      [OffLookupResult.isStale] is `true` in that case, so T7's UI can
///      show "may be outdated" instead of silently trusting old data.
///    - any other failure (not found, server error, parsing) is returned to
///      the caller as-is: there is nothing useful a stale cache entry could
///      add for a barcode that plainly does not exist, or a server that is
///      misbehaving.
class OffLookupService {
  /// Creates a lookup service backed by [_client], [_cache] and [_mapper].
  const OffLookupService(
    this._client,
    this._cache, {
    this._mapper = const OffProductMapper(),
    this.ttl = defaultTtl,
  });

  final OffClient _client;
  final OffProductCacheRepository _cache;
  final OffProductMapper _mapper;

  /// How long a cached entry is considered fresh enough to skip the network.
  ///
  /// 30 days: Open Food Facts product data (name, brand, category) rarely
  /// changes, and this app's scan flow is about recognizing a barcode the
  /// user already bought before, not about tracking live catalog edits. This
  /// matches `OffProductCacheDao.defaultTtl` so cache and lookup agree on
  /// what "fresh" means.
  static const Duration defaultTtl = Duration(days: 30);

  /// Resolves [barcode], preferring a fresh cache hit over a network call,
  /// and falling back to a stale cache entry when offline/timed out.
  Future<Result<OffLookupResult>> lookup(
    String barcode, {
    DateTime? now,
  }) async {
    final fresh = await _cache.findFresh(barcode, ttl: ttl, now: now);
    if (fresh != null) {
      return Result.success(OffLookupResult(product: fresh, isStale: false));
    }

    final apiResult = await _client.getProduct(barcode);
    return switch (apiResult) {
      Success<OffProduct>(:final value) => await _cacheAndReturn(
        value,
        now: now,
      ),
      FailureResult<OffProduct>(:final failure) => await _fallbackOrFail(
        barcode,
        failure,
      ),
    };
  }

  Future<Result<OffLookupResult>> _cacheAndReturn(
    OffProduct product, {
    DateTime? now,
  }) async {
    final cached = OffCachedProduct(
      barcode: product.barcode,
      name: product.name,
      brand: product.brand,
      offCategoryTag: _mapper.resolveOffTag(product.categoriesTags),
      quantity: product.quantity,
      imageUrl: product.imageUrl,
      rawJson: product.rawJson,
      fetchedAt: now ?? DateTime.now(),
    );
    await _cache.upsert(cached);
    return Result.success(OffLookupResult(product: cached, isStale: false));
  }

  Future<Result<OffLookupResult>> _fallbackOrFail(
    String barcode,
    Failure failure,
  ) async {
    final canFallBackToStale =
        failure.cause == OffFailureReason.offline ||
        failure.cause == OffFailureReason.timeout;
    if (canFallBackToStale) {
      final stale = await _cache.findByBarcode(barcode);
      if (stale != null) {
        return Result.success(OffLookupResult(product: stale, isStale: true));
      }
    }
    return Result.failure(failure);
  }

  /// How long a cached entry is considered fresh enough to skip the network.
  final Duration ttl;
}
