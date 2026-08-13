/// Sentinel used by `copyWith` to tell "argument not provided" apart from
/// "explicitly set to null".
///
/// Without it, `item.copyWith(expiryDate: null)` would be indistinguishable
/// from `item.copyWith()` and it would be impossible to *clear* a nullable
/// field — a real use case here (removing a wrongly scanned expiry date).
const Object _unset = Object();

/// A single product tracked in the inventory.
///
/// Immutable and free of any Drift dependency: the data layer maps Drift rows
/// onto this type, so the domain and the UI never see generated database
/// classes.
///
/// Note that there is no `status` field: the status is derived from
/// [expiryDate] and the active status rules.
class ProductItem {
  /// Creates a product item.
  const ProductItem({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.locationId,
    required this.quantity,
    required this.unit,
    required this.addedAt,
    required this.updatedAt,
    required this.syncVersion,
    required this.sourceDeviceId,
    this.brand,
    this.barcode,
    this.expiryDate,
    this.imagePath,
    this.notes,
    this.deletedAt,
  });

  /// Stable uuid of this item.
  final String id;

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

  /// Expiry date, if the product carries one.
  final DateTime? expiryDate;

  /// When the item was added to the inventory.
  final DateTime addedAt;

  /// Local path of the product photo, if any.
  final String? imagePath;

  /// Free-form user notes.
  final String? notes;

  /// Timestamp of the last local mutation.
  final DateTime updatedAt;

  /// Soft delete tombstone; non-null means deleted.
  final DateTime? deletedAt;

  /// Per-record monotonic sync counter.
  final int syncVersion;

  /// Device that performed the last mutation.
  final String sourceDeviceId;

  /// Whether this item has been soft deleted.
  bool get isDeleted => deletedAt != null;

  /// Returns a copy of this item with the given fields replaced.
  ///
  /// Nullable fields accept an explicit `null` to clear them.
  ProductItem copyWith({
    String? id,
    String? name,
    Object? brand = _unset,
    Object? barcode = _unset,
    String? categoryId,
    String? locationId,
    double? quantity,
    String? unit,
    Object? expiryDate = _unset,
    DateTime? addedAt,
    Object? imagePath = _unset,
    Object? notes = _unset,
    DateTime? updatedAt,
    Object? deletedAt = _unset,
    int? syncVersion,
    String? sourceDeviceId,
  }) {
    return ProductItem(
      id: id ?? this.id,
      name: name ?? this.name,
      brand: identical(brand, _unset) ? this.brand : brand as String?,
      barcode: identical(barcode, _unset) ? this.barcode : barcode as String?,
      categoryId: categoryId ?? this.categoryId,
      locationId: locationId ?? this.locationId,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      expiryDate: identical(expiryDate, _unset)
          ? this.expiryDate
          : expiryDate as DateTime?,
      addedAt: addedAt ?? this.addedAt,
      imagePath: identical(imagePath, _unset)
          ? this.imagePath
          : imagePath as String?,
      notes: identical(notes, _unset) ? this.notes : notes as String?,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: identical(deletedAt, _unset)
          ? this.deletedAt
          : deletedAt as DateTime?,
      syncVersion: syncVersion ?? this.syncVersion,
      sourceDeviceId: sourceDeviceId ?? this.sourceDeviceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProductItem &&
          other.id == id &&
          other.name == name &&
          other.brand == brand &&
          other.barcode == barcode &&
          other.categoryId == categoryId &&
          other.locationId == locationId &&
          other.quantity == quantity &&
          other.unit == unit &&
          other.expiryDate == expiryDate &&
          other.addedAt == addedAt &&
          other.imagePath == imagePath &&
          other.notes == notes &&
          other.updatedAt == updatedAt &&
          other.deletedAt == deletedAt &&
          other.syncVersion == syncVersion &&
          other.sourceDeviceId == sourceDeviceId);

  @override
  int get hashCode => Object.hashAll([
    id,
    name,
    brand,
    barcode,
    categoryId,
    locationId,
    quantity,
    unit,
    expiryDate,
    addedAt,
    imagePath,
    notes,
    updatedAt,
    deletedAt,
    syncVersion,
    sourceDeviceId,
  ]);

  @override
  String toString() => 'ProductItem(id: $id, name: $name)';
}
