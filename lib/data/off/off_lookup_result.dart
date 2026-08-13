import '../../domain/entities/entities.dart';

/// Successful outcome of [OffLookupService.lookup].
///
/// Carries [isStale] so T7's scan UI can distinguish "fresh data, safe to
/// prefill silently" from "this is what we last knew, the network was
/// unreachable to confirm it is still accurate" without re-deriving it from
/// [product.fetchedAt] and a TTL constant of its own.
class OffLookupResult {
  /// Creates a lookup result.
  const OffLookupResult({required this.product, required this.isStale});

  /// The resolved (and now cached) product.
  final OffCachedProduct product;

  /// Whether [product] was served from an expired cache entry because the
  /// network was unavailable (or the API call itself failed) at lookup time.
  final bool isStale;
}
