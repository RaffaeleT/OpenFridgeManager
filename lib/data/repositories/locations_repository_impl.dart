import 'package:drift/drift.dart' show Value;
import 'package:uuid/uuid.dart';

import '../../domain/entities/entities.dart';
import '../../domain/repositories/locations_repository.dart';
import '../db/app_database.dart';
import '../db/daos/locations_dao.dart';
import 'mappers.dart';

/// [LocationsRepository] backed by [LocationsDao].
class LocationsRepositoryImpl implements LocationsRepository {
  /// Creates a repository backed by [_dao], stamping mutations with
  /// [deviceId].
  LocationsRepositoryImpl(this._dao, {required this.deviceId});

  final LocationsDao _dao;

  /// Identifies this installation as the origin of every write this
  /// repository performs.
  final String deviceId;

  @override
  Future<List<StorageLocation>> getAll() async =>
      (await _dao.getAll()).map(locationFromRow).toList();

  @override
  Stream<List<StorageLocation>> watchAll() =>
      _dao.watchAll().map((rows) => rows.map(locationFromRow).toList());

  @override
  Stream<List<StorageLocation>> watchAllIncludingDeleted() => _dao
      .watchAllIncludingDeleted()
      .map((rows) => rows.map(locationFromRow).toList());

  @override
  Future<StorageLocation?> findById(String id) async {
    final row = await _dao.findById(id);
    return row == null ? null : locationFromRow(row);
  }

  @override
  Future<String> add({required String name, String? colorKey}) async {
    final id = const Uuid().v4();
    await _dao.insertLocation(
      LocationsCompanion(
        id: Value(id),
        name: Value(name),
        colorKey: Value(colorKey),
      ),
      deviceId: deviceId,
    );
    return id;
  }

  @override
  Future<bool> rename(String id, String name) => _dao.updateLocation(
    id,
    LocationsCompanion(name: Value(name)),
    deviceId: deviceId,
  );

  @override
  Future<bool> remove(String id) => _dao.softDelete(id, deviceId: deviceId);

  @override
  Future<int> countProductsIn(String locationId) =>
      _dao.countProductsIn(locationId);
}
