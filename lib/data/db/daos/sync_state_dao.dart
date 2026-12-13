import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/sync_state.dart';

part 'sync_state_dao.g.dart';

/// Data access for the single-row sync state (ADR-11).
///
/// Every write here is a narrow, named operation on purpose. The membership
/// columns (`pantry_file_id`, `pantry_id`) are always written together, and
/// every change of membership resets the cursors: a cursor of one pantry file
/// is meaningless for another, and keeping one would let the next cycle skip
/// the complete first merge the new membership needs.
@DriftAccessor(tables: [SyncState])
class SyncStateDao extends DatabaseAccessor<AppDatabase>
    with _$SyncStateDaoMixin {
  /// Creates the DAO for [db].
  SyncStateDao(super.db);

  /// Returns the sync state, creating the singleton row if it is missing.
  ///
  /// The row is created by the seed and by the v4→v5 migration; the insert
  /// here is a guard for a database restored from a partial copy, and it is
  /// an `insertOrIgnore` so two concurrent callers cannot conflict.
  Future<SyncStateRow> read() async {
    final existing = await _find();
    if (existing != null) {
      return existing;
    }
    await into(syncState).insert(
      const SyncStateCompanion(id: Value(SyncState.singletonId)),
      mode: InsertMode.insertOrIgnore,
    );
    final created = await _find();
    if (created == null) {
      throw StateError('Failed to create the sync state row.');
    }
    return created;
  }

  Future<SyncStateRow?> _find() => (select(
    syncState,
  )..where((t) => t.id.equals(SyncState.singletonId))).getSingleOrNull();

  /// Watches the sync state, for the UI. Never creates the row.
  Stream<SyncStateRow?> watch() => (select(
    syncState,
  )..where((t) => t.id.equals(SyncState.singletonId))).watchSingleOrNull();

  /// Records this device as a member of the pantry [pantryId], stored in the
  /// transport file [fileId], with cursors reset (never synced).
  Future<void> setMembership({
    required String fileId,
    required String pantryId,
  }) async {
    await read();
    await _write(
      SyncStateCompanion(
        pantryFileId: Value(fileId),
        pantryId: Value(pantryId),
        lastSeenVersion: const Value(null),
        lastSyncedSeq: const Value(SyncState.neverSynced),
        lastFullSyncAt: const Value(null),
      ),
    );
  }

  /// Forgets the membership (ADR-11, D6 "Uscire"): the local data stay as an
  /// autonomous inventory, the cursors are reset.
  Future<void> clearMembership() async {
    await read();
    await _write(
      const SyncStateCompanion(
        pantryFileId: Value(null),
        pantryId: Value(null),
        lastSeenVersion: Value(null),
        lastSyncedSeq: Value(SyncState.neverSynced),
        lastSyncAt: Value(null),
        lastFullSyncAt: Value(null),
      ),
    );
  }

  /// Records a completed cycle: the file is at [version], the local state as
  /// of [seq] is reflected in it, and the cycle ended at [at].
  ///
  /// [complete] marks a cycle that downloaded and compared the whole file,
  /// which resets the "at least once a day" deadline of ADR-11 D4.3.
  Future<void> recordSynced({
    required String version,
    required int seq,
    required DateTime at,
    required bool complete,
  }) async {
    await _write(
      SyncStateCompanion(
        lastSeenVersion: Value(version),
        lastSyncedSeq: Value(seq),
        lastSyncAt: Value(at),
        lastFullSyncAt: complete ? Value(at) : const Value.absent(),
      ),
    );
  }

  /// Rewrites the membership read before a restore and resets the cursors
  /// (ADR-11, D7).
  ///
  /// The restored database may come from another device, from another
  /// pantry, or from before this device joined; the membership is a property
  /// of the device, so it is put back as it was. The cursors describe what the
  /// *previous* database had published, so they are reset: the first cycle
  /// after a restore is a complete one, in which restored rows lose to newer
  /// versions in the file and win only where they are really newer.
  /// `local_change_seq` is left as found: with [SyncState.neverSynced] as
  /// `last_synced_seq` the two can never be equal.
  Future<void> reinstateAfterRestore({
    required String? fileId,
    required String? pantryId,
    required DateTime? lastSyncAt,
  }) async {
    await read();
    await _write(
      SyncStateCompanion(
        pantryFileId: Value(fileId),
        pantryId: Value(fileId == null ? null : pantryId),
        lastSeenVersion: const Value(null),
        lastSyncedSeq: const Value(SyncState.neverSynced),
        lastSyncAt: Value(lastSyncAt),
        lastFullSyncAt: const Value(null),
      ),
    );
  }

  Future<void> _write(SyncStateCompanion changes) async {
    await (update(
      syncState,
    )..where((t) => t.id.equals(SyncState.singletonId))).write(changes);
  }
}
