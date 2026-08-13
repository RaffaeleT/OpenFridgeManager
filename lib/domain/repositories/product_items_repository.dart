import '../entities/entities.dart';

/// Sentinel used by [ProductItemChanges] to tell "field not provided" apart
/// from "field explicitly cleared to null", mirroring the pattern already used
/// by the domain entities' `copyWith`.
const Object unsetField = Object();

/// Data needed to create a new [ProductItem].
///
/// Grouped into its own type instead of a long parameter list on
/// [ProductItemsRepository.add], and to keep the mutation surface explicit
/// about which fields a caller may set on creation.
class NewProductItem {
  /// Creates the data for a new product item.
  const NewProductItem({
    required this.name,
    required this.categoryId,
    required this.locationId,
    this.brand,
    this.barcode,
    this.quantity = 1,
    this.unit = 'pcs',
    this.expiryDate,
    this.addedAt,
    this.imagePath,
    this.notes,
  });

  /// Product name.
  final String name;

  /// Brand, when known.
  final String? brand;

  /// EAN/UPC barcode, when known.
  final String? barcode;

  /// Id of the owning category.
  final String categoryId;

  /// Id of the storage location.
  final String locationId;

  /// How many units are stored.
  final double quantity;

  /// Unit of [quantity].
  final String unit;

  /// Expiry date, if known.
  final DateTime? expiryDate;

  /// When the item was added; defaults to "now" when omitted.
  final DateTime? addedAt;

  /// Local path of the product photo, if any.
  final String? imagePath;

  /// Free-form user notes.
  final String? notes;
}

/// A partial change set applied to an existing [ProductItem].
///
/// Every nullable field defaults to [unsetField], the same sentinel pattern
/// used by the domain entities' `copyWith`, so that a caller can pass an
/// explicit `null` to *clear* a field (e.g. remove a wrongly scanned expiry
/// date) while omitting a parameter leaves it untouched.
class ProductItemChanges {
  /// Creates a change set. Every parameter defaults to "not present" (leave
  /// unchanged).
  const ProductItemChanges({
    this.name,
    this.brand = unsetField,
    this.barcode = unsetField,
    this.categoryId,
    this.locationId,
    this.quantity,
    this.unit,
    this.expiryDate = unsetField,
    this.imagePath = unsetField,
    this.notes = unsetField,
  });

  /// New product name, if changed.
  final String? name;

  /// New brand; pass an explicit `null` to clear it.
  final Object? brand;

  /// New barcode; pass an explicit `null` to clear it.
  final Object? barcode;

  /// New category id, if changed.
  final String? categoryId;

  /// New location id, if changed.
  final String? locationId;

  /// New quantity, if changed.
  final double? quantity;

  /// New unit, if changed.
  final String? unit;

  /// New expiry date; pass an explicit `null` to clear it.
  final Object? expiryDate;

  /// New image path; pass an explicit `null` to clear it.
  final Object? imagePath;

  /// New notes; pass an explicit `null` to clear it.
  final Object? notes;

  /// Whether this change set carries no changes at all.
  bool get isEmpty =>
      name == null &&
      identical(brand, unsetField) &&
      identical(barcode, unsetField) &&
      categoryId == null &&
      locationId == null &&
      quantity == null &&
      unit == null &&
      identical(expiryDate, unsetField) &&
      identical(imagePath, unsetField) &&
      identical(notes, unsetField);
}

/// Read/write access to the inventory of [ProductItem]s.
///
/// Implementations map Drift rows onto domain entities and never leak Drift
/// types across this boundary. Every read excludes soft-deleted items unless
/// stated otherwise.
abstract interface class ProductItemsRepository {
  /// Returns every product currently in the inventory.
  Future<List<ProductItem>> getAll();

  /// Watches every product currently in the inventory.
  Stream<List<ProductItem>> watchAll();

  /// Returns the product with [id], or `null` if it does not exist or has
  /// been soft deleted.
  Future<ProductItem?> findById(String id);

  /// Watches the product with [id].
  Stream<ProductItem?> watchById(String id);

  /// Returns the non-deleted products carrying [barcode].
  Future<List<ProductItem>> findByBarcode(String barcode);

  /// Returns the non-deleted products stored in [locationId].
  Future<List<ProductItem>> findByLocation(String locationId);

  /// Returns the non-deleted products belonging to [categoryId].
  Future<List<ProductItem>> findByCategory(String categoryId);
}
