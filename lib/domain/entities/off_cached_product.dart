/// A product resolved through Open Food Facts and cached locally, keyed by
/// barcode.
///
/// Free of any Drift dependency, like every other domain entity. Unlike
/// [ProductItem] this is not user-owned inventory data: it is a rebuildable
/// cache entry, so it carries no sync metadata (see `off_product_cache.dart`).
class OffCachedProduct {
  /// Creates a cached OFF product.
  const OffCachedProduct({
    required this.barcode,
    required this.name,
    required this.fetchedAt,
    this.brand,
    this.offCategoryTag,
    this.quantity,
    this.imageUrl,
    this.rawJson,
  });

  /// EAN/UPC barcode, the natural key of the OFF catalog.
  final String barcode;

  /// Product name as reported by OFF.
  final String name;

  /// Brand as reported by OFF.
  final String? brand;

  /// Canonical OFF category tag, e.g. `en:dairies`.
  final String? offCategoryTag;

  /// Quantity string as reported by OFF (e.g. `500 g`).
  final String? quantity;

  /// Remote URL of the product image.
  final String? imageUrl;

  /// Raw JSON payload, kept so that new fields can be read later without
  /// re-fetching every cached product.
  final String? rawJson;

  /// When this entry was fetched.
  final DateTime fetchedAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OffCachedProduct &&
          other.barcode == barcode &&
          other.name == name &&
          other.brand == brand &&
          other.offCategoryTag == offCategoryTag &&
          other.quantity == quantity &&
          other.imageUrl == imageUrl &&
          other.rawJson == rawJson &&
          other.fetchedAt == fetchedAt);

  @override
  int get hashCode => Object.hash(
    barcode,
    name,
    brand,
    offCategoryTag,
    quantity,
    imageUrl,
    rawJson,
    fetchedAt,
  );

  @override
  String toString() => 'OffCachedProduct(barcode: $barcode, name: $name)';
}
