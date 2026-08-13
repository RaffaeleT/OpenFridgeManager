const Object _unset = Object();

/// A place where products are stored (fridge, freezer, pantry, cellar, or a
/// user-defined one).
class StorageLocation {
  /// Creates a storage location.
  const StorageLocation({
    required this.id,
    required this.name,
    required this.isBuiltIn,
    required this.sortOrder,
    required this.updatedAt,
    required this.syncVersion,
    required this.sourceDeviceId,
    this.colorKey,
    this.deletedAt,
  });

  /// Stable id; deterministic for built-in locations.
  final String id;

  /// Display name.
  final String name;

  /// Key matching a `SemanticColors` location color, for built-ins.
  final String? colorKey;

  /// Whether this location comes from the built-in seed.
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

  /// Whether this location has been soft deleted.
  bool get isDeleted => deletedAt != null;

  /// Returns a copy of this location with the given fields replaced.
  StorageLocation copyWith({
    String? id,
    String? name,
    Object? colorKey = _unset,
    bool? isBuiltIn,
    int? sortOrder,
    DateTime? updatedAt,
    Object? deletedAt = _unset,
    int? syncVersion,
    String? sourceDeviceId,
  }) {
    return StorageLocation(
      id: id ?? this.id,
      name: name ?? this.name,
      colorKey: identical(colorKey, _unset)
          ? this.colorKey
          : colorKey as String?,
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
      (other is StorageLocation &&
          other.id == id &&
          other.name == name &&
          other.colorKey == colorKey &&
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
    colorKey,
    isBuiltIn,
    sortOrder,
    updatedAt,
    deletedAt,
    syncVersion,
    sourceDeviceId,
  );

  @override
  String toString() => 'StorageLocation(id: $id, name: $name)';
}
