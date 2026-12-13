/// Centralized write helpers that stamp the sync metadata on every mutation.
///
/// These exist so that `updated_at`, `sync_version`, `source_device_id` and
/// (on insert) `deleted_at` are maintained in exactly one place. Every local
/// insert, update, soft delete and restore of a syncable table goes through
/// here; no caller and no DAO sets those columns by hand.
///
/// Rows received from a sync peer are **not** written through these helpers:
/// ADR-11 (D4) reserves them for local changes, and the sync applier writes
/// remote rows verbatim with their own metadata.
///
/// # Monotonic `updated_at` (ADR-11, D3)
///
/// A local modification sets `updated_at = MAX(:now, updated_at + 1)` instead
/// of plain `:now`. `updated_at` is the primary key of the last-writer-wins
/// order, so the rule guarantees that **a modification always dominates the
/// version it was made on**, whatever the clocks say:
///
/// * a row received "from the future" (written by a device whose clock runs
///   ahead) and then edited here still ends up with a strictly larger
///   `updated_at`, so the local edit is not undone by the next sync;
/// * several modifications within the same second (the storage resolution, see
///   below) remain strictly increasing instead of colliding on one value.
///
/// The price is that, after a burst of edits or after editing a row from the
/// future, `updated_at` may run ahead of this device's wall clock; it catches
/// up as soon as the wall clock passes it. An insert has no previous version
/// to dominate and uses `:now`.
///
/// The `+ 1` is one **second**: drift stores `DateTime` columns as unix
/// seconds in an `INTEGER` (its default, there is no `build.yaml` overriding
/// it). The arithmetic would be meaningless on the ISO-8601 text encoding, so
/// the update helpers refuse to run if the database is configured that way.
///
/// # Why the arithmetic happens in SQL
///
/// Both `sync_version = sync_version + 1` and the `MAX` above are evaluated by
/// SQLite inside the UPDATE, not by reading the current values into Dart and
/// writing them back. The read-modify-write variant has a lost-update race: two
/// concurrent mutations of the same row could both read version 4 (or the same
/// `updated_at`) and both write 5, so the row would end up having changed twice
/// while advertising a single change. Doing the arithmetic inside the UPDATE
/// makes it atomic with the write itself, under SQLite's write serialization.
///
/// `sync_version` is kept and still incremented, but since ADR-11 it is purely
/// diagnostic: it does not take part in the merge order.
library;

import 'package:drift/drift.dart';

import 'app_database.dart';
import 'tables/sync_columns.dart';

/// The `SET` fragment shared by every metadata-stamping update.
///
/// Bound parameters, in order: `updated_at` (the caller's `now`),
/// `source_device_id`. The `MAX` makes the stamp monotonic per row, see the
/// library documentation.
const String syncSetClause =
    'updated_at = MAX(?, updated_at + 1), '
    'sync_version = sync_version + 1, '
    'source_device_id = ?';

/// Columns whose value is owned by these helpers and never taken from a caller,
/// so that a stale or forged timestamp/version cannot enter the database.
const Set<String> managedSyncColumns = {
  'updated_at',
  'sync_version',
  'source_device_id',
};

/// The tombstone column of every syncable table. Never written by an update
/// companion: see [userColumnsOf].
const String tombstoneColumn = 'deleted_at';

/// Columns an insert always takes from [syncInsertable], never from the
/// caller: the [managedSyncColumns] plus the tombstone, because a new local
/// row is by definition alive.
const Set<String> insertManagedSyncColumns = {
  ...managedSyncColumns,
  tombstoneColumn,
};

/// Returns [row] with the sync metadata of a freshly inserted row.
///
/// Any value [row] carries for the [insertManagedSyncColumns] is discarded and
/// replaced by: `updated_at` = [updatedAt], `source_device_id` = [deviceId],
/// `sync_version` = 1, `deleted_at` = `NULL`. Every other column is passed
/// through untouched.
///
/// This is the single definition of insert metadata. [insertSyncRow] uses it
/// for local inserts; the built-in seed uses it directly, inside its batch,
/// with the timestamp and device the seed is defined to carry (ADR-11, D5).
Insertable<D> syncInsertable<D>(
  Insertable<D> row, {
  required DateTime updatedAt,
  required String deviceId,
}) {
  final columns = Map<String, Expression>.of(row.toColumns(true))
    ..removeWhere((name, _) => insertManagedSyncColumns.contains(name));
  columns['updated_at'] = Variable<DateTime>(updatedAt);
  columns['source_device_id'] = Variable<String>(deviceId);
  columns['sync_version'] = const Variable<int>(1);
  columns['deleted_at'] = const Variable<DateTime>(null);
  return RawValuesInsertable<D>(columns);
}

/// Inserts [row] into the syncable [table] as a local change.
///
/// The metadata are stamped by [syncInsertable] with `updated_at` = [now]
/// (defaulting to the current time) and the origin [deviceId]; whatever [row]
/// carries for those columns is ignored. Restricting [table] to
/// [SyncColumns] tables keeps non-syncable tables (settings, OFF cache) from
/// being routed through here by mistake.
///
/// Returns the SQLite rowid of the new row. A primary-key collision throws, as
/// a plain insert does: a local insert never overwrites an existing row.
Future<int> insertSyncRow<T extends SyncColumns, D>(
  DatabaseAccessor<AppDatabase> dao, {
  required TableInfo<T, D> table,
  required Insertable<D> row,
  required String deviceId,
  DateTime? now,
}) {
  return dao
      .into(table)
      .insert(
        syncInsertable(
          row,
          updatedAt: now ?? DateTime.now(),
          deviceId: deviceId,
        ),
      );
}

/// Stamps the sync metadata on the row [rowId] of the syncable [table].
///
/// Returns the number of affected rows. Callers write the user-facing columns
/// with their own typed update statement and then call this inside the same
/// transaction, so data and metadata always move together.
///
/// The SQL table name is derived from [table] (ADR-11, C6): a separate name
/// argument could disagree with the table drift is told was updated, so the
/// stamp would land on one table while the streams of another were notified.
Future<int> stampSyncMetadata<T extends SyncColumns, D>(
  DatabaseAccessor<AppDatabase> dao, {
  required TableInfo<T, D> table,
  required String rowId,
  required String deviceId,
  DateTime? now,
}) {
  _requireIntegerDateTimes(dao);
  return dao.customUpdate(
    'UPDATE ${table.actualTableName} SET $syncSetClause WHERE id = ?',
    variables: [
      Variable<DateTime>(now ?? DateTime.now()),
      Variable<String>(deviceId),
      Variable<String>(rowId),
    ],
    updates: {table},
    updateKind: UpdateKind.update,
  );
}

/// Soft deletes the row [rowId] of [table], returning the affected count.
///
/// `deleted_at` records the wall-clock [now]; `updated_at` follows the
/// monotonic rule, so it is never older than `deleted_at` and always newer than
/// the version being deleted.
///
/// The `deleted_at IS NULL` guard makes the operation idempotent: deleting an
/// already deleted row affects nothing and leaves the original tombstone
/// timestamp (and version) untouched, so a duplicated call — a double tap, a
/// retried command — does not produce a spurious new revision to sync.
Future<int> softDeleteRow<T extends SyncColumns, D>(
  DatabaseAccessor<AppDatabase> dao, {
  required TableInfo<T, D> table,
  required String rowId,
  required String deviceId,
  DateTime? now,
}) {
  _requireIntegerDateTimes(dao);
  final timestamp = now ?? DateTime.now();
  return dao.customUpdate(
    'UPDATE ${table.actualTableName} '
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
Future<int> restoreRow<T extends SyncColumns, D>(
  DatabaseAccessor<AppDatabase> dao, {
  required TableInfo<T, D> table,
  required String rowId,
  required String deviceId,
  DateTime? now,
}) {
  _requireIntegerDateTimes(dao);
  final timestamp = now ?? DateTime.now();
  return dao.customUpdate(
    'UPDATE ${table.actualTableName} '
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
///
/// Throws an [ArgumentError] when [companion] sets `deleted_at` (ADR-11, C6).
/// The tombstone is not a user column: it changes only through
/// [softDeleteRow] and [restoreRow], whose `deleted_at IS [NOT] NULL` guards
/// make a repeated delete or restore a no-op instead of a new revision to
/// publish, and which keep `deleted_at` on the wall clock. An update that
/// carried it would bypass both; refusing it loudly is safer than silently
/// dropping it (the update would then stamp a revision with no change).
Set<String> userColumnsOf<D>(UpdateCompanion<D> companion) {
  final columns = companion.toColumns(false).keys.toSet();
  if (columns.contains(tombstoneColumn)) {
    throw ArgumentError.value(
      companion,
      'companion',
      'deleted_at changes only through softDeleteRow/restoreRow',
    );
  }
  return columns..removeWhere(managedSyncColumns.contains);
}

/// Throws if `DateTime` columns are not stored as unix-second integers.
///
/// [syncSetClause] adds one to `updated_at` in SQL, which is only meaningful
/// on the integer encoding. Switching drift to `store_date_time_values_as_text`
/// would silently corrupt the merge order; failing loudly is the safer outcome.
void _requireIntegerDateTimes(DatabaseAccessor<AppDatabase> dao) {
  if (dao.typeMapping.storeDateTimesAsText) {
    throw StateError(
      'sync_write.dart requires DateTime columns stored as unix seconds '
      '(drift default); store_date_time_values_as_text is not supported.',
    );
  }
}
