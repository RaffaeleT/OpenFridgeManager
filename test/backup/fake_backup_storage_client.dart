import 'dart:io';
import 'dart:typed_data';

import 'package:open_fridge_manager/data/backup/backup_snapshot.dart';
import 'package:open_fridge_manager/data/backup/backup_storage_client.dart';

/// An in-memory [BackupStorageClient].
///
/// Every test in `test/backup/` goes through this: nothing here opens a socket,
/// reads a credential, or touches a real SAF-backed folder. Uploaded bytes are
/// kept in memory so a test can round-trip a real database through "storage"
/// and assert on what comes back.
///
/// # It filters unrecognized names, because the real client does
///
/// [listSnapshots] drops every entry whose name `BackupSnapshotNaming.parse`
/// rejects, exactly as `SafStorageClient` does. This is not cosmetic fidelity:
/// that filter is the guarantee that the app never deletes or offers to restore
/// a file it did not write, and a fake that returned unrecognized entries would
/// let a regression in the *real* filter pass unnoticed while making the
/// retention test look like it proved something it did not. [snapshots] still
/// holds every seeded entry, so a test can seed a foreign file and then assert
/// it both stayed invisible and survived.
class FakeBackupStorageClient implements BackupStorageClient {
  /// Uploaded snapshot contents, keyed by document URI.
  final Map<String, Uint8List> contents = <String, Uint8List>{};

  /// Snapshot metadata, keyed by document URI, including entries whose names
  /// are not recognizable snapshots (which [listSnapshots] hides).
  final Map<String, BackupSnapshot> snapshots = <String, BackupSnapshot>{};

  /// URIs passed to [deleteSnapshot], in call order.
  final List<String> deleted = <String>[];

  /// Names passed to [uploadSnapshot], in call order.
  final List<String> uploaded = <String>[];

  /// Whether the persisted grant on the destination still allows writing.
  ///
  /// Set to `false` to simulate the grant having been dropped — the user
  /// cleared the app's data, reinstalled, or deleted/moved the chosen folder.
  /// This is the whole reason `hasWritePermission` sits on the interface rather
  /// than only on `SafStorageClient`: without it the revoked-permission path
  /// could not be reached at all off-device.
  bool writePermission = true;

  /// When set, [hasWritePermission] throws this instead of answering.
  ///
  /// Distinct from `writePermission = false`: "the grant is gone" and "the
  /// question could not be answered" must not be reported to the user as the
  /// same thing.
  Object? permissionProbeFailure;

  /// Number of times [hasWritePermission] was called.
  int permissionChecks = 0;

  /// When set, every call throws this instead of succeeding.
  BackupStorageException? failure;

  /// When set, [uploadSnapshot] throws this.
  BackupStorageException? uploadFailure;

  /// When set, [downloadSnapshot] throws this.
  BackupStorageException? downloadFailure;

  /// When set, [listSnapshots] throws this.
  BackupStorageException? listFailure;

  /// When set, [downloadSnapshot] writes these bytes instead of the stored
  /// content — used to simulate a corrupted or truncated download.
  Uint8List? downloadOverride;

  int _nextId = 0;

  /// Seeds a snapshot with [name] and optional [bytes].
  BackupSnapshot seed(String name, {List<int>? bytes}) {
    final uri = 'content://fake/file-${_nextId++}';
    final parsed = BackupSnapshotNaming.parse(name);
    final data = Uint8List.fromList(bytes ?? const <int>[]);
    final snapshot = BackupSnapshot(
      uri: uri,
      name: name,
      createdAt: parsed?.createdAt ?? DateTime.utc(2026),
      sizeBytes: data.length,
      schemaVersion: parsed?.schemaVersion,
      deviceId: parsed?.deviceId,
    );
    contents[uri] = data;
    snapshots[uri] = snapshot;
    return snapshot;
  }

  @override
  Future<bool> hasWritePermission() async {
    permissionChecks++;
    if (permissionProbeFailure != null) {
      throw permissionProbeFailure!;
    }
    return writePermission;
  }

  @override
  Future<List<BackupSnapshot>> listSnapshots() async {
    _maybeThrow();
    if (listFailure != null) {
      throw listFailure!;
    }
    final all =
        snapshots.values
            .where((s) => BackupSnapshotNaming.parse(s.name) != null)
            .toList()
          // Same ordering contract as the real client: newest first, by name.
          ..sort((a, b) => b.name.compareTo(a.name));
    return all;
  }

  @override
  Future<BackupSnapshot> uploadSnapshot({
    required String fileName,
    required File file,
  }) async {
    _maybeThrow();
    if (uploadFailure != null) {
      throw uploadFailure!;
    }
    uploaded.add(fileName);
    final bytes = await file.readAsBytes();
    return seed(fileName, bytes: bytes);
  }

  @override
  Future<void> downloadSnapshot({
    required String uri,
    required File destination,
  }) async {
    _maybeThrow();
    if (downloadFailure != null) {
      throw downloadFailure!;
    }
    final data = downloadOverride ?? contents[uri];
    if (data == null) {
      throw const BackupStorageException('Not found');
    }
    await destination.parent.create(recursive: true);
    await destination.writeAsBytes(data);
  }

  @override
  Future<void> deleteSnapshot(String uri) async {
    _maybeThrow();
    deleted.add(uri);
    snapshots.remove(uri);
    contents.remove(uri);
  }

  void _maybeThrow() {
    if (failure != null) {
      throw failure!;
    }
  }
}
