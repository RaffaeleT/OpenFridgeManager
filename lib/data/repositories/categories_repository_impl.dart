import 'package:drift/drift.dart' show Value;
import 'package:uuid/uuid.dart';

import '../../domain/entities/entities.dart';
import '../../domain/repositories/categories_repository.dart';
import '../db/app_database.dart';
import '../db/daos/categories_dao.dart';
import 'mappers.dart';

/// [CategoriesRepository] backed by [CategoriesDao].
class CategoriesRepositoryImpl implements CategoriesRepository {
  /// Creates a repository backed by [_dao], stamping mutations with
  /// [deviceId].
  CategoriesRepositoryImpl(this._dao, {required this.deviceId});

  final CategoriesDao _dao;

  /// Identifies this installation as the origin of every write this
  /// repository performs.
  final String deviceId;

  @override
  Future<List<ProductCategory>> getAll() async =>
      (await _dao.getAll()).map(categoryFromRow).toList();

  @override
  Stream<List<ProductCategory>> watchAll() =>
      _dao.watchAll().map((rows) => rows.map(categoryFromRow).toList());

  @override
  Stream<List<ProductCategory>> watchAllIncludingDeleted() => _dao
      .watchAllIncludingDeleted()
      .map((rows) => rows.map(categoryFromRow).toList());

  @override
  Future<ProductCategory?> findById(String id) async {
    final row = await _dao.findById(id);
    return row == null ? null : categoryFromRow(row);
  }

  @override
  Future<ProductCategory?> findByOffTag(String offTag) async {
    final row = await _dao.findByOffTag(offTag);
    return row == null ? null : categoryFromRow(row);
  }

  @override
  Future<String> add({
    required String name,
    String? offTag,
    String? defaultLocationId,
  }) async {
    final id = const Uuid().v4();
    await _dao.insertCategory(
      CategoriesCompanion(
        id: Value(id),
        name: Value(name),
        offTag: Value(offTag),
        defaultLocationId: Value(defaultLocationId),
      ),
      deviceId: deviceId,
    );
    return id;
  }

  @override
  Future<bool> rename(String id, String name) => _dao.updateCategory(
    id,
    CategoriesCompanion(name: Value(name)),
    deviceId: deviceId,
  );

  @override
  Future<bool> setDefaultLocation(String id, String? locationId) =>
      _dao.updateCategory(
        id,
        CategoriesCompanion(defaultLocationId: Value(locationId)),
        deviceId: deviceId,
      );

  @override
  Future<bool> remove(String id) => _dao.softDelete(id, deviceId: deviceId);

  @override
  Future<int> countProductsIn(String categoryId) =>
      _dao.countProductsIn(categoryId);
}
