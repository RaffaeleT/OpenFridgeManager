import 'package:uuid/uuid.dart';

import '../../core/result.dart';
import '../../data/repositories/product_items_repository_impl.dart';
import '../entities/entities.dart';
import '../repositories/product_items_repository.dart';

/// The outcome of a successful [InventoryActions.consume].
///
/// Carries the state of the lot *before* the mutation plus the state after it,
/// so the caller can both show what changed and undo it without reading the
/// database again. That matters because the undo happens later, from a
/// snackbar action, when the row may already have been mutated (or deleted) by
/// something else: the snapshot in [before] is the only trustworthy record of
/// what the user is undoing.
class ConsumeOutcome {
  /// Creates an outcome from the pre-mutation state [before] and the
  /// post-mutation state [after] (`null` when the lot was removed).
  const ConsumeOutcome({required this.before, required this.after});

  /// The lot as it was immediately before the consumption.
  final ProductItem before;

  /// The lot after the consumption, or `null` when it was soft deleted
  /// because the consumption emptied it.
  final ProductItem? after;

  /// Whether the consumption emptied the lot and removed it.
  ///
  /// Exposed as a named getter so callers branch on intent rather than on a
  /// bare `after == null`, which reads like a "not found" check.
  bool get wasRemoved => after == null;
}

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

  /// Residue at or below which a consumed lot is removed instead of kept.
  ///
  /// [ProductItem.quantity] is a `double`, so an "exact" consumption rarely
  /// lands on a clean zero: consuming 0.1 three times from a lot of 0.3 leaves
  /// ~5.6e-17, and `0.3 - 0.3` is exact only by luck of the binary
  /// representation. Comparing against `<= 0` would therefore leave phantom
  /// lots — rows the user emptied on purpose, still listed, still able to
  /// expire and raise a notification, and impossible to clear except by
  /// deleting them by hand.
  ///
  /// 1e-9 is chosen to sit far above accumulated floating point noise (which
  /// stays around 1e-16 for the magnitudes an inventory holds, even after many
  /// repeated consumptions) and far below any quantity a user can mean. Units
  /// here are free-form text, so the smallest meaningful value is not fixed by
  /// the app; even reading the quantity as kilograms, 1e-9 is a microgram, and
  /// as litres it is a nanolitre. No real entry lands in that band, so the
  /// threshold can only ever absorb arithmetic error, never a real residue.
  ///
  /// It is a domain rule (when is a lot "finished"?), not a storage detail,
  /// which is why it lives here and is passed down to the repository rather
  /// than being hardcoded in the data layer.
  static const double residualEpsilon = 1e-9;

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

  /// Consumes [amount] units from the lot [id].
  ///
  /// Decrements the quantity, or soft deletes the lot when [amount] covers the
  /// whole remaining quantity (within [residualEpsilon]) or exceeds it.
  /// Over-consuming is deliberately *not* an error: the user reporting "I
  /// finished the milk" should not have to match the recorded quantity, which
  /// is an estimate to begin with.
  ///
  /// Fails when [amount] is not strictly positive, and when [id] does not
  /// exist or was already removed — the same condition [remove] rejects.
  ///
  /// On success the returned [ConsumeOutcome] always carries the
  /// pre-mutation state in [ConsumeOutcome.before], so an undo is fully
  /// reconstructible from the result alone:
  ///
  /// - [ConsumeOutcome.after] is `null` (the lot was emptied): undo with
  ///   [undoRemove], passing `before.id`.
  /// - otherwise: undo with [update], restoring `before.quantity`.
  ///
  /// The read of the current quantity, the decision between the two branches
  /// and the write all happen inside a single DAO transaction. Doing it here
  /// (read via [ProductItemsRepositoryImpl.findById], then write) would
  /// reintroduce a lost update: two consumptions of 1 unit from a lot of 3
  /// would both read 3 and both write 2, silently putting a unit back into the
  /// inventory. That is also why this service cannot pre-read the row to
  /// validate it — [before] has to come back from inside the transaction.
  Future<Result<ConsumeOutcome>> consume(
    String id,
    double amount, {
    DateTime? now,
  }) async {
    if (!(amount > 0)) {
      // Also rejects NaN, which every comparison below would answer `false`
      // to, silently turning the quantity into NaN.
      return const Result.failure(
        Failure('Consumed amount must be greater than zero.'),
      );
    }

    try {
      final outcome = await _repository.consume(
        id,
        amount,
        residualEpsilon: residualEpsilon,
        now: now,
      );
      if (outcome == null) {
        return Result.failure(Failure('Product $id does not exist.'));
      }

      if (outcome.wasDeleted) {
        return Result.success(
          ConsumeOutcome(before: outcome.before, after: null),
        );
      }

      // Read back outside the transaction, so that the returned entity carries
      // the real post-write sync metadata instead of one reconstructed here.
      //
      // The read can legitimately miss, if a concurrent consumption emptied
      // and removed the lot in between. That is not a failure of *this* call
      // (the decrement did commit) and must not be reported as one: the caller
      // would lose `before` and could no longer undo a write that happened.
      // It is reported as the removed branch instead, because that is what the
      // row now is — and it is the branch whose undo (`undoRemove`) actually
      // works on a tombstone. Restoring the quantity via [update] would write
      // to a deleted row, since the update statement does not filter
      // tombstones, leaving a row that is both "restored" and deleted.
      final after = await _repository.findById(id);
      return Result.success(
        ConsumeOutcome(before: outcome.before, after: after),
      );
    } catch (error) {
      return Result.failure(
        Failure('Failed to consume product $id.', cause: error),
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
