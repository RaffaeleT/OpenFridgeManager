import '../entities/entities.dart';

/// Read/write access to product categories.
///
/// Mirrors `CategoriesDao`: built-in categories can be renamed but never
/// deleted, and reads exclude soft-deleted rows unless stated otherwise.
abstract interface class CategoriesRepository {
  /// Returns the active categories, ordered for display.
  Future<List<ProductCategory>> getAll();

  /// Watches the active categories, ordered for display.
  Stream<List<ProductCategory>> watchAll();

  /// Watches every category, deleted ones included, ordered for display.
  ///
  /// For resolving the category of a product, which may be a deleted one
  /// after a sync (ADR-11, D3); never to offer a choice.
  Stream<List<ProductCategory>> watchAllIncludingDeleted();

  /// Returns the active category with [id], if any.
  Future<ProductCategory?> findById(String id);

  /// Returns the active category mapped to the Open Food Facts [offTag].
  Future<ProductCategory?> findByOffTag(String offTag);

  /// Inserts a user-created category and returns its id.
  Future<String> add({
    required String name,
    String? offTag,
    String? defaultLocationId,
  });

  /// Renames the category [id].
  ///
  /// Returns `true` when a row was actually updated.
  Future<bool> rename(String id, String name);

  /// Sets the default location suggested for category [id], or clears it
  /// when [locationId] is `null`.
  ///
  /// Returns `true` when a row was actually updated.
  Future<bool> setDefaultLocation(String id, String? locationId);

  /// Soft deletes the category [id].
  ///
  /// Returns `false` for a built-in category instead of throwing.
  Future<bool> remove(String id);

  /// Counts the non-deleted products belonging to [categoryId].
  Future<int> countProductsIn(String categoryId);
}
