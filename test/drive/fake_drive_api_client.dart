import 'dart:io';
import 'dart:typed_data';

import 'package:open_fridge_manager/data/drive/drive_api_client.dart';
import 'package:open_fridge_manager/data/drive/drive_snapshot.dart';

/// An in-memory [DriveApiClient].
///
/// Every test in `test/drive/` goes through this: nothing here opens a socket,
/// reads a credential, or touches the user's Drive. Uploaded bytes are kept in
/// memory so a test can round-trip a real database through "Drive" and assert
/// on what comes back.
class FakeDriveApiClient implements DriveApiClient {
  /// Uploaded snapshot contents, keyed by Drive file id.
  final Map<String, Uint8List> contents = <String, Uint8List>{};

  /// Snapshot metadata, keyed by Drive file id.
  final Map<String, DriveSnapshot> snapshots = <String, DriveSnapshot>{};

  /// File ids passed to [deleteSnapshot], in call order.
  final List<String> deleted = <String>[];

  /// Names passed to [uploadSnapshot], in call order.
  final List<String> uploaded = <String>[];

  /// When set, every call throws this instead of succeeding.
  DriveApiException? failure;

  /// When set, [downloadSnapshot] throws this.
  DriveApiException? downloadFailure;

  /// When set, [downloadSnapshot] writes these bytes instead of the stored
  /// content — used to simulate a corrupted or truncated download.
  Uint8List? downloadOverride;

  int _nextId = 0;

  /// Seeds a snapshot with [name] and optional [bytes].
  DriveSnapshot seed(String name, {List<int>? bytes}) {
    final id = 'file-${_nextId++}';
    final parsed = DriveSnapshotNaming.parse(name);
    final data = Uint8List.fromList(bytes ?? const <int>[]);
    final snapshot = DriveSnapshot(
      id: id,
      name: name,
      createdAt: parsed?.createdAt ?? DateTime.utc(2026),
      sizeBytes: data.length,
      schemaVersion: parsed?.schemaVersion,
      deviceId: parsed?.deviceId,
    );
    contents[id] = data;
    snapshots[id] = snapshot;
    return snapshot;
  }

  @override
  Future<List<DriveSnapshot>> listSnapshots() async {
    _maybeThrow();
    final all = snapshots.values.toList()
      // Same ordering contract as the real client: newest first, by name.
      ..sort((a, b) => b.name.compareTo(a.name));
    return all;
  }

  @override
  Future<DriveSnapshot> uploadSnapshot({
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
    required String fileId,
    required File destination,
  }) async {
    _maybeThrow();
    if (downloadFailure != null) {
      throw downloadFailure!;
    }
    final data = downloadOverride ?? contents[fileId];
    if (data == null) {
      throw const DriveApiException('Not found', statusCode: 404);
    }
    await destination.parent.create(recursive: true);
    await destination.writeAsBytes(data);
  }

  @override
  Future<void> deleteSnapshot(String fileId) async {
    _maybeThrow();
    deleted.add(fileId);
    snapshots.remove(fileId);
    contents.remove(fileId);
  }

  void _maybeThrow() {
    if (failure != null) {
      throw failure!;
    }
  }
}
