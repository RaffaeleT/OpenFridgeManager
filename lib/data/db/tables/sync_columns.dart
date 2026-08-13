import 'package:drift/drift.dart';

/// Columns shared by every user-editable, syncable table.
///
/// Every table that participates in the future Google Drive sync mixes this in
/// so that the merge algorithm can rely on a uniform set of metadata columns:
///
/// * [updatedAt] — last local mutation, used as the last-writer-wins tiebreaker.
/// * [deletedAt] — soft delete tombstone. A deletion must be representable as a
///   *row* so it can be propagated to other devices; a hard `DELETE` is
///   invisible to a peer that never saw the row disappear.
/// * [syncVersion] — monotonically increasing per-record counter, bumped on
///   every local mutation. It lets the merge detect "this record changed since
///   the last sync" without trusting wall-clock time.
/// * [sourceDeviceId] — the device that performed the last mutation, used to
///   break ties when two devices report an identical [updatedAt].
///
/// See `docs/adr/0001-schema-dati-e-predisposizione-sync.md`.
mixin SyncColumns on Table {
  /// Timestamp of the last local mutation of this row.
  DateTimeColumn get updatedAt => dateTime()();

  /// Soft delete tombstone: non-null means the row is deleted for all
  /// user-facing purposes, but still exists so the deletion can be synced.
  DateTimeColumn get deletedAt => dateTime().nullable()();

  /// Per-record monotonic counter, incremented on every local mutation.
  IntColumn get syncVersion => integer().withDefault(const Constant(1))();

  /// Identifier of the device that performed the last mutation.
  TextColumn get sourceDeviceId => text().withLength(min: 1, max: 64)();
}
