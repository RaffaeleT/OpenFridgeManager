import 'dart:io';
import 'dart:typed_data';

import 'package:open_fridge_manager/data/drive/backup_snapshot.dart';
import 'package:open_fridge_manager/data/drive/backup_storage_client.dart';

/// An in-memory [BackupStorageClient].
///
/// Every test in `test/drive/` goes through this: nothing here opens a socket,
/// reads a credential, or touches a real SAF-backed folder. Uploaded bytes are
/// kept in memory so a test can round-trip a real database through "storage"
/// and assert on what comes back.
class FakeBackupStorageClient implements BackupStorageClient {
  /// Uploaded snapshot contents, keyed by document URI.
  final Map<String, Uint8List> contents = <String, Uint8List>{};

  /// Snapshot metadata, keyed by document URI.
  final Map<String, BackupSnapshot> snapshots = <String, BackupSnapshot>{};

  /// URIs passed to [deleteSnapshot], in call order.
  final List<String> deleted = <String>[];

  /// Names passed to [uploadSnapshot], in call order.
  final List<String> uploaded = <String>[];

  /// When set, every call throws this instead of succeeding.
  BackupStorageException? failure;

  /// When set, [downloadSnapshot] throws this.
  BackupStorageException? downloadFailure;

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
  Future<List<BackupSnapshot>> listSnapshots() async {
    _maybeThrow();
    final all = snapshots.values.toList()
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
