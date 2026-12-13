/// The shared-pantry sync engine (ADR-11, D3, D4, D6).
///
/// One instance per open `AppDatabase`. It owns the cycle and the membership
/// operations; *when* to run a cycle (debounce on local changes, resume,
/// periodic, the 60-second verification after an upload, the flush on
/// background) is the job of the scheduler of task C5, and *how* the file is
/// reached is the [SyncTransport] of task C4. Neither shows any UI.
///
/// # The cycle (D3)
///
/// 1. Started by a local change and `local_change_seq == last_synced_seq`:
///    done, no network.
/// 2. Fetch the file's version. Equal to `last_seen_version` and no local
///    changes: done, one metadata call.
/// 3. Download; if the version moved during the download, once more. The
///    version recorded is the one observed *before* the download that
///    produced the content: the content is at least that new, so recording
///    it can cost a redundant download, never a skipped one.
/// 4. Validate format, `payloadVersion`, expected `pantryId` and rows. On
///    failure stop, writing nothing locally or remotely.
/// 5. In one transaction with deferred FKs ([SyncApplier.merge]): apply
///    every remote row that wins, compute `needsUpload`, read
///    `local_change_seq`. An FK violation rolls everything back.
/// 6. If `needsUpload`, upload `join(file, local)`; record the version the
///    upload returned. Otherwise record the downloaded version. Either way
///    `last_synced_seq` becomes the sequence read in step 5. Cursors move
///    **only** after the cycle succeeded: a failed upload leaves them, so the
///    next cycle redoes the work.
///
/// A complete cycle (steps 3–6 even when nothing seems to have changed) is
/// forced at least once every [fullCycleInterval] (D4.3): the counter is an
/// optimization, and a change it missed is delayed, never lost.
///
/// # Termination
///
/// After step 5 the local database dominates the file row by row, and an
/// upload happens only if it dominates it *strictly*: each upload makes the
/// file grow strictly in the total order, so devices without new changes
/// stop writing. Remote rows are applied verbatim and carry their writer's
/// device id, so applying them is never counted as a local change (D4.1,
/// D4.2): no ping-pong.
///
/// # Concurrency
///
/// Every operation runs through the [SyncGate]: one at a time, and none while
/// a restore holds the gate. Calls to [sync] that arrive while a cycle runs
/// share **one** follow-up cycle, which starts after it with the strongest
/// trigger requested: a change made during a cycle may postdate what that
/// cycle read, so callers are not simply handed the running cycle's result.
library;

import 'dart:async';

import 'package:drift/drift.dart' show TableUpdate;
import 'package:uuid/uuid.dart';

import '../../core/result.dart';
import '../db/app_database.dart';
import '../db/seed/builtin_ids.dart';
import 'pantry_payload.dart';
import 'sync_applier.dart';
import 'sync_gate.dart';
import 'sync_schema.dart';
import 'sync_transport.dart';

/// Why a sync operation did not complete.
///
/// Carried as `Failure.cause`, like `BackupFailureReason`.
enum SyncFailureReason {
  /// A restore holds the sync gate; nothing ran. Not an error to show.
  suspended,

  /// The device is not a member of a pantry; nothing to sync.
  notMember,

  /// Creating or joining a pantry while already a member: leave first.
  alreadyMember,

  /// The file was written by a newer app (`payloadVersion` too high): sync
  /// pauses, "update the app". Nothing is applied or written.
  payloadTooNew,

  /// The file is not a valid pantry file. Nothing is applied or written.
  invalidFile,

  /// The file belongs to another pantry than this device's.
  wrongPantry,

  /// The file is gone for this account (deleted by its owner, D6): sync
  /// pauses, local data intact.
  notFound,

  /// Access to the file was revoked (D6): sync pauses, local data intact.
  accessDenied,

  /// Google must be reconnected from the UI; no prompt was shown.
  authorizationRequired,

  /// Transient transport failure; the next cycle retries.
  network,

  /// Applying the file would break a foreign key: nothing was written.
  integrity,

  /// Anything else.
  unexpected,
}

/// What started a cycle, from the weakest to the strongest.
enum SyncTrigger {
  /// A local write (debounced by the scheduler). When the change counter
  /// says nothing changed since the last cycle, no network at all (step 1).
  localChange,

  /// Resume, periodic check, the verification after an upload: one metadata
  /// call when neither side changed (step 2).
  remoteCheck,

  /// Always download and compare (D4.3).
  full,
}

/// What a successful operation did.
class SyncReport {
  /// Creates a report.
  const SyncReport({
    this.usedNetwork = false,
    this.compared = false,
    this.appliedRows = 0,
    this.deletedRows = 0,
    this.uploaded = false,
    this.uploadPending = false,
    this.purgedRows = 0,
  });

  /// Whether the transport was called at all.
  final bool usedNetwork;

  /// Whether the file was downloaded and compared (a complete cycle).
  final bool compared;

  /// Remote rows written into the local database.
  final int appliedRows;

  /// Local rows deleted by a "replace" join.
  final int deletedRows;

  /// Whether the file was rewritten. The scheduler (C5) follows an upload
  /// with a verification cycle after 60 seconds (D3 step 6), to catch a
  /// concurrent writer that overwrote it.
  final bool uploaded;

  /// After a join: the local merge succeeded but the upload did not. The
  /// membership is recorded with reset cursors, so the next cycle uploads.
  final bool uploadPending;

  /// Local tombstones purged at the end of the cycle.
  final int purgedRows;

  @override
  String toString() =>
      'SyncReport(network: $usedNetwork, compared: $compared, '
      'applied: $appliedRows, deleted: $deletedRows, uploaded: $uploaded, '
      'uploadPending: $uploadPending, purged: $purgedRows)';
}

/// This device's membership, as recorded in `sync_state`.
class SyncMembership {
  /// Creates a membership.
  const SyncMembership({
    required this.fileId,
    required this.pantryId,
    this.lastSyncAt,
  });

  /// Transport id of the shared file (the invitation code, D6).
  final String fileId;

  /// Identity of the pantry.
  final String pantryId;

  /// When the last cycle completed.
  final DateTime? lastSyncAt;
}

/// How to join a pantry when the device already has data (D6).
///
/// There is deliberately no default: the two choices are irreversible in
/// opposite directions, so the UI must ask whenever
/// [JoinPreview.requiresChoice] is true.
enum JoinMode {
  /// "Unisci": the device's rows are merged into the pantry and become
  /// visible to every member.
  merge,

  /// "Sostituisci": the local inventory is replaced by the pantry's. The UI
  /// requires a successful backup, or an explicit "without backup"
  /// confirmation, before calling it.
  replace,
}

/// What joining a pantry would involve, for the join dialog (D6).
class JoinPreview {
  /// Creates a preview.
  const JoinPreview({
    required this.fileId,
    required this.pantryId,
    required this.remoteProducts,
    required this.remoteCategories,
    required this.remoteLocations,
    required this.localProducts,
    required this.localCategories,
    required this.localLocations,
    required this.localModifiedBuiltIns,
  });

  /// The file to join.
  final String fileId;

  /// The pantry it holds.
  final String pantryId;

  /// Live products in the pantry.
  final int remoteProducts;

  /// Live user-created categories in the pantry.
  final int remoteCategories;

  /// Live user-created locations in the pantry.
  final int remoteLocations;

  /// Live products on this device.
  final int localProducts;

  /// Live user-created categories on this device.
  final int localCategories;

  /// Live user-created locations on this device.
  final int localLocations;

  /// Built-in rows modified on this device (renamed, for instance): merging
  /// would publish those modifications too.
  final int localModifiedBuiltIns;

  /// Whether the user must choose between [JoinMode.merge] and
  /// [JoinMode.replace]. False only when the device holds nothing but
  /// untouched built-ins: then it simply merges (D6).
  bool get requiresChoice =>
      localProducts + localCategories + localLocations + localModifiedBuiltIns >
      0;
}

/// Observable state of the engine, for the UI (C5).
class SyncStatus {
  /// Creates a status.
  const SyncStatus({this.running = false, this.lastResult, this.lastRunAt});

  /// Whether an operation is in progress.
  final bool running;

  /// The result of the last operation that ran (suspended calls excluded).
  final Result<SyncReport>? lastResult;

  /// When [lastResult] was produced.
  final DateTime? lastRunAt;

  /// The reason of the last failure, or `null` after a success. A
  /// [SyncFailureReason.payloadTooNew], [SyncFailureReason.notFound] or
  /// [SyncFailureReason.accessDenied] here means the sync is paused.
  SyncFailureReason? get failure {
    final cause = lastResult?.failureOrNull?.cause;
    return cause is SyncFailureReason ? cause : null;
  }
}

/// See the library documentation.
class SyncEngine {
  /// Creates an engine over [database], reaching the file through
  /// [transport]. [gate] must be the process-wide gate the restore uses.
  SyncEngine({
    required AppDatabase database,
    required this.transport,
    required this.gate,
    DateTime Function()? clock,
    this.fullCycleInterval = const Duration(days: 1),
  }) : _db = database,
       _clock = clock ?? DateTime.now,
       _applier = SyncApplier(database);

  final AppDatabase _db;

  /// Where the shared file lives.
  final SyncTransport transport;

  /// The process-wide gate shared with the restore.
  final SyncGate gate;

  final DateTime Function() _clock;
  final SyncApplier _applier;

  /// Maximum time between two complete cycles (D4.3).
  final Duration fullCycleInterval;

  final StreamController<SyncStatus> _statusController =
      StreamController<SyncStatus>.broadcast();
  SyncStatus _status = const SyncStatus();

  Future<Result<SyncReport>>? _inFlight;
  Future<Result<SyncReport>>? _followUp;
  SyncTrigger? _followUpTrigger;

  /// The file version last refused by validation, so an unchanged invalid or
  /// too-new file is not downloaded again on every cycle. In memory on
  /// purpose: after a restart — typically after updating the app — the file
  /// is examined again.
  ({String fileId, String version, Failure failure})? _refused;

  /// The current status.
  SyncStatus get status => _status;

  /// Status changes. Broadcast; emits on every change after subscription.
  Stream<SyncStatus> get statusChanges => _statusController.stream;

  /// This device's membership, or `null` when it is not in a pantry.
  Future<SyncMembership?> readMembership() async {
    final state = await _db.syncStateDao.read();
    final fileId = state.pantryFileId;
    final pantryId = state.pantryId;
    if (fileId == null || pantryId == null) {
      return null;
    }
    return SyncMembership(
      fileId: fileId,
      pantryId: pantryId,
      lastSyncAt: state.lastSyncAt,
    );
  }

  /// Runs a sync cycle (see the library documentation).
  ///
  /// Never throws: every failure is a `Result.failure` whose cause is a
  /// [SyncFailureReason].
  Future<Result<SyncReport>> sync({
    SyncTrigger trigger = SyncTrigger.remoteCheck,
  }) {
    final inFlight = _inFlight;
    if (inFlight == null) {
      return _launch(trigger);
    }
    final previous = _followUpTrigger;
    _followUpTrigger = previous == null || trigger.index > previous.index
        ? trigger
        : previous;
    return _followUp ??= inFlight.then((_) {
      final followUpTrigger = _followUpTrigger!;
      _followUp = null;
      _followUpTrigger = null;
      return _launch(followUpTrigger);
    });
  }

  Future<Result<SyncReport>> _launch(SyncTrigger trigger) {
    final future = _guarded(() => _cycle(trigger));
    _inFlight = future;
    unawaited(
      future.whenComplete(() {
        if (identical(_inFlight, future)) {
          _inFlight = null;
        }
      }),
    );
    return future;
  }

  /// Creates a new pantry from the current local state (D6 "Creare"), with
  /// metadata verbatim, and records the membership.
  ///
  /// If the file is created but recording the membership fails, the file is
  /// orphaned on the transport: harmless, and a retry creates another.
  Future<Result<SyncReport>> createPantry() {
    return _guarded(() async {
      if (await readMembership() != null) {
        return _fail(SyncFailureReason.alreadyMember, 'already a member');
      }
      final now = _clock();
      final pantryId = const Uuid().v4();
      final local = await _readForUpload();
      final content = PantryPayloadCodec.encode(
        PantryPayload(
          pantryId: pantryId,
          writtenBy: local.deviceId,
          writtenAt: _seconds(now),
          rows: compactForUpload(local.rows, cutoff: _retentionCutoff(now)),
        ),
      );
      final created = await transport.create(content);
      await _db.transaction(() async {
        await _db.syncStateDao.setMembership(
          fileId: created.fileId,
          pantryId: pantryId,
        );
        await _db.syncStateDao.recordSynced(
          version: created.version,
          seq: local.localChangeSeq,
          at: now,
          complete: true,
        );
      });
      return const Result.success(
        SyncReport(usedNetwork: true, compared: true, uploaded: true),
      );
    });
  }

  /// Downloads and validates the pantry file [fileId] and describes what
  /// joining it would involve (D6). Writes nothing.
  Future<Result<JoinPreview>> previewJoin(String fileId) async {
    final result = await gate.run(() async {
      try {
        if (await readMembership() != null) {
          return Result<JoinPreview>.failure(
            _failure(SyncFailureReason.alreadyMember, 'already a member'),
          );
        }
        final version = await transport.fetchVersion(fileId);
        final read = await _readConsistently(fileId, version);
        final remote = PantryPayloadCodec.decode(read.content);
        final local = await _applier.readLocalRows();
        return Result.success(_preview(fileId, remote, local));
      } on Object catch (e) {
        return Result<JoinPreview>.failure(_failureFrom(e));
      }
    });
    return result ??
        Result<JoinPreview>.failure(
          _failure(SyncFailureReason.suspended, 'a restore is in progress'),
        );
  }

  /// Joins the pantry stored in [fileId] (D6 "Unirsi").
  ///
  /// The file is downloaded and validated again (a preview may be stale),
  /// then, in **one** transaction, merged or replaced according to [mode] and
  /// the membership recorded with reset cursors. If the merge left rows the
  /// file does not have, they are uploaded; should that upload fail, the
  /// result is still a success with [SyncReport.uploadPending], and the next
  /// cycle (a complete one, the cursors being reset) uploads them.
  Future<Result<SyncReport>> join(String fileId, {required JoinMode mode}) {
    return _guarded(() async {
      if (await readMembership() != null) {
        return _fail(SyncFailureReason.alreadyMember, 'already a member');
      }
      final now = _clock();
      final version = await transport.fetchVersion(fileId);
      final read = await _readConsistently(fileId, version);
      final remote = PantryPayloadCodec.decode(read.content);

      final applied = await _db.transaction(() async {
        final result = switch (mode) {
          JoinMode.merge => await _applier.merge(remote),
          JoinMode.replace => await _applier.replaceWith(remote),
        };
        await _db.syncStateDao.setMembership(
          fileId: fileId,
          pantryId: remote.pantryId,
        );
        return result;
      });
      _notify(applied.changedTables);
      final appliedRows = _sum(applied.writtenRows);
      final deletedRows = _sum(applied.deletedRows);

      if (!applied.needsUpload) {
        await _db.syncStateDao.recordSynced(
          version: read.version,
          seq: applied.localChangeSeq,
          at: now,
          complete: true,
        );
        return Result.success(
          SyncReport(
            usedNetwork: true,
            compared: true,
            appliedRows: appliedRows,
            deletedRows: deletedRows,
          ),
        );
      }
      try {
        final uploadedVersion = await _upload(
          fileId,
          remote.pantryId,
          applied,
          now,
        );
        await _db.syncStateDao.recordSynced(
          version: uploadedVersion,
          seq: applied.localChangeSeq,
          at: now,
          complete: true,
        );
        return Result.success(
          SyncReport(
            usedNetwork: true,
            compared: true,
            appliedRows: appliedRows,
            deletedRows: deletedRows,
            uploaded: true,
          ),
        );
      } on SyncTransportException {
        return Result.success(
          SyncReport(
            usedNetwork: true,
            compared: true,
            appliedRows: appliedRows,
            deletedRows: deletedRows,
            uploadPending: true,
          ),
        );
      }
    });
  }

  /// Leaves the pantry (D6 "Uscire"): the membership is forgotten, the data
  /// stay as an autonomous inventory with their own metadata. Nothing is
  /// written to the file.
  Future<Result<SyncReport>> leave() {
    return _guarded(() async {
      await _db.syncStateDao.clearMembership();
      _refused = null;
      return const Result.success(SyncReport());
    });
  }

  /// Purges the local tombstones older than [tombstoneRetention] on a device
  /// that is **not** a member (D3): without a shared file there is nobody to
  /// tell, so age alone decides. A member purges at the end of its cycles,
  /// and only what the file already reflects; for a member this is a no-op.
  Future<Result<SyncReport>> purgeLocalTombstones() {
    return _guarded(() async {
      if (await readMembership() != null) {
        return const Result.success(SyncReport());
      }
      final purged = await _applier.purgeTombstones(
        cutoff: _retentionCutoff(_clock()),
      );
      _notify(_changed(purged));
      return Result.success(SyncReport(purgedRows: _sum(purged)));
    });
  }

  /// Releases the status stream. Operations already started still complete.
  void dispose() {
    unawaited(_statusController.close());
  }

  Future<Result<SyncReport>> _cycle(SyncTrigger trigger) async {
    final state = await _db.syncStateDao.read();
    final fileId = state.pantryFileId;
    final pantryId = state.pantryId;
    if (fileId == null || pantryId == null) {
      return _fail(SyncFailureReason.notMember, 'not a member of a pantry');
    }
    final now = _clock();
    final lastFull = state.lastFullSyncAt;
    final complete =
        trigger == SyncTrigger.full ||
        lastFull == null ||
        now.difference(lastFull) >= fullCycleInterval;
    final localChanges = state.localChangeSeq != state.lastSyncedSeq;

    // Step 1.
    if (trigger == SyncTrigger.localChange && !complete && !localChanges) {
      return const Result.success(SyncReport());
    }

    // Step 2.
    final version = await transport.fetchVersion(fileId);
    if (!complete && !localChanges && version == state.lastSeenVersion) {
      return const Result.success(SyncReport(usedNetwork: true));
    }
    final refused = _refused;
    if (refused != null &&
        refused.fileId == fileId &&
        refused.version == version) {
      return Result.failure(refused.failure);
    }

    // Steps 3 and 4.
    final read = await _readConsistently(fileId, version);
    final PantryPayload remote;
    try {
      remote = PantryPayloadCodec.decode(
        read.content,
        expectedPantryId: pantryId,
      );
    } on PantryPayloadException catch (e) {
      final failure = _failureFrom(e);
      _refused = (fileId: fileId, version: read.version, failure: failure);
      return Result.failure(failure);
    }
    _refused = null;

    // Step 5.
    final applied = await _applier.merge(remote);
    _notify(applied.changedTables);

    // Step 6.
    var recordedVersion = read.version;
    if (applied.needsUpload) {
      recordedVersion = await _upload(fileId, pantryId, applied, now);
    }
    await _db.syncStateDao.recordSynced(
      version: recordedVersion,
      seq: applied.localChangeSeq,
      at: now,
      complete: true,
    );

    // Purge only what the file *as read* already holds, and only in a cycle
    // that did not have to upload: a tombstone known to the file solely
    // through this device's own upload could still be lost to a concurrent
    // writer overwriting it, and purging it here as well would leave the
    // deletion nowhere. The next quiet cycle purges it. For the same reason
    // the rows this cycle has just applied wait for the next one (see
    // `SyncApplier.purgeTombstones`).
    var purged = const <String, int>{};
    if (!applied.needsUpload) {
      purged = await _applier.purgeTombstones(
        cutoff: _retentionCutoff(now),
        reflectedIn: remote,
        keep: applied.writtenIds,
      );
      _notify(_changed(purged));
    }

    return Result.success(
      SyncReport(
        usedNetwork: true,
        compared: true,
        appliedRows: _sum(applied.writtenRows),
        uploaded: applied.needsUpload,
        purgedRows: _sum(purged),
      ),
    );
  }

  Future<String> _upload(
    String fileId,
    String pantryId,
    SyncApplyResult applied,
    DateTime now,
  ) {
    final content = PantryPayloadCodec.encode(
      PantryPayload(
        pantryId: pantryId,
        writtenBy: applied.deviceId,
        writtenAt: _seconds(now),
        rows: compactForUpload(applied.joinRows, cutoff: _retentionCutoff(now)),
      ),
    );
    return transport.upload(fileId, content);
  }

  /// Downloads [fileId] knowing it was at [version] just before, and returns
  /// the content with the version it is known to be at least as new as.
  Future<({String content, String version})> _readConsistently(
    String fileId,
    String version,
  ) async {
    var before = version;
    for (var attempt = 0; ; attempt++) {
      final content = await transport.download(fileId);
      final after = await transport.fetchVersion(fileId);
      if (after == before || attempt >= 1) {
        return (content: content, version: before);
      }
      before = after;
    }
  }

  Future<
    ({Map<String, List<SyncRow>> rows, int localChangeSeq, String deviceId})
  >
  _readForUpload() {
    return _db.transaction(() async {
      final local = await _applier.readLocalRows();
      final state = await _db.syncStateDao.read();
      final settings = await _db.appSettingsDao.ensureSettings();
      return (
        rows: {
          for (final spec in syncTables)
            spec.name: local[spec.name]!.values.toList(),
        },
        localChangeSeq: state.localChangeSeq,
        deviceId: settings.deviceId,
      );
    });
  }

  JoinPreview _preview(
    String fileId,
    PantryPayload remote,
    Map<String, Map<String, SyncRow>> local,
  ) {
    int live(Iterable<SyncRow> rows, {bool userOnly = false}) => rows
        .where(
          (row) => !isTombstone(row) && (!userOnly || row['is_built_in'] == 0),
        )
        .length;
    var modifiedBuiltIns = 0;
    for (final spec in syncTables) {
      for (final row in local[spec.name]!.values) {
        if (row['is_built_in'] == 1 &&
            row['source_device_id'] != kBuiltInSourceDeviceId) {
          modifiedBuiltIns++;
        }
      }
    }
    return JoinPreview(
      fileId: fileId,
      pantryId: remote.pantryId,
      remoteProducts: live(remote.rows[productItemsSpec.name]!),
      remoteCategories: live(remote.rows[categoriesSpec.name]!, userOnly: true),
      remoteLocations: live(remote.rows[locationsSpec.name]!, userOnly: true),
      localProducts: live(local[productItemsSpec.name]!.values),
      localCategories: live(local[categoriesSpec.name]!.values, userOnly: true),
      localLocations: live(local[locationsSpec.name]!.values, userOnly: true),
      localModifiedBuiltIns: modifiedBuiltIns,
    );
  }

  /// Runs [operation] through the gate, converting every error into a
  /// failure and publishing the status.
  Future<Result<SyncReport>> _guarded(
    Future<Result<SyncReport>> Function() operation,
  ) async {
    final result = await gate.run(() async {
      _publish(
        SyncStatus(
          running: true,
          lastResult: _status.lastResult,
          lastRunAt: _status.lastRunAt,
        ),
      );
      Result<SyncReport> result;
      try {
        result = await operation();
      } on Object catch (e) {
        result = Result.failure(_failureFrom(e));
      }
      _publish(SyncStatus(lastResult: result, lastRunAt: _clock()));
      return result;
    });
    return result ??
        _fail(SyncFailureReason.suspended, 'a restore is in progress');
  }

  void _publish(SyncStatus status) {
    _status = status;
    if (!_statusController.isClosed) {
      _statusController.add(status);
    }
  }

  void _notify(Set<String> tables) {
    if (tables.isEmpty) {
      return;
    }
    _db.notifyUpdates({for (final table in tables) TableUpdate(table)});
  }

  static Set<String> _changed(Map<String, int> counts) => {
    for (final entry in counts.entries)
      if (entry.value > 0) entry.key,
  };

  static int _sum(Map<String, int> counts) =>
      counts.values.fold(0, (sum, value) => sum + value);

  static int _seconds(DateTime value) => value.millisecondsSinceEpoch ~/ 1000;

  static DateTime _retentionCutoff(DateTime now) =>
      now.subtract(tombstoneRetention);

  static Result<SyncReport> _fail(SyncFailureReason reason, String message) =>
      Result.failure(_failure(reason, message));

  static Failure _failure(
    SyncFailureReason reason,
    String message, [
    SyncHttpError? http,
  ]) => Failure(message, cause: reason, details: http);

  static Failure _failureFrom(Object error) {
    return switch (error) {
      SyncTransportException(:final kind, :final message, :final http) =>
        _failure(
          switch (kind) {
            SyncTransportFailure.notFound => SyncFailureReason.notFound,
            SyncTransportFailure.accessDenied => SyncFailureReason.accessDenied,
            SyncTransportFailure.authorizationRequired =>
              SyncFailureReason.authorizationRequired,
            SyncTransportFailure.network => SyncFailureReason.network,
            SyncTransportFailure.unexpected => SyncFailureReason.unexpected,
          },
          message,
          http,
        ),
      PantryPayloadException(:final problem, :final message) => _failure(
        switch (problem) {
          PantryPayloadProblem.tooNew => SyncFailureReason.payloadTooNew,
          PantryPayloadProblem.wrongPantry => SyncFailureReason.wrongPantry,
          PantryPayloadProblem.notJson ||
          PantryPayloadProblem.wrongFormat ||
          PantryPayloadProblem.malformed => SyncFailureReason.invalidFile,
        },
        message,
      ),
      SyncIntegrityException(:final message) => _failure(
        SyncFailureReason.integrity,
        message,
      ),
      _ => _failure(SyncFailureReason.unexpected, '$error'),
    };
  }
}
