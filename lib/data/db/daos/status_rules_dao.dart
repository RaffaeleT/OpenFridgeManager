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
  /// Exposed as a dedicated method because it is the only status-rule field
  /// the Settings screen edits. This column is what `ExpiryStatusService`
  /// reads (through [watchAll]); `app_settings.expiring_threshold_days` is not
  /// read by anything.
  ///
  /// # A per-device setting in a shared table (ADR-11, C3)
  ///
  /// The threshold stays **per device** (decision 5 at the acceptance of
  /// ADR-11): it lives in `status_rules`, but `threshold_days` is a
  /// device-local column (`deviceLocalColumns` in
  /// `lib/data/sync/sync_schema.dart`): it is not in the shared file, not in
  /// the last-writer-wins comparison, and never overwritten by a remote row.
  ///
  /// So changing it is **not** a modification of the shared row, and this
  /// write deliberately does not stamp the sync metadata (`updated_at`,
  /// `sync_version`, `source_device_id` stay as they are): a stamp would
  /// publish a new revision of the rule to every member for a value none of
  /// them receives. The capture trigger ignores it too (`updated_at` does not
  /// change, see `sync_capture.dart`). drift still notifies `status_rules`, so
  /// the inventory is re-classified immediately and a backup is scheduled,
  /// exactly as before.
  Future<bool> updateExpiringThreshold(int days) async {
    final affected =
        await (update(statusRules)..where(
              (t) => t.statusKey.equals('expiring') & t.deletedAt.isNull(),
            ))
            .write(StatusRulesCompanion(thresholdDays: Value(days)));
    return affected > 0;
  }
}
