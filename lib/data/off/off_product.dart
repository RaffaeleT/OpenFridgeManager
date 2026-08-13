/// The subset of an Open Food Facts product record this app cares about.
///
/// Free of any dependency on the `openfoodfacts` package types, so that
/// [OffProductMapper] and the cache layer can be tested without importing
/// the client library.
class OffProduct {
  /// Creates a product resolved from Open Food Facts.
  const OffProduct({
    required this.barcode,
    required this.name,
    this.brand,
    this.categoriesTags = const [],
    this.quantity,
    this.imageUrl,
    this.rawJson,
  });

  /// EAN/UPC barcode, the natural key of the OFF catalog.
  final String barcode;

  /// Product name, preferring the localized (EN/IT) field when available.
  final String name;

  /// Brand as reported by OFF.
  final String? brand;

  /// Hierarchical, multi-language category tags, e.g.
  /// `["en:dairies", "en:fermented-foods", "en:yogurts"]`.
  ///
  /// General-to-specific order and mixed languages are not guaranteed by OFF;
  /// see [OffProductMapper] for how this app resolves them to a local
  /// category.
  final List<String> categoriesTags;

  /// Quantity string as reported by OFF (e.g. `500 g`).
  final String? quantity;

  /// Remote URL of the product image.
  final String? imageUrl;

  /// Raw JSON payload, kept so new fields can be read later without a
  /// re-fetch.
  final String? rawJson;
}
