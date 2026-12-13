import 'package:drift/drift.dart' show Value;

import '../../domain/entities/entities.dart';
import '../../domain/repositories/product_items_repository.dart';
import '../db/app_database.dart' hide ProductItem;
import '../db/daos/product_items_dao.dart';
import 'mappers.dart';

/// [ProductItemsRepository] backed by [ProductItemsDao].
///
/// Mutations delegate to the DAO's sync-metadata-stamping methods (see
/// `sync_write.dart`); this repository never writes `updatedAt`/`syncVersion`
/// itself. [ExpiryStatusService]/`InventoryActions` are the only intended
/// callers of the mutating methods.
class ProductItemsRepositoryImpl implements ProductItemsRepository {
  /// Creates a repository backed by [_dao], stamping mutations with
  /// [deviceId].
  ProductItemsRepositoryImpl(this._dao, {required this.deviceId});

  final ProductItemsDao _dao;

  /// Identifies this installation as the origin of every write this
  /// repository performs.
  final String deviceId;

  @override
  Future<List<ProductItem>> getAll() async =>
      (await _dao.getAll()).map(productItemFromRow).toList();

  @override
  Stream<List<ProductItem>> watchAll() =>
      _dao.watchAll().map((rows) => rows.map(productItemFromRow).toList());

  @override
  Future<ProductItem?> findById(String id) async {
    final row = await _dao.findById(id);
    return row == null ? null : productItemFromRow(row);
  }

  @override
  Stream<ProductItem?> watchById(String id) => _dao
      .watchById(id)
      .map((row) => row == null ? null : productItemFromRow(row));

  @override
  Future<List<ProductItem>> findByBarcode(String barcode) async =>
      (await _dao.findByBarcode(barcode)).map(productItemFromRow).toList();

  @override
  Future<List<ProductItem>> findByLocation(String locationId) async =>
      (await _dao.findByLocation(locationId)).map(productItemFromRow).toList();

  @override
  Future<List<ProductItem>> findByCategory(String categoryId) async =>
      (await _dao.findByCategory(categoryId)).map(productItemFromRow).toList();

  /// Inserts a new product with id [id], returning the created entity.
  ///
  /// Not part of the [ProductItemsRepository] interface: creation goes through
  /// `InventoryActions`, which owns id generation and validation. Exposed as a
  /// package-visible method so that service lives in `domain/services` while
  /// staying decoupled from Drift.
  Future<ProductItem> insert(
    String id,
    NewProductItem data, {
    DateTime? now,
  }) async {
    // The sync metadata are deliberately absent: the DAO stamps them. An
    // absent `addedAt` defaults, in the DAO, to the same instant as the
    // inserted `updatedAt`.
    final companion = ProductItemsCompanion(
      id: Value(id),
      name: Value(data.name),
      brand: Value(data.brand),
      barcode: Value(data.barcode),
      categoryId: Value(data.categoryId),
      locationId: Value(data.locationId),
      quantity: Value(data.quantity),
      unit: Value(data.unit),
      expiryDate: Value(data.expiryDate),
      addedAt: data.addedAt == null
          ? const Value.absent()
          : Value(data.addedAt!),
      imagePath: Value(data.imagePath),
      notes: Value(data.notes),
    );
    await _dao.insertItem(companion, deviceId: deviceId, now: now);
    final inserted = await _dao.findById(id);
    if (inserted == null) {
      throw StateError('Product $id was inserted but cannot be read back.');
    }
    return productItemFromRow(inserted);
  }

  /// Applies [changes] to the product with [id].
  ///
  /// Returns `true` when a row was actually updated.
  Future<bool> applyChanges(
    String id,
    ProductItemChanges changes, {
    DateTime? now,
  }) {
    final companion = ProductItemsCompanion(
      name: changes.name == null ? const Value.absent() : Value(changes.name!),
      brand: identical(changes.brand, unsetField)
          ? const Value.absent()
          : Value(changes.brand as String?),
      barcode: identical(changes.barcode, unsetField)
          ? const Value.absent()
          : Value(changes.barcode as String?),
      categoryId: changes.categoryId == null
          ? const Value.absent()
          : Value(changes.categoryId!),
      locationId: changes.locationId == null
          ? const Value.absent()
          : Value(changes.locationId!),
      quantity: changes.quantity == null
          ? const Value.absent()
          : Value(changes.quantity!),
      unit: changes.unit == null ? const Value.absent() : Value(changes.unit!),
      expiryDate: identical(changes.expiryDate, unsetField)
          ? const Value.absent()
          : Value(changes.expiryDate as DateTime?),
      imagePath: identical(changes.imagePath, unsetField)
          ? const Value.absent()
          : Value(changes.imagePath as String?),
      notes: identical(changes.notes, unsetField)
          ? const Value.absent()
          : Value(changes.notes as String?),
    );
    return _dao.updateItem(id, companion, deviceId: deviceId, now: now);
  }

  /// Consumes [amount] units from the product with [id].
  ///
  /// Returns the entity as it was before the mutation plus which branch ran
  /// (quantity decrement or soft delete), or `null` when [id] does not exist
  /// or is already deleted. The decision between the two branches is taken
  /// inside the DAO transaction, together with the read of the current
  /// quantity, so it cannot be based on a stale value.
  ///
  /// Not part of the [ProductItemsRepository] interface, for the same reason
  /// as the other mutating methods: consumption goes through
  /// `InventoryActions`, which owns validation and the undo contract.
  Future<({ProductItem before, bool wasDeleted})?> consume(
    String id,
    double amount, {
    required double residualEpsilon,
    DateTime? now,
  }) async {
    final outcome = await _dao.consume(
      id,
      amount,
      deviceId: deviceId,
      residualEpsilon: residualEpsilon,
      now: now,
    );
    if (outcome == null) {
      return null;
    }
    return (
      before: productItemFromRow(outcome.before),
      wasDeleted: outcome.wasDeleted,
    );
  }

  /// Soft deletes the product with [id].
  Future<bool> softDelete(String id, {DateTime? now}) =>
      _dao.softDelete(id, deviceId: deviceId, now: now);

  /// Restores a soft deleted product.
  Future<bool> restore(String id, {DateTime? now}) =>
      _dao.restore(id, deviceId: deviceId, now: now);
}
