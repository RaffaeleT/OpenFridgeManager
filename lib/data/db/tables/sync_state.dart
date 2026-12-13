import 'package:drift/drift.dart';

/// Local state of the shared-pantry sync (ADR-11, D3/D4/D6), stored as a
/// **single row** like `app_settings`.
///
/// Not a `SyncColumns` table and never synced: every value here describes
/// *this* database's relationship with the shared file — which file, which
/// pantry, how far this device has read and published — so copying it to
/// another device would be meaningless or harmful.
///
/// # Counters, not flags
///
/// [localChangeSeq] is advanced by triggers on the four syncable tables
/// (`lib/data/db/sync_capture.dart`) whenever a row is written **by this
/// device**; [lastSyncedSeq] is the value it had when the last successful
/// cycle read the local state. They differ exactly when there are local
/// changes the shared file may not have yet. The pair is an optimization (a
/// cycle started by a local change can skip the network when nothing
/// changed), never a correctness mechanism: what to upload is always decided
/// by comparing rows (ADR-11, D4.3).
///
/// [lastSyncedSeq] starts at `-1`, a value [localChangeSeq] (which starts at
/// `0` and only grows) can never take, so a fresh membership, a restore
/// (D7) or a reset always forces a complete first cycle.
@DataClassName('SyncStateRow')
class SyncState extends Table {
  /// The only allowed value of [id].
  static const int singletonId = 1;

  /// Value of [lastSyncedSeq] meaning "never synced": forces a full cycle.
  static const int neverSynced = -1;

  /// Primary key, pinned to [singletonId] by a check constraint (same pattern
  /// and same reason as `AppSettings.id`).
  IntColumn get id =>
      integer().customConstraint('NOT NULL DEFAULT 1 CHECK (id = 1)')();

  /// Number of local writes captured by the sync triggers. Only grows.
  IntColumn get localChangeSeq => integer().withDefault(const Constant(0))();

  /// [localChangeSeq] as read by the last cycle that completed, or
  /// [neverSynced].
  ///
  /// The default is spelled as a literal because drift copies the expression
  /// into generated code, where [neverSynced] is not in scope.
  IntColumn get lastSyncedSeq => integer().withDefault(const Constant(-1))();

  /// Transport version of the shared file as last read or written by a
  /// completed cycle, or `null` when unknown. Opaque: only compared for
  /// equality (Drive's `File.version` is an int64 serialized as a string).
  TextColumn get lastSeenVersion => text().nullable()();

  /// Transport id of the shared pantry file, or `null` when this device is
  /// not a member of a pantry. Written together with [pantryId], always.
  TextColumn get pantryFileId => text().nullable()();

  /// The `pantryId` the shared file must declare, or `null` when not a
  /// member. A file with another id is refused (ADR-11, D3 step 4).
  TextColumn get pantryId => text().nullable()();

  /// When the last cycle completed successfully, for the UI.
  DateTimeColumn get lastSyncAt => dateTime().nullable()();

  /// When the last *complete* cycle (download and compare) completed. A
  /// complete cycle is forced at least once a day (ADR-11, D4.3), so a change
  /// the counters missed is delayed, never lost.
  DateTimeColumn get lastFullSyncAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
