import 'package:drift/drift.dart';

import '../app_database.dart';
import '../sync_write.dart';
import '../tables/status_rules.dart';

part 'status_rules_dao.g.dart';

/// Data access for the status rules that drive expiry classification.
@DriftAccessor(tables: [StatusRules])
class StatusRulesDao extends DatabaseAccessor<AppDatabase>
    with _$StatusRulesDaoMixin {
  /// Creates the DAO for [db].
  StatusRulesDao(super.db);

  /// Returns the active rules, ordered for display.
  Future<List<StatusRule>> getAll() =>
      (select(statusRules)
            ..where((t) => t.deletedAt.isNull())
            ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
          .get();

  /// Watches the active rules, ordered for display.
  ///
  /// The status computation in T3 listens to this so that changing a threshold
  /// in Settings immediately re-classifies the whole inventory.
  Stream<List<StatusRule>> watchAll() =>
      (select(statusRules)
            ..where((t) => t.deletedAt.isNull())
            ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
          .watch();

  /// Returns every row, tombstones included. For the sync layer only.
  Future<List<StatusRule>> getAllIncludingDeleted() =>
      select(statusRules).get();

  /// Returns the active rule with [id], if any.
  Future<StatusRule?> findById(String id) =>
      (select(statusRules)
            ..where((t) => t.id.equals(id) & t.deletedAt.isNull())
            ..limit(1))
          .getSingleOrNull();

  /// Returns the active rule identified by [statusKey], if any.
  Future<StatusRule?> findByStatusKey(String statusKey) =>
      (select(statusRules)
            ..where((t) => t.statusKey.equals(statusKey) & t.deletedAt.isNull())
            ..limit(1))
          .getSingleOrNull();

  /// Applies [changes] to the rule [id], stamping the sync metadata.
  Future<bool> updateRule(
    String id,
    StatusRulesCompanion changes, {
    required String deviceId,
    DateTime? now,
  }) {
    return transaction(() async {
      if (userColumnsOf(changes).isNotEmpty) {
        final affected =
            await (update(statusRules)..where((t) => t.id.equals(id))).write(
              changes.copyWith(
                updatedAt: const Value.absent(),
                syncVersion: const Value.absent(),
                sourceDeviceId: const Value.absent(),
              ),
            );
        if (affected == 0) {
          return false;
        }
      }

      final stamped = await stampSyncMetadata(
        this,
        tableName: statusRules.actualTableName,
        table: statusRules,
        rowId: id,
        deviceId: deviceId,
        now: now,
      );
      return stamped > 0;
    });
  }

  /// Updates the "expiring" threshold, in days.
  ///
  /// Exposed as a dedicated method because it is the only status-rule field the
  /// Settings screen edits, and it must stay consistent with
  /// `app_settings.expiring_threshold_days`.
  Future<bool> updateExpiringThreshold(
    int days, {
    required String deviceId,
    DateTime? now,
  }) async {
    final rule = await findByStatusKey('expiring');
    if (rule == null) {
      return false;
    }
    return updateRule(
      rule.id,
      StatusRulesCompanion(thresholdDays: Value(days)),
      deviceId: deviceId,
      now: now,
    );
  }
}
