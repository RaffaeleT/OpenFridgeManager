import 'dart:async';
import 'dart:io';

import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;

import 'drive_api_client.dart';
import 'drive_snapshot.dart';

/// [DriveApiClient] backed by `googleapis`, scoped to the `appDataFolder`
/// space.
///
/// # `appDataFolder`
///
/// Every call below pins `spaces: 'appDataFolder'` (and `parents:
/// ['appDataFolder']` on create). This is not cosmetic: with the
/// `drive.appdata` scope the app is *only* able to see that space, so a bug
/// that forgot the parent would not silently write to the user's visible Drive
/// — it would fail. Pinning it explicitly keeps the failure at the call site
/// instead of relying on the scope as the only guard.
///
/// This adapter is the one piece of T11 that cannot be verified without
/// Google credentials; it is kept deliberately thin — parameter marshalling
/// and error translation only, no decisions — so that the untested surface is
/// as small as possible.
class GoogleApisDriveClient implements DriveApiClient {
  /// Creates a client issuing calls through [httpClient].
  ///
  /// [httpClient] must already carry the authorization headers (see
  /// `DriveAuth.authorizedClient`). Ownership stays with the caller: this
  /// class never closes it, because one client is reused across the several
  /// calls a single backup makes.
  GoogleApisDriveClient(http.Client httpClient)
    : _api = drive.DriveApi(httpClient);

  /// The Drive space holding this app's private files.
  static const String appDataFolder = 'appDataFolder';

  /// Page size used when listing snapshots.
  ///
  /// Retention keeps a handful of files, so one page is always enough in
  /// practice; the value only bounds the damage if a bug ever leaves hundreds
  /// of orphans behind.
  static const int listPageSize = 100;

  final drive.DriveApi _api;

  @override
  Future<List<DriveSnapshot>> listSnapshots() async {
    return _translate('list snapshots', () async {
      final response = await _api.files.list(
        spaces: appDataFolder,
        pageSize: listPageSize,
        // Sorted server-side as well as client-side: relying only on the local
        // sort would silently misbehave if a second page were ever returned.
        orderBy: 'name desc',
        $fields: 'files(id,name,size)',
      );
      final snapshots = <DriveSnapshot>[];
      for (final file in response.files ?? const <drive.File>[]) {
        final id = file.id;
        final name = file.name;
        if (id == null || name == null) {
          continue;
        }
        final parsed = DriveSnapshotNaming.parse(name);
        if (parsed == null) {
          // Not one of ours (or written by a future format). Skipping keeps it
          // invisible to retention, which must never delete a file it cannot
          // identify.
          continue;
        }
        snapshots.add(
          DriveSnapshot(
            id: id,
            name: name,
            createdAt: parsed.createdAt,
            sizeBytes: int.tryParse(file.size ?? '') ?? 0,
            schemaVersion: parsed.schemaVersion,
            deviceId: parsed.deviceId,
          ),
        );
      }
      snapshots.sort((a, b) => b.name.compareTo(a.name));
      return snapshots;
    });
  }

  @override
  Future<DriveSnapshot> uploadSnapshot({
    required String fileName,
    required File file,
  }) async {
    return _translate('upload snapshot', () async {
      final length = await file.length();
      final media = drive.Media(
        file.openRead(),
        length,
        contentType: 'application/x-sqlite3',
      );
      final created = await _api.files.create(
        drive.File(name: fileName, parents: <String>[appDataFolder]),
        uploadMedia: media,
        // Resumable: a database snapshot is megabytes over a phone connection,
        // and a multipart upload that dies at 90% has to start over.
        uploadOptions: drive.UploadOptions.resumable,
        $fields: 'id,name,size',
      );
      final id = created.id;
      if (id == null) {
        throw const DriveApiException('Drive did not return a file id.');
      }
      final parsed = DriveSnapshotNaming.parse(fileName);
      return DriveSnapshot(
        id: id,
        name: fileName,
        createdAt: parsed?.createdAt ?? DateTime.now().toUtc(),
        sizeBytes: int.tryParse(created.size ?? '') ?? length,
        schemaVersion: parsed?.schemaVersion,
        deviceId: parsed?.deviceId,
      );
    });
  }

  @override
  Future<void> downloadSnapshot({
    required String fileId,
    required File destination,
  }) async {
    return _translate('download snapshot', () async {
      final media = await _api.files.get(
        fileId,
        downloadOptions: drive.DownloadOptions.fullMedia,
      ) as drive.Media;
      final sink = destination.openWrite();
      try {
        await media.stream.pipe(sink);
      } finally {
        // `pipe` closes the sink on success; closing twice is harmless, and
        // this guarantees the handle is released if the stream errors.
        await sink.close().catchError((_) {});
      }
    });
  }

  @override
  Future<void> deleteSnapshot(String fileId) async {
    return _translate('delete snapshot', () async {
      try {
        await _api.files.delete(fileId);
      } on drive.DetailedApiRequestError catch (e) {
        if (e.status == 404) {
          // Already deleted — the desired end state. See the interface doc.
          return;
        }
        rethrow;
      }
    });
  }

  /// Runs [action], converting `googleapis`/`http` errors into
  /// [DriveApiException].
  Future<T> _translate<T>(String what, Future<T> Function() action) async {
    try {
      return await action();
    } on DriveApiException {
      rethrow;
    } on drive.DetailedApiRequestError catch (e, stack) {
      Error.throwWithStackTrace(
        DriveApiException(
          'Failed to $what: ${e.message ?? 'Drive API error'}',
          statusCode: e.status,
          cause: e,
        ),
        stack,
      );
    } on http.ClientException catch (e, stack) {
      Error.throwWithStackTrace(
        DriveApiException('Failed to $what: ${e.message}', cause: e),
        stack,
      );
    } on SocketException catch (e, stack) {
      Error.throwWithStackTrace(
        DriveApiException('Failed to $what: ${e.message}', cause: e),
        stack,
      );
    }
  }
}
