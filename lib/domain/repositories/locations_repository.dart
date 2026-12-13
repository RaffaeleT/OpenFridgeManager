import '../entities/entities.dart';

/// Read/write access to storage locations.
///
/// Mirrors `LocationsDao`: built-in locations can be renamed but never
/// deleted, and reads exclude soft-deleted rows unless stated otherwise.
abstract interface class LocationsRepository {
  /// Returns the active locations, ordered for display.
  Future<List<StorageLocation>> getAll();

  /// Watches the active locations, ordered for display.
  Stream<List<StorageLocation>> watchAll();

  /// Watches every location, deleted ones included, ordered for display.
  ///
  /// For resolving the location of a product, which may be a deleted one
  /// after a sync (ADR-11, D3); never to offer a choice.
  Stream<List<StorageLocation>> watchAllIncludingDeleted();

  /// Returns the active location with [id], if any.
  Future<StorageLocation?> findById(String id);

  /// Inserts a user-created location and returns its id.
  Future<String> add({required String name, String? colorKey});

  /// Renames the location [id].
  ///
  /// Returns `true` when a row was actually updated.
  Future<bool> rename(String id, String name);

  /// Soft deletes the location [id].
  ///
  /// Returns `false` for a built-in location instead of throwing.
  Future<bool> remove(String id);

  /// Counts the non-deleted products stored in [locationId].
  Future<int> countProductsIn(String locationId);
}
