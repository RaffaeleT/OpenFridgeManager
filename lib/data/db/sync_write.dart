/// Centralized write helpers that stamp the sync metadata on every mutation.
///
/// These exist so that `updated_at`, `sync_version` and `source_device_id` are
/// maintained in exactly one place. Any DAO that mutates a syncable table goes
/// through here; no caller and no DAO sets those columns by hand.
///
/// # Why the version is incremented in SQL
///
/// `sync_version` is bumped with a `sync_version = sync_version + 1` expression
/// evaluated by SQLite, not by reading the current value into Dart and writing
/// it back. The read-modify-write variant has a lost-update race: two
/// concurrent mutations of the same row could both read version 4 and both
/// write 5, so the row would end up having changed twice while advertising a
/// single change. A sync peer comparing versions would then consider itself up
/// to date and silently drop one of the two edits.
///
/// Doing the arithmetic inside the UPDATE makes the increment atomic with the
/// write itself, under SQLite's row-level locking.
library;

import 'package:drift/drift.dart';

import 'app_database.dart';

/// The `SET` fragment shared by every metadata-stamping update.
///
/// Bound parameters, in order: `updated_at`, `source_device_id`.
const String syncSetClause =
    'updated_at = ?, sync_version = sync_version + 1, source_device_id = ?';

/// Columns whose value is owned by these helpers and never taken from a caller,
/// so that a stale or forged timestamp/version cannot enter the database.
const Set<String> managedSyncColumns = {
  'updated_at',
  'sync_version',
  'source_device_id',
};

/// Stamps the sync metadata on the row [rowId] of [tableName].
///
/// Returns the number of affected rows. Callers write the user-facing columns
/// with their own typed update statement and then call this inside the same
/// transaction, so data and metadata always move together.
Future<int> stampSyncMetadata(
  DatabaseAccessor<AppDatabase> dao, {
  required String tableName,
  required ResultSetImplementation<dynamic, dynamic> table,
  required String rowId,
  required String deviceId,
  DateTime? now,
}) {
  return dao.customUpdate(
    'UPDATE $tableName SET $syncSetClause WHERE id = ?',
    variables: [
      Variable<DateTime>(now ?? DateTime.now()),
      Variable<String>(deviceId),
      Variable<String>(rowId),
    ],
    updates: {table},
    updateKind: UpdateKind.update,
  );
}

/// Soft deletes the row [rowId] of [tableName], returning the affected count.
///
/// The `deleted_at IS NULL` guard makes the operation idempotent: deleting an
/// already deleted row affects nothing and leaves the original tombstone
/// timestamp (and version) untouched, so a duplicated call — a double tap, a
/// retried command — does not produce a spurious new revision to sync.
Future<int> softDeleteRow(
  DatabaseAccessor<AppDatabase> dao, {
  required String tableName,
  required ResultSetImplementation<dynamic, dynamic> table,
  required String rowId,
  required String deviceId,
  DateTime? now,
}) {
  final timestamp = now ?? DateTime.now();
  return dao.customUpdate(
    'UPDATE $tableName '
    'SET deleted_at = ?, $syncSetClause '
    'WHERE id = ? AND deleted_at IS NULL',
    variables: [
      Variable<DateTime>(timestamp),
      Variable<DateTime>(timestamp),
      Variable<String>(deviceId),
      Variable<String>(rowId),
    ],
    updates: {table},
    updateKind: UpdateKind.update,
  );
}

/// Clears the tombstone of the row [rowId], returning the affected row count.
Future<int> restoreRow(
  DatabaseAccessor<AppDatabase> dao, {
  required String tableName,
  required ResultSetImplementation<dynamic, dynamic> table,
  required String rowId,
  required String deviceId,
  DateTime? now,
}) {
  final timestamp = now ?? DateTime.now();
  return dao.customUpdate(
    'UPDATE $tableName '
    'SET deleted_at = NULL, $syncSetClause '
    'WHERE id = ? AND deleted_at IS NOT NULL',
    variables: [
      Variable<DateTime>(timestamp),
      Variable<String>(deviceId),
      Variable<String>(rowId),
    ],
    updates: {table},
    updateKind: UpdateKind.update,
  );
}

/// Strips the managed sync columns from [companion]'s column set.
///
/// Used by DAOs to reject caller-supplied metadata before applying an update.
Set<String> userColumnsOf<D>(UpdateCompanion<D> companion) {
  return companion.toColumns(false).keys.toSet()
    ..removeWhere(managedSyncColumns.contains);
}
