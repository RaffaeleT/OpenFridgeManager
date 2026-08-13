import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../domain/entities/entities.dart';

part 'inventory_filter.g.dart';

/// The Inventory screen's current filter selection: any combination of
/// location, status and category (a `null` field means "no constraint").
class InventoryFilter {
  /// Creates a filter. All fields default to "no constraint".
  const InventoryFilter({this.locationId, this.status, this.categoryId});

  /// Constrain to this storage location, or `null` for any.
  final String? locationId;

  /// Constrain to this derived status, or `null` for any.
  final ProductStatus? status;

  /// Constrain to this category, or `null` for any.
  final String? categoryId;

  /// Whether every field is unconstrained.
  bool get isEmpty =>
      locationId == null && status == null && categoryId == null;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is InventoryFilter &&
          other.locationId == locationId &&
          other.status == status &&
          other.categoryId == categoryId);

  @override
  int get hashCode => Object.hash(locationId, status, categoryId);
}

/// Holds the Inventory screen's active filter.
///
/// Shared, in-memory state (not persisted): the Overview screen's tiles set
/// this provider's state before navigating to Inventory, so tapping a tile
/// opens Inventory with the corresponding filter already applied, without a
/// router change (no query parameter/extra threaded through `AppRoutes`).
@riverpod
class InventoryFilterNotifier extends _$InventoryFilterNotifier {
  @override
  InventoryFilter build() => const InventoryFilter();

  /// Replaces the whole filter, e.g. after the user edits a filter control.
  void set(InventoryFilter filter) => state = filter;

  /// Resets every filter dimension to "no constraint".
  void clear() => state = const InventoryFilter();

  /// Sets only the location dimension, leaving the others untouched.
  void setLocation(String? locationId) {
    state = InventoryFilter(
      locationId: locationId,
      status: state.status,
      categoryId: state.categoryId,
    );
  }

  /// Sets only the status dimension, leaving the others untouched.
  void setStatus(ProductStatus? status) {
    state = InventoryFilter(
      locationId: state.locationId,
      status: status,
      categoryId: state.categoryId,
    );
  }

  /// Sets only the category dimension, leaving the others untouched.
  void setCategory(String? categoryId) {
    state = InventoryFilter(
      locationId: state.locationId,
      status: state.status,
      categoryId: categoryId,
    );
  }
}
