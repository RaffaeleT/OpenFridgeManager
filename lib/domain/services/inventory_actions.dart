import 'package:uuid/uuid.dart';

import '../../core/result.dart';
import '../../data/repositories/product_items_repository_impl.dart';
import '../entities/entities.dart';
import '../repositories/product_items_repository.dart';

/// The single point of mutation for the inventory.
///
/// The UI and the scan flows never call a DAO or a repository's mutating
/// methods directly: they go through this service, so that validation, id
/// generation and the undo-after-remove contract live in exactly one place.
/// This is also the seam future flows (voice entry, receipt/LLM parsing) are
/// meant to plug into: they only ever need to build a [NewProductItem] and
/// call [add].
class InventoryActions {
  /// Creates the service backed by [_repository].
  ///
  /// [_repository] is typed as the concrete
  /// [ProductItemsRepositoryImpl] (rather than the
  /// [ProductItemsRepository] interface) because this service needs the
  /// mutating methods (`insert`, `applyChanges`, `softDelete`, `restore`),
  /// which are intentionally kept off the public repository interface: they
  /// are meant to be reached only through this service, not by arbitrary
  /// callers holding a [ProductItemsRepository].
  const InventoryActions(this._repository);

  final ProductItemsRepositoryImpl _repository;

  /// Adds a new product to the inventory.
  ///
  /// Returns the created [ProductItem] on success. Fails with a validation
  /// [Failure] rather than throwing, so callers (including scan flows that
  /// run unattended) can handle bad input explicitly.
  Future<Result<ProductItem>> add(NewProductItem data, {DateTime? now}) async {
    final validation = _validateNew(data);
    if (validation != null) {
      return Result.failure(validation);
    }

    try {
      final id = const Uuid().v4();
      final created = await _repository.insert(id, data, now: now);
      return Result.success(created);
    } catch (error) {
      return Result.failure(
        Failure('Failed to add product "${data.name}".', cause: error),
      );
    }
  }

  /// Soft deletes the product with [id].
  ///
  /// On success returns the [ProductItem] as it was *before* deletion, so
  /// callers (the Undo snackbar in T9) can offer to restore it without a
  /// second read. Fails if [id] does not exist or was already deleted.
  Future<Result<ProductItem>> remove(String id, {DateTime? now}) async {
    final existing = await _repository.findById(id);
    if (existing == null) {
      return Result.failure(Failure('Product $id does not exist.'));
    }

    try {
      final removed = await _repository.softDelete(id, now: now);
      if (!removed) {
        return Result.failure(Failure('Product $id could not be removed.'));
      }
      return Result.success(existing);
    } catch (error) {
      return Result.failure(
        Failure('Failed to remove product $id.', cause: error),
      );
    }
  }

  /// Restores a product previously removed via [remove].
  ///
  /// This is the undo half of [remove]: callers keep the [ProductItem]
  /// returned by [remove] and pass its [ProductItem.id] back here if the user
  /// taps "Undo". Fails if [id] does not exist or was not deleted.
  Future<Result<ProductItem>> undoRemove(String id, {DateTime? now}) async {
    try {
      final restored = await _repository.restore(id, now: now);
      if (!restored) {
        return Result.failure(
          Failure('Product $id is not deleted and cannot be restored.'),
        );
      }
      final item = await _repository.findById(id);
      if (item == null) {
        return Result.failure(
          Failure('Product $id was restored but cannot be read back.'),
        );
      }
      return Result.success(item);
    } catch (error) {
      return Result.failure(
        Failure('Failed to restore product $id.', cause: error),
      );
    }
  }

  /// Sets or clears the expiry date of the product with [id].
  ///
  /// A dedicated method rather than routing every date change through
  /// [update], since setting the expiry date is the single most common edit
  /// (barcode scan resolves the product, the user only types the date).
  Future<Result<ProductItem>> setExpiry(
    String id,
    DateTime? expiryDate, {
    DateTime? now,
  }) => update(id, ProductItemChanges(expiryDate: expiryDate), now: now);

  /// Applies [changes] to the product with [id].
  ///
  /// Fails if [id] does not exist, or if [changes] is empty (a no-op update
  /// would otherwise still bump `syncVersion`, spuriously advertising a
  /// change that never happened).
  Future<Result<ProductItem>> update(
    String id,
    ProductItemChanges changes, {
    DateTime? now,
  }) async {
    if (changes.isEmpty) {
      return Result.failure(Failure('No changes were provided for $id.'));
    }

    final validation = _validateChanges(changes);
    if (validation != null) {
      return Result.failure(validation);
    }

    try {
      final updated = await _repository.applyChanges(id, changes, now: now);
      if (!updated) {
        return Result.failure(Failure('Product $id does not exist.'));
      }
      final item = await _repository.findById(id);
      if (item == null) {
        return Result.failure(
          Failure('Product $id was updated but cannot be read back.'),
        );
      }
      return Result.success(item);
    } catch (error) {
      return Result.failure(
        Failure('Failed to update product $id.', cause: error),
      );
    }
  }

  Failure? _validateNew(NewProductItem data) {
    if (data.name.trim().isEmpty) {
      return const Failure('Product name must not be empty.');
    }
    if (data.categoryId.trim().isEmpty) {
      return const Failure('Product must have a category.');
    }
    if (data.locationId.trim().isEmpty) {
      return const Failure('Product must have a location.');
    }
    if (data.quantity <= 0) {
      return const Failure('Quantity must be greater than zero.');
    }
    if (data.unit.trim().isEmpty) {
      return const Failure('Unit must not be empty.');
    }
    return null;
  }

  Failure? _validateChanges(ProductItemChanges changes) {
    if (changes.name != null && changes.name!.trim().isEmpty) {
      return const Failure('Product name must not be empty.');
    }
    if (changes.categoryId != null && changes.categoryId!.trim().isEmpty) {
      return const Failure('Product must have a category.');
    }
    if (changes.locationId != null && changes.locationId!.trim().isEmpty) {
      return const Failure('Product must have a location.');
    }
    if (changes.quantity != null && changes.quantity! <= 0) {
      return const Failure('Quantity must be greater than zero.');
    }
    if (changes.unit != null && changes.unit!.trim().isEmpty) {
      return const Failure('Unit must not be empty.');
    }
    return null;
  }
}
