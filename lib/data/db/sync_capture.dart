/// Database-level capture of local changes for the shared-pantry sync
/// (ADR-11, D4.2).
///
/// Two triggers per syncable table advance `sync_state.local_change_seq`
/// whenever a row is inserted or updated **by this device**, i.e. when the
/// row's `source_device_id` is the `device_id` in `app_settings`.
///
/// # Why triggers, and why on the device id
///
/// A row applied by the sync carries the device of whoever wrote it (or the
/// `builtin` sentinel of the seed, ADR-11 D5), never this device's id, so a
/// remote apply is **not a local change by construction** — not because the
/// applier remembered to raise a flag. And a trigger covers every write path,
/// including ones added after this code, for the same reason
/// `auto_backup_provider.dart` listens to the database instead of the
/// repositories.
///
/// # The `updated_at` guard on updates (refinement of D4.2)
///
/// The update trigger also requires `NEW.updated_at IS NOT OLD.updated_at`.
/// Every local modification goes through `sync_write.dart`, whose stamp
/// `MAX(now, updated_at + 1)` strictly increases `updated_at`, so the guard
/// never hides a real local change. What it hides are writes that are not
/// changes to the shared row:
///
/// * the per-device `status_rules.threshold_days` (ADR-11, decision 5 at
///   acceptance), written without a stamp: see
///   `StatusRulesDao.updateExpiringThreshold`;
/// * the first half of a DAO update (user columns written before the stamp),
///   which would otherwise count twice;
/// * an `ON DELETE SET NULL` cascade, which the FK-aware purge is designed
///   never to trigger anyway.
///
/// The counter is an optimization (D4.3): a change it missed is picked up by
/// the next complete cycle, forced at least once a day. A spurious count only
/// costs one cycle that finds nothing to upload.
///
/// # Maintenance
///
/// * The trigger bodies reference `app_settings` and `sync_state`. A future
///   migration that rebuilds either table with `alterTable` (drop + rename)
///   must drop these triggers first and recreate them afterwards with
///   [createSyncCaptureTriggers]: SQLite re-parses the schema on rename and
///   rejects triggers that reference a table that does not exist at that
///   moment.
/// * Deletes are not captured: the only hard deletes are the FK-aware purge
///   of old tombstones and the "replace" join, neither of which is a change
///   to publish.
library;

import 'package:drift/drift.dart';

/// The tables whose local writes are captured: exactly the four
/// `SyncColumns` tables that travel in the shared file.
const List<String> syncCapturedTables = <String>[
  'product_items',
  'locations',
  'categories',
  'status_rules',
];

/// Name of the trigger capturing [kind] (`insert` or `update`) on [table].
String syncCaptureTriggerName(String table, String kind) =>
    'sync_capture_${table}_$kind';

/// The `CREATE TRIGGER` statements, in a stable order.
///
/// Fresh installs (`onCreate`) and upgraded databases (`_v4ToV5`) both create
/// the triggers from this single list, so their `sqlite_master` entries are
/// identical byte for byte.
List<String> syncCaptureTriggerStatements() {
  const isLocal =
      'NEW.source_device_id = '
      '(SELECT device_id FROM app_settings WHERE id = 1)';
  const bump =
      'UPDATE sync_state SET local_change_seq = local_change_seq + 1 '
      'WHERE id = 1;';
  return <String>[
    for (final table in syncCapturedTables) ...[
      'CREATE TRIGGER ${syncCaptureTriggerName(table, 'insert')} '
          'AFTER INSERT ON $table FOR EACH ROW '
          'WHEN $isLocal '
          'BEGIN $bump END',
      'CREATE TRIGGER ${syncCaptureTriggerName(table, 'update')} '
          'AFTER UPDATE ON $table FOR EACH ROW '
          'WHEN $isLocal AND NEW.updated_at IS NOT OLD.updated_at '
          'BEGIN $bump END',
    ],
  ];
}

/// Creates (or re-creates) the capture triggers on [database].
///
/// Drops any existing trigger of the same name first, so the call is
/// idempotent and always leaves the current definition in place.
Future<void> createSyncCaptureTriggers(GeneratedDatabase database) async {
  for (final table in syncCapturedTables) {
    for (final kind in const ['insert', 'update']) {
      await database.customStatement(
        'DROP TRIGGER IF EXISTS ${syncCaptureTriggerName(table, kind)}',
      );
    }
  }
  for (final statement in syncCaptureTriggerStatements()) {
    await database.customStatement(statement);
  }
}
