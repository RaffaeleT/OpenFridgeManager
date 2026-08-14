/// The subset of a [ProductItem] this app is willing to publish to Open Food
/// Facts.
///
/// Deliberately narrow: Open Food Facts is a **public** database, and
/// anything sent here is published under the contributing account, visible
/// to anyone, indefinitely. Only catalog-level product attributes are
/// included; anything that describes *this user's pantry* (notes, storage
/// location, personal expiry date, photo path) is intentionally left out and
/// must never be added here without re-reading the privacy note in
/// `OffContributionService`.
class OffContributionPayload {
  /// Creates a contribution payload for a single product.
  const OffContributionPayload({
    required this.barcode,
    required this.name,
    this.brand,
    this.quantity,
    this.offCategoryTag,
  });

  /// EAN/UPC barcode. Mandatory: OFF identifies products by barcode, and a
  /// product without one cannot be contributed (see
  /// [OffContributionService.enqueueForProduct]).
  final String barcode;

  /// Product name.
  final String name;

  /// Brand, when known.
  final String? brand;

  /// Quantity string (e.g. `500 g`), when known.
  final String? quantity;

  /// Canonical OFF category tag (e.g. `en:dairies`), when known. Resolved
  /// from this app's built-in category via [OffProductMapper]'s reverse
  /// lookup, not a free-text category name, so it stays a valid OFF tag.
  final String? offCategoryTag;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OffContributionPayload &&
          other.barcode == barcode &&
          other.name == name &&
          other.brand == brand &&
          other.quantity == quantity &&
          other.offCategoryTag == offCategoryTag);

  @override
  int get hashCode =>
      Object.hash(barcode, name, brand, quantity, offCategoryTag);

  @override
  String toString() => 'OffContributionPayload(barcode: $barcode)';
}
