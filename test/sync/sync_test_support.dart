import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/db/device_state.dart';
import 'package:open_fridge_manager/data/sync/pantry_payload.dart';
import 'package:open_fridge_manager/data/sync/sync_applier.dart';
import 'package:open_fridge_manager/data/sync/sync_engine.dart';
import 'package:open_fridge_manager/data/sync/sync_gate.dart';
import 'package:open_fridge_manager/data/sync/sync_schema.dart';
import 'package:open_fridge_manager/data/sync/sync_transport.dart';

/// The files of a fake Drive, shared by every simulated device.
///
/// Same contract as the real transport (ADR-11, D3): one file per pantry
/// with a stable id, a version that changes on every write, and **no**
/// conditional update — the last upload overwrites whatever is there.
class FakePantryStore {
  final Map<String, ({String content, int version})> _files = {};
  final Map<String, Set<String>> _revoked = {};
  int _nextFile = 0;
  int _nextVersion = 0;

  /// Every upload, in order, as (account, file id).
  final List<(String, String)> uploads = [];

  /// A transport seen from [account].
  FakeSyncTransport transportFor(String account) =>
      FakeSyncTransport._(this, account);

  /// The current content of [fileId].
  String content(String fileId) => _files[fileId]!.content;

  /// The current version of [fileId].
  String version(String fileId) => '${_files[fileId]!.version}';

  /// The decoded current content of [fileId].
  PantryPayload payload(String fileId) =>
      PantryPayloadCodec.decode(content(fileId));

  /// Overwrites [fileId] with [content], as another app (or a bug) would.
  void overwrite(String fileId, String content) {
    _files[fileId] = (content: content, version: ++_nextVersion);
  }

  /// Deletes [fileId] (the owner trashed it).
  void delete(String fileId) => _files.remove(fileId);

  /// Revokes [account]'s access to [fileId].
  void revoke(String account, String fileId) =>
      (_revoked[fileId] ??= <String>{}).add(account);

  void _check(String account, String fileId) {
    if (_revoked[fileId]?.contains(account) ?? false) {
      throw const SyncTransportException(SyncTransportFailure.accessDenied);
    }
    if (!_files.containsKey(fileId)) {
      throw const SyncTransportException(SyncTransportFailure.notFound);
    }
  }
}

/// [SyncTransport] over a [FakePantryStore], with counters and a hook to
/// interleave another device's cycle with this one's upload.
class FakeSyncTransport implements SyncTransport {
  FakeSyncTransport._(this._store, this.account);

  final FakePantryStore _store;

  /// The account this transport acts as.
  final String account;

  /// Calls per operation.
  int versionChecks = 0;
  int downloads = 0;
  int uploadCount = 0;

  /// Runs (once) right before the next upload reaches the store, to simulate
  /// a concurrent writer; setting [failWith] in it fails that upload.
  Future<void> Function()? beforeNextUpload;

  /// Runs (once) right after the next download, to simulate a write landing
  /// while the content was being read.
  Future<void> Function()? afterNextDownload;

  /// When set, every operation fails with it.
  SyncTransportFailure? failWith;

  /// Total calls.
  int get calls => versionChecks + downloads + uploadCount;

  void _maybeFail() {
    final failure = failWith;
    if (failure != null) {
      throw SyncTransportException(failure);
    }
  }

  @override
  Future<String> fetchVersion(String fileId) async {
    _maybeFail();
    versionChecks++;
    _store._check(account, fileId);
    return _store.version(fileId);
  }

  @override
  Future<String> download(String fileId) async {
    _maybeFail();
    downloads++;
    _store._check(account, fileId);
    final content = _store.content(fileId);
    final hook = afterNextDownload;
    afterNextDownload = null;
    await hook?.call();
    return content;
  }

  @override
  Future<String> upload(String fileId, String content) async {
    // The hook runs first, so it can also make this very upload fail.
    final hook = beforeNextUpload;
    beforeNextUpload = null;
    await hook?.call();
    _maybeFail();
    uploadCount++;
    _store._check(account, fileId);
    _store._files[fileId] = (content: content, version: ++_store._nextVersion);
    _store.uploads.add((account, fileId));
    return _store.version(fileId);
  }

  @override
  Future<({String fileId, String version})> create(String content) async {
    _maybeFail();
    final id = 'pantry-${++_store._nextFile}';
    _store._files[id] = (content: content, version: ++_store._nextVersion);
    _store.uploads.add((account, id));
    return (fileId: id, version: _store.version(id));
  }
}

/// A wall clock shared by the simulated devices, moved by the tests.
class SimClock {
  /// Starts at [start].
  SimClock(this.now);

  /// The "real" time.
  DateTime now;

  /// Moves the clock forward.
  void advance(Duration by) => now = now.add(by);
}

/// A simulated device: its own in-memory database, engine, gate, transport
/// and (possibly skewed) clock.
class SimDevice {
  SimDevice._(this.name, this.store, this.clock, this.skew, this.db);

  /// Creates and opens a device whose `device_id` is [name], with an
  /// untouched seed (only built-in rows).
  static Future<SimDevice> create(
    String name, {
    required FakePantryStore store,
    required SimClock clock,
    Duration skew = Duration.zero,
    String? account,
    SyncTransport? transport,
  }) async {
    // Several devices means several `AppDatabase` instances by design, each
    // on its own in-memory executor: drift's debug warning about sharing an
    // executor does not apply.
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final device = SimDevice._(
      name,
      store,
      clock,
      skew,
      AppDatabase.forTesting(NativeDatabase.memory()),
    );
    device.transport = store.transportFor(account ?? name);
    device._otherTransport = transport;
    await device.db.appSettingsDao.ensureSettings();
    await device.db.customStatement(
      'UPDATE app_settings SET device_id = ? WHERE id = 1',
      [name],
    );
    device._buildEngine();
    return device;
  }

  /// Label and initial device id.
  final String name;

  /// The shared files.
  final FakePantryStore store;

  /// The shared clock.
  final SimClock clock;

  /// How far this device's clock runs ahead of [clock].
  Duration skew;

  /// The live database. Replaced by [restoreFrom].
  AppDatabase db;

  /// This device's view of the store.
  late FakeSyncTransport transport;

  /// When given to [create], what the engine uses instead of [transport].
  SyncTransport? _otherTransport;

  /// The engine over [db].
  late SyncEngine engine;

  /// This device's gate.
  final SyncGate gate = SyncGate();

  /// This device's wall clock.
  DateTime now() => clock.now.add(skew);

  void _buildEngine() {
    engine = SyncEngine(
      database: db,
      transport: _otherTransport ?? transport,
      gate: gate,
      clock: now,
    );
  }

  /// The current `device_id`.
  Future<String> deviceId() async =>
      (await db.appSettingsDao.ensureSettings()).deviceId;

  /// `sync_state` of this device.
  Future<SyncStateRow> syncState() => db.syncStateDao.read();

  /// Runs a cycle and fails the test if it did not succeed.
  Future<SyncReport> sync([SyncTrigger trigger = SyncTrigger.full]) async {
    final result = await engine.sync(trigger: trigger);
    expect(result.isSuccess, isTrue, reason: '$name: ${result.failureOrNull}');
    return result.valueOrNull!;
  }

  /// Adds a product with [id].
  Future<void> addProduct(
    String id, {
    String? name,
    String categoryId = 'cat_dairy',
    String locationId = 'loc_fridge',
    double quantity = 1,
  }) async {
    final device = await deviceId();
    await db.productItemsDao.insertItem(
      ProductItemsCompanion.insert(
        id: id,
        name: name ?? id,
        categoryId: categoryId,
        locationId: locationId,
        quantity: Value(quantity),
        addedAt: now(),
        updatedAt: now(),
        sourceDeviceId: 'ignored',
      ),
      deviceId: device,
      now: now(),
    );
  }

  /// Renames the product [id].
  Future<void> renameProduct(String id, String newName) async {
    final ok = await db.productItemsDao.updateItem(
      id,
      ProductItemsCompanion(name: Value(newName)),
      deviceId: await deviceId(),
      now: now(),
    );
    expect(ok, isTrue, reason: '$name: rename $id');
  }

  /// Soft deletes the product [id].
  Future<void> deleteProduct(String id) async {
    final ok = await db.productItemsDao.softDelete(
      id,
      deviceId: await deviceId(),
      now: now(),
    );
    expect(ok, isTrue, reason: '$name: delete $id');
  }

  /// The live product [id], or `null`.
  Future<ProductItem?> product(String id) => db.productItemsDao.findById(id);

  /// Names of the live products, sorted.
  Future<List<String>> productNames() async =>
      (await db.productItemsDao.getAll()).map((p) => p.name).toList()..sort();

  /// Replaces [db] with a copy of [snapshot] made by [snapshotTo], the way
  /// the restore does it (ADR-11, D7): device state captured from the live
  /// database, written back on the restored one under a new device id with
  /// reset cursors.
  Future<void> restoreFrom(String snapshotPath) async {
    final preserved = await captureDeviceState(db);
    final restored = AppDatabase.forTesting(NativeDatabase(File(snapshotPath)));
    await reinstateDeviceState(restored, preserved, deviceId: newDeviceId());
    engine.dispose();
    await db.close();
    db = restored;
    _buildEngine();
  }

  /// Writes a consistent copy of [db] to [path], as a backup does.
  Future<void> snapshotTo(String path) async {
    await db.customStatement('VACUUM INTO ?', [path]);
  }

  /// Closes the database.
  Future<void> close() async {
    engine.dispose();
    await db.close();
  }
}

/// What every member must agree on after convergence: for each row it has,
/// the full row if alive, the stub if deleted. A device may lack a deleted
/// row (never materialized, or purged), never a live one.
Future<Map<String, Map<String, SyncRow>>> sharedView(AppDatabase db) async {
  final local = await SyncApplier(db).readLocalRows();
  return {
    for (final entry in local.entries)
      entry.key: {
        for (final row in entry.value.values)
          row['id']! as String: isTombstone(row) ? stubOf(row) : row,
      },
  };
}

/// Asserts that [devices] hold the same shared state (see [sharedView]).
Future<void> expectConverged(List<SimDevice> devices) async {
  final views = [for (final d in devices) await sharedView(d.db)];
  for (var i = 0; i < devices.length; i++) {
    for (var j = 0; j < devices.length; j++) {
      if (i == j) {
        continue;
      }
      for (final table in views[i].keys) {
        final mine = views[i][table]!;
        final theirs = views[j][table]!;
        for (final entry in mine.entries) {
          final other = theirs[entry.key];
          if (other == null) {
            expect(
              isTombstone(entry.value),
              isTrue,
              reason:
                  '$table/${entry.key} is live on ${devices[i].name} but '
                  'missing on ${devices[j].name}',
            );
            continue;
          }
          expect(
            other,
            entry.value,
            reason:
                '$table/${entry.key} differs between ${devices[i].name} and '
                '${devices[j].name}',
          );
        }
      }
    }
  }
}

/// Runs complete cycles on [devices], round after round, until a whole round
/// uploads nothing; returns the number of rounds. Fails beyond [maxRounds]:
/// a ping-pong between devices would never stop uploading.
Future<int> syncUntilQuiet(List<SimDevice> devices, {int maxRounds = 6}) async {
  for (var round = 1; round <= maxRounds; round++) {
    var uploads = 0;
    for (final device in devices) {
      if ((await device.sync()).uploaded) {
        uploads++;
      }
    }
    if (uploads == 0) {
      return round;
    }
  }
  fail('no convergence within $maxRounds rounds');
}

/// Asserts that, once converged, no device writes the file again and no
/// device applies anything, whatever triggers a cycle.
Future<void> expectQuiet(List<SimDevice> devices, String fileId) async {
  final version = devices.first.store.version(fileId);
  for (final trigger in SyncTrigger.values) {
    for (final device in devices) {
      final report = await device.sync(trigger);
      expect(report.uploaded, isFalse, reason: '${device.name} $trigger');
      expect(report.appliedRows, 0, reason: '${device.name} $trigger');
    }
  }
  expect(devices.first.store.version(fileId), version);
}
