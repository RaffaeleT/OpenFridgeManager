const Object _unset = Object();

/// A product category, normally mirroring an Open Food Facts category.
class ProductCategory {
  /// Creates a product category.
  const ProductCategory({
    required this.id,
    required this.name,
    required this.isBuiltIn,
    required this.sortOrder,
    required this.updatedAt,
    required this.syncVersion,
    required this.sourceDeviceId,
    this.offTag,
    this.defaultLocationId,
    this.deletedAt,
  });

  /// Stable id; deterministic for built-in categories.
  final String id;

  /// Display name.
  final String name;

  /// Canonical Open Food Facts tag, e.g. `en:dairies`.
  final String? offTag;

  /// Storage location suggested by default when this category is picked in
  /// the scan Add flow, or `null` when there is no suggestion.
  final String? defaultLocationId;

  /// Whether this category comes from the built-in seed.
  final bool isBuiltIn;

  /// Position in list views.
  final int sortOrder;

  /// Timestamp of the last local mutation.
  final DateTime updatedAt;

  /// Soft delete tombstone; non-null means deleted.
  final DateTime? deletedAt;

  /// Per-record monotonic sync counter.
  final int syncVersion;

  /// Device that performed the last mutation.
  final String sourceDeviceId;

  /// Whether this category has been soft deleted.
  bool get isDeleted => deletedAt != null;

  /// Returns a copy of this category with the given fields replaced.
  ProductCategory copyWith({
    String? id,
    String? name,
    Object? offTag = _unset,
    Object? defaultLocationId = _unset,
    bool? isBuiltIn,
    int? sortOrder,
    DateTime? updatedAt,
    Object? deletedAt = _unset,
    int? syncVersion,
    String? sourceDeviceId,
  }) {
    return ProductCategory(
      id: id ?? this.id,
      name: name ?? this.name,
      offTag: identical(offTag, _unset) ? this.offTag : offTag as String?,
      defaultLocationId: identical(defaultLocationId, _unset)
          ? this.defaultLocationId
          : defaultLocationId as String?,
      isBuiltIn: isBuiltIn ?? this.isBuiltIn,
      sortOrder: sortOrder ?? this.sortOrder,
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
      (other is ProductCategory &&
          other.id == id &&
          other.name == name &&
          other.offTag == offTag &&
          other.defaultLocationId == defaultLocationId &&
          other.isBuiltIn == isBuiltIn &&
          other.sortOrder == sortOrder &&
          other.updatedAt == updatedAt &&
          other.deletedAt == deletedAt &&
          other.syncVersion == syncVersion &&
          other.sourceDeviceId == sourceDeviceId);

  @override
  int get hashCode => Object.hash(
    id,
    name,
    offTag,
    defaultLocationId,
    isBuiltIn,
    sortOrder,
    updatedAt,
    deletedAt,
    syncVersion,
    sourceDeviceId,
  );

  @override
  String toString() => 'ProductCategory(id: $id, name: $name)';
}
