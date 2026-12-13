/// Applies the shared pantry file to the local database, and computes what
/// the file is missing (ADR-11, D3 step 5, D4.1, D6).
///
/// # Verbatim (D4.1)
///
/// Remote rows are written with a raw `INSERT … ON CONFLICT(id) DO UPDATE`
/// carrying their metadata exactly as they arrive. Nothing here goes through
/// `sync_write.dart` (`syncInsertable`, `insertSyncRow`, `stampSyncMetadata`,
/// `softDeleteRow`, `restoreRow`): those stamp *this* device as the author
/// with a fresh `updated_at`, which would turn every received row into a new
/// local change, and the next upload into a ping-pong. A row is written only
/// when the remote version strictly dominates the local one; an equal key is
/// not written at all.
///
/// Not `INSERT OR REPLACE`: REPLACE deletes the old row first, which fires
/// `ON DELETE` actions — `RESTRICT` from products, and `SET NULL` on
/// `categories.default_location_id`, a silent content change the merge could
/// not see.
///
/// # Foreign keys
///
/// Every apply runs in one transaction with `PRAGMA defer_foreign_keys = ON`
/// (valid inside a transaction, unlike `foreign_keys`), so rows can arrive in
/// any order; `PRAGMA foreign_key_check` runs before the end of the
/// transaction and a violation aborts it whole ([SyncIntegrityException]).
///
/// # What is not materialized
///
/// A remote tombstone or stub for a row this device does not have is not
/// inserted (D3): there is nothing to delete. The one exception is a full
/// tombstone that a row kept or written by the apply **references**: "A
/// deletes category Snack, B adds a product in Snack" converges to a live
/// product in a deleted category (D3), and a device that never had Snack
/// needs the deleted row for the product's foreign key. A stub has no
/// payload and cannot be materialized; writers keep referenced rows out of
/// the stubs ([compactForUpload]) so a well-formed file never needs it.
library;

import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../db/seed/builtin_taxonomies.dart';
import '../db/seed/seed_data.dart';
import 'pantry_payload.dart';
import 'sync_schema.dart';

/// How long a tombstone is kept in full, in the file and locally (ADR-11,
/// D3): older tombstones become stubs in the file and are purged locally.
const Duration tombstoneRetention = Duration(days: 90);

/// The database refused the result of an apply (a foreign key violation):
/// nothing was written.
class SyncIntegrityException implements Exception {
  /// Creates the exception.
  const SyncIntegrityException(this.message);

  /// Which rows violated what.
  final String message;

  @override
  String toString() => 'SyncIntegrityException: $message';
}

/// The outcome of [SyncApplier.merge] and [SyncApplier.replaceWith].
class SyncApplyResult {
  /// Creates a result.
  const SyncApplyResult({
    required this.writtenIds,
    required this.deletedRows,
    required this.needsUpload,
    required this.joinRows,
    required this.localChangeSeq,
    required this.deviceId,
  });

  /// Ids of the rows inserted or updated, per table.
  final Map<String, Set<String>> writtenIds;

  /// Rows inserted or updated, per table.
  Map<String, int> get writtenRows => {
    for (final entry in writtenIds.entries) entry.key: entry.value.length,
  };

  /// Rows hard deleted (replace only), per table.
  final Map<String, int> deletedRows;

  /// Whether some local row strictly dominates its version in the file, or
  /// is missing from it: the file must be rewritten.
  final bool needsUpload;

  /// `join(file, local)`: every local row plus the file's rows this device
  /// does not have, so an upload never drops a row just because this device
  /// never knew it (D3). Not yet compacted: see [compactForUpload].
  final Map<String, List<SyncRow>> joinRows;

  /// `sync_state.local_change_seq` at the end of the apply, in the same
  /// transaction: the local state reflected by [joinRows].
  final int localChangeSeq;

  /// This device's id at the time of the apply, the `writtenBy` of an
  /// upload.
  final String deviceId;

  /// Tables that changed and must be notified to drift's stream queries.
  Set<String> get changedTables => {
    for (final entry in writtenIds.entries)
      if (entry.value.isNotEmpty) entry.key,
    for (final entry in deletedRows.entries)
      if (entry.value > 0) entry.key,
  };
}

/// Reads and writes synced rows of an [AppDatabase] for the sync engine.
class SyncApplier {
  /// Creates an applier over [_db].
  SyncApplier(this._db);

  final AppDatabase _db;

  /// Every synced row of the local database, payload columns only, per table
  /// then id.
  Future<Map<String, Map<String, SyncRow>>> readLocalRows() async {
    final result = <String, Map<String, SyncRow>>{};
    for (final spec in syncTables) {
      final rows = await _db.customSelect('SELECT * FROM ${spec.name}').get();
      result[spec.name] = {
        for (final row in rows)
          row.data['id']! as String: payloadRowFrom(spec, row.data),
      };
    }
    return result;
  }

  /// Merges [remote] into the local database (D3 step 5): every remote row
  /// that strictly dominates its local version is written verbatim.
  Future<SyncApplyResult> merge(PantryPayload remote) {
    return _db.transaction(() async {
      await _db.customStatement('PRAGMA defer_foreign_keys = ON');
      final local = await readLocalRows();
      final written = await _applyPlan(remote, local, force: false);
      return _finish(remote, written: written, deleted: const {});
    });
  }

  /// Replaces the local inventory with [remote] ("Sostituisci", D6).
  ///
  /// Local products, categories and locations are deleted **physically**,
  /// without tombstones — there is nothing to propagate: the resulting state
  /// is the file's — and the file's rows are inserted, in one transaction
  /// with deferred foreign keys. Deleted in FK order (products, categories,
  /// locations): `RESTRICT` is checked immediately even when foreign keys
  /// are deferred, and deleting categories before locations means no
  /// `SET NULL` ever fires.
  ///
  /// `status_rules` are not deleted and re-inserted but overwritten in place
  /// with the file's version, so the per-device `threshold_days` survives;
  /// rules the file does not have are deleted.
  Future<SyncApplyResult> replaceWith(PantryPayload remote) {
    return _db.transaction(() async {
      await _db.customStatement('PRAGMA defer_foreign_keys = ON');
      final deleted = <String, int>{};
      for (final spec in syncTables.reversed) {
        if (spec.name == statusRulesSpec.name) {
          continue;
        }
        deleted[spec.name] = await _db.customUpdate('DELETE FROM ${spec.name}');
      }
      final remoteRuleIds = remote.rowsById(statusRulesSpec.name).keys.toSet();
      final local = await readLocalRows();
      var rulesDeleted = 0;
      for (final id in local[statusRulesSpec.name]!.keys) {
        if (!remoteRuleIds.contains(id)) {
          rulesDeleted += await _db.customUpdate(
            'DELETE FROM ${statusRulesSpec.name} WHERE id = ?',
            variables: [Variable<String>(id)],
          );
        }
      }
      deleted[statusRulesSpec.name] = rulesDeleted;
      final written = await _applyPlan(
        remote,
        await readLocalRows(),
        force: true,
      );
      // Built-ins the file lacks — a pantry written only by older versions
      // of the app, before a built-in was added — are put back as the seed
      // makes them: the app relies on them (`cat_other` is the fallback
      // category of every scanned product), and the next open would re-seed
      // them anyway. They are then missing from the file, so they get
      // uploaded like on any other device.
      final settings = await _db.appSettingsDao.ensureSettings();
      await seedBuiltInData(_db, deviceId: settings.deviceId);
      final reseeded = await readLocalRows();
      for (final spec in syncTables) {
        final ids = written[spec.name]!;
        for (final id in reseeded[spec.name]!.keys) {
          if (!remote.rowsById(spec.name).containsKey(id)) {
            ids.add(id);
          }
        }
      }
      return _finish(remote, written: written, deleted: deleted);
    });
  }

  /// Decides and performs the writes for [remote] against [local].
  ///
  /// With [force] (replace), a remote version is written whenever it differs
  /// from the local one, not only when it dominates it.
  Future<Map<String, Set<String>>> _applyPlan(
    PantryPayload remote,
    Map<String, Map<String, SyncRow>> local, {
    required bool force,
  }) async {
    // The state each local row will have after the apply, used to find the
    // tombstones that must be materialized because something references them.
    final finalRows = <String, Map<String, SyncRow>>{
      for (final spec in syncTables) spec.name: {...local[spec.name]!},
    };
    final upserts = <String, List<SyncRow>>{
      for (final spec in syncTables) spec.name: <SyncRow>[],
    };
    final stubUpdates = <String, List<SyncRow>>{
      for (final spec in syncTables) spec.name: <SyncRow>[],
    };
    final candidates = <String, Map<String, SyncRow>>{
      for (final spec in syncTables) spec.name: <String, SyncRow>{},
    };

    for (final spec in syncTables) {
      for (final row in remote.rows[spec.name]!) {
        final id = row['id']! as String;
        final mine = local[spec.name]![id];
        if (mine == null) {
          if (isStub(row)) {
            continue;
          }
          if (isTombstone(row)) {
            candidates[spec.name]![id] = row;
            continue;
          }
          upserts[spec.name]!.add(row);
          finalRows[spec.name]![id] = row;
          continue;
        }
        final theirs = SyncRowKey.of(spec, row);
        final ours = SyncRowKey.of(spec, mine);
        final wins = force ? theirs != ours : theirs > ours;
        if (!wins) {
          continue;
        }
        if (isStub(row)) {
          stubUpdates[spec.name]!.add(row);
          finalRows[spec.name]![id] = {...mine, ...row};
        } else {
          upserts[spec.name]!.add(row);
          finalRows[spec.name]![id] = row;
        }
      }
    }

    // Materialize the referenced tombstones, children before parents so that
    // a category tombstone materialized for a product can in turn pull in the
    // location it points to.
    for (final spec in syncTables.reversed) {
      final pending = candidates[spec.name]!;
      if (pending.isEmpty) {
        continue;
      }
      final referenced = _referencedIds(spec.name, finalRows);
      for (final entry in pending.entries) {
        if (referenced.contains(entry.key)) {
          upserts[spec.name]!.add(entry.value);
          finalRows[spec.name]![entry.key] = entry.value;
        }
      }
    }

    final written = <String, Set<String>>{};
    for (final spec in syncTables) {
      final ids = written[spec.name] = <String>{};
      for (final row in upserts[spec.name]!) {
        await _upsert(spec, row);
        ids.add(row['id']! as String);
      }
      for (final row in stubUpdates[spec.name]!) {
        await _applyStub(spec, row);
        ids.add(row['id']! as String);
      }
    }
    return written;
  }

  Future<SyncApplyResult> _finish(
    PantryPayload remote, {
    required Map<String, Set<String>> written,
    required Map<String, int> deleted,
  }) async {
    final violations = await _db.customSelect('PRAGMA foreign_key_check').get();
    if (violations.isNotEmpty) {
      final first = violations.first.data;
      throw SyncIntegrityException(
        '${violations.length} foreign key violation(s), first: '
        '${first['table']} rowid ${first['rowid']} -> ${first['parent']}',
      );
    }

    final after = await readLocalRows();
    var needsUpload = false;
    final join = <String, List<SyncRow>>{};
    for (final spec in syncTables) {
      final theirs = remote.rowsById(spec.name);
      final mine = after[spec.name]!;
      final rows = <SyncRow>[];
      for (final row in mine.values) {
        rows.add(row);
        final remoteRow = theirs[row['id']];
        if (remoteRow == null ||
            SyncRowKey.of(spec, row) > SyncRowKey.of(spec, remoteRow)) {
          needsUpload = true;
        }
      }
      for (final entry in theirs.entries) {
        if (!mine.containsKey(entry.key)) {
          rows.add(entry.value);
        }
      }
      join[spec.name] = rows;
    }

    final seq = await _db
        .customSelect('SELECT local_change_seq FROM sync_state WHERE id = 1')
        .getSingleOrNull();
    final settings = await _db
        .customSelect('SELECT device_id FROM app_settings WHERE id = 1')
        .getSingle();
    return SyncApplyResult(
      writtenIds: written,
      deletedRows: deleted,
      needsUpload: needsUpload,
      joinRows: join,
      localChangeSeq: seq?.read<int>('local_change_seq') ?? 0,
      deviceId: settings.read<String>('device_id'),
    );
  }

  /// Writes [row] verbatim: every payload column on insert, every payload
  /// column but `id` on conflict. Device-local columns are never in the
  /// `SET` list; on insert they take the device's default for that row.
  Future<void> _upsert(SyncTableSpec spec, SyncRow row) async {
    final columns = spec.payloadColumnNames;
    final local = _deviceLocalDefaults(spec, row);
    final insertColumns = [...columns, ...local.keys];
    final placeholders = List.filled(insertColumns.length, '?').join(', ');
    final assignments = [
      for (final column in columns)
        if (column != 'id') '$column = excluded.$column',
    ].join(', ');
    await _db.customStatement(
      'INSERT INTO ${spec.name} (${insertColumns.join(', ')}) '
      'VALUES ($placeholders) '
      'ON CONFLICT(id) DO UPDATE SET $assignments',
      <Object?>[for (final column in columns) row[column], ...local.values],
    );
  }

  /// Applies the stub [row] to the existing local row: metadata and tombstone
  /// only, the local payload is kept (the stub has none). The result has the
  /// same key as the stub, since a tombstone's canonical content is only
  /// `{id, deleted_at}`.
  Future<void> _applyStub(SyncTableSpec spec, SyncRow row) async {
    await _db.customStatement(
      'UPDATE ${spec.name} SET updated_at = ?, deleted_at = ?, '
      'sync_version = ?, source_device_id = ? WHERE id = ?',
      <Object?>[
        row['updated_at'],
        row['deleted_at'],
        row['sync_version'],
        row['source_device_id'],
        row['id'],
      ],
    );
  }

  /// Values of the device-local columns for a row inserted from the file.
  ///
  /// Only `status_rules.threshold_days` today: the built-in definition's
  /// threshold for a built-in rule (in practice always present locally,
  /// since the seed runs on every open), the column default otherwise.
  static Map<String, Object?> _deviceLocalDefaults(
    SyncTableSpec spec,
    SyncRow row,
  ) {
    if (spec.name != statusRulesSpec.name) {
      return const {};
    }
    final builtIn = builtInStatusRules
        .where((rule) => rule.id == row['id'])
        .firstOrNull;
    return {'threshold_days': builtIn?.thresholdDays ?? 0};
  }

  /// Ids of [table] referenced by any row of [rows].
  static Set<String> _referencedIds(
    String table,
    Map<String, Map<String, SyncRow>> rows, {
    bool Function(SyncRow row)? include,
  }) {
    final ids = <String>{};
    for (final spec in syncTables) {
      for (final reference in spec.references) {
        if (reference.table != table) {
          continue;
        }
        for (final row in rows[spec.name]!.values) {
          if (include != null && !include(row)) {
            continue;
          }
          final value = row[reference.column];
          if (value is String) {
            ids.add(value);
          }
        }
      }
    }
    return ids;
  }

  /// Purges the local tombstones older than [cutoff] (ADR-11, D3), in FK
  /// order: products; then categories no product references; then locations
  /// no product **and no category** references (`categories.default_location_id`
  /// is `ON DELETE SET NULL`: purging a referenced location would modify a
  /// category without stamping it, a content change invisible to the merge).
  /// `status_rules` have no referrers.
  ///
  /// With [reflectedIn] (a member), a tombstone is purged only if that
  /// version of the file holds it with the **same key** — full or as a stub —
  /// so the file keeps the deletion for the devices that still have the row
  /// alive. Without it (no membership), the age alone decides.
  ///
  /// Rows in [keep] (per table) are not purged: the engine passes the rows
  /// the same cycle has just applied, so a tombstone is purged only once it
  /// was already here, identical, before the download that reflects it — it
  /// survived in the file across two of this device's reads, which narrows
  /// the window in which a concurrent overwrite could drop it from the file
  /// right after this device let go of it.
  ///
  /// Returns the purged count per table. Hard deletes: not counted as local
  /// changes (no trigger), not something to publish.
  Future<Map<String, int>> purgeTombstones({
    required DateTime cutoff,
    PantryPayload? reflectedIn,
    Map<String, Set<String>> keep = const {},
  }) {
    final cutoffSeconds = cutoff.millisecondsSinceEpoch ~/ 1000;
    return _db.transaction(() async {
      final local = await readLocalRows();
      final purged = <String, int>{};
      for (final spec in syncTables.reversed) {
        final reflected = reflectedIn?.rowsById(spec.name);
        // References from rows that survive this pass, checked in memory to
        // pick candidates and again in SQL as the guard that makes a RESTRICT
        // or SET NULL impossible whatever the bookkeeping says.
        final referenced = _referencedIds(spec.name, local);
        var count = 0;
        for (final row in local[spec.name]!.values.toList()) {
          final id = row['id']! as String;
          if (!isTombstone(row) ||
              (row['updated_at']! as int) >= cutoffSeconds ||
              referenced.contains(id) ||
              (keep[spec.name]?.contains(id) ?? false)) {
            continue;
          }
          if (reflected != null) {
            final inFile = reflected[id];
            if (inFile == null ||
                SyncRowKey.of(spec, inFile) != SyncRowKey.of(spec, row)) {
              continue;
            }
          }
          final deleted = await _db.customUpdate(
            'DELETE FROM ${spec.name} WHERE id = ? AND deleted_at IS NOT NULL '
            'AND updated_at < ?${_notReferencedGuard(spec.name)}',
            variables: [Variable<String>(id), Variable<int>(cutoffSeconds)],
          );
          if (deleted > 0) {
            local[spec.name]!.remove(id);
            count += deleted;
          }
        }
        purged[spec.name] = count;
      }
      return purged;
    });
  }

  static String _notReferencedGuard(String table) {
    final guards = StringBuffer();
    for (final spec in syncTables) {
      for (final reference in spec.references) {
        if (reference.table == table) {
          guards.write(
            ' AND NOT EXISTS (SELECT 1 FROM ${spec.name} '
            'WHERE ${spec.name}.${reference.column} = $table.id)',
          );
        }
      }
    }
    return guards.toString();
  }
}

/// Turns the old tombstones of [rows] into stubs for the file (ADR-11, D3).
///
/// A tombstone whose `updated_at` is older than [cutoff] keeps only its id,
/// metadata and `deleted_at`, and stays in the file forever: a device offline
/// for a year with the row still alive must still learn it was deleted.
///
/// A tombstone **referenced** by a full row of the output is kept in full:
/// a device that never had it may have to materialize it to satisfy the
/// foreign key of the row referencing it, and a stub has no payload to
/// materialize. Children are compacted first (products, then categories,
/// then locations), so a reference from a row that is itself becoming a stub
/// does not keep its parent full.
Map<String, List<SyncRow>> compactForUpload(
  Map<String, List<SyncRow>> rows, {
  required DateTime cutoff,
}) {
  final cutoffSeconds = cutoff.millisecondsSinceEpoch ~/ 1000;
  final result = <String, List<SyncRow>>{
    for (final spec in syncTables) spec.name: [...?rows[spec.name]],
  };
  for (final spec in syncTables.reversed) {
    final byTable = <String, Map<String, SyncRow>>{
      for (final s in syncTables)
        s.name: {for (final r in result[s.name]!) r['id']! as String: r},
    };
    final referenced = SyncApplier._referencedIds(
      spec.name,
      byTable,
      include: (row) => !isStub(row),
    );
    result[spec.name] = [
      for (final row in result[spec.name]!)
        if (isTombstone(row) &&
            !isStub(row) &&
            (row['updated_at']! as int) < cutoffSeconds &&
            !referenced.contains(row['id']))
          stubOf(row)
        else
          row,
    ];
  }
  return result;
}
