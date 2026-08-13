import '../../domain/entities/entities.dart';
import '../../domain/repositories/status_rules_repository.dart';
import '../db/daos/status_rules_dao.dart';
import 'mappers.dart';

/// [StatusRulesRepository] backed by [StatusRulesDao].
class StatusRulesRepositoryImpl implements StatusRulesRepository {
  /// Creates a repository backed by [_dao], stamping mutations with
  /// [deviceId].
  StatusRulesRepositoryImpl(this._dao, {required this.deviceId});

  final StatusRulesDao _dao;

  /// Identifies this installation as the origin of every write this
  /// repository performs.
  final String deviceId;

  @override
  Future<List<StatusRule>> getAll() async =>
      (await _dao.getAll()).map(statusRuleFromRow).toList();

  @override
  Stream<List<StatusRule>> watchAll() =>
      _dao.watchAll().map((rows) => rows.map(statusRuleFromRow).toList());

  @override
  Future<StatusRule?> findByStatusKey(String statusKey) async {
    final row = await _dao.findByStatusKey(statusKey);
    return row == null ? null : statusRuleFromRow(row);
  }

  @override
  Future<bool> updateExpiringThreshold(int days) =>
      _dao.updateExpiringThreshold(days, deviceId: deviceId);
}
