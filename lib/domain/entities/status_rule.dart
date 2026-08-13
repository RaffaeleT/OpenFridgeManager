import 'product_status.dart';

const Object _unset = Object();

/// A user-editable rule mapping an expiry date onto a [ProductStatus].
class StatusRule {
  /// Creates a status rule.
  const StatusRule({
    required this.id,
    required this.statusKey,
    required this.name,
    required this.thresholdDays,
    required this.isBuiltIn,
    required this.sortOrder,
    required this.updatedAt,
    required this.syncVersion,
    required this.sourceDeviceId,
    this.deletedAt,
  });

  /// Stable id; deterministic for the three built-in rules.
  final String id;

  /// Machine-readable key (`fresh`, `expiring`, `expired`).
  final String statusKey;

  /// Display name.
  final String name;

  /// Days-before-expiry threshold; only meaningful for the `expiring` rule.
  final int thresholdDays;

  /// Whether this rule comes from the built-in seed.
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

  /// Whether this rule has been soft deleted.
  bool get isDeleted => deletedAt != null;

  /// The [ProductStatus] this rule describes, or `null` if [statusKey] does not
  /// match a known status.
  ProductStatus? get status => ProductStatus.fromKey(statusKey);

  /// Returns a copy of this rule with the given fields replaced.
  StatusRule copyWith({
    String? id,
    String? statusKey,
    String? name,
    int? thresholdDays,
    bool? isBuiltIn,
    int? sortOrder,
    DateTime? updatedAt,
    Object? deletedAt = _unset,
    int? syncVersion,
    String? sourceDeviceId,
  }) {
    return StatusRule(
      id: id ?? this.id,
      statusKey: statusKey ?? this.statusKey,
      name: name ?? this.name,
      thresholdDays: thresholdDays ?? this.thresholdDays,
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
      (other is StatusRule &&
          other.id == id &&
          other.statusKey == statusKey &&
          other.name == name &&
          other.thresholdDays == thresholdDays &&
          other.isBuiltIn == isBuiltIn &&
          other.sortOrder == sortOrder &&
          other.updatedAt == updatedAt &&
          other.deletedAt == deletedAt &&
          other.syncVersion == syncVersion &&
          other.sourceDeviceId == sourceDeviceId);

  @override
  int get hashCode => Object.hash(
    id,
    statusKey,
    name,
    thresholdDays,
    isBuiltIn,
    sortOrder,
    updatedAt,
    deletedAt,
    syncVersion,
    sourceDeviceId,
  );

  @override
  String toString() => 'StatusRule(id: $id, statusKey: $statusKey)';
}
