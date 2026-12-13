import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../google/authorized_http_client.dart';
import '../google/google_auth_service.dart';
import 'backup_snapshot.dart';
import 'backup_storage_client.dart';

/// Creates the plain (unauthorized) [http.Client] a Drive operation runs on.
///
/// The production value is `http.Client.new`; tests pass a `MockClient` that
/// plays a fake Drive.
typedef HttpClientFactory = http.Client Function();

/// [BackupStorageClient] backed by the Google Drive v3 REST API, scoped to the
/// app's backup folder [folderId] (ADR-11, D1).
///
/// # REST over `http`, not `googleapis`
///
/// Six endpoints are used (get, list, create folder, resumable upload,
/// download, delete). Calling them directly keeps the 401 handling where it
/// can be reasoned about: `AuthorizedHttpClient` retries a 401 only for an
/// `http.Request`, whose body can be replayed, and `googleapis` sends every
/// call as its own streamed request type, so *none* of its calls would get
/// that retry and each one would need one here. It also adds no dependency
/// (no lockfile or SDK constraint change) and keeps HTTP headers such as
/// `If-Match` reachable for the sync transport of C4, which `googleapis` 16
/// does not expose.
///
/// # What this adapter decides, and what it does not
///
/// - **Visibility.** With `drive.file` the app only sees files it created, and
///   every query here is by id or by `'<id>' in parents` (ADR-11, D2). On top
///   of that, [listSnapshots] keeps only names `BackupSnapshotNaming.parse`
///   accepts, exactly like `SafStorageClient`: retention must never be handed
///   a file it cannot identify.
/// - **Never any UI.** Tokens come from [AccessTokenSource.silentAccessToken]
///   through `AuthorizedHttpClient`; when none is available the call fails
///   with [BackupStorageErrorKind.authorizationRequired]. Re-authorizing is a
///   user action in Settings, never something a backup starts.
/// - **Errors are classified** into [BackupStorageErrorKind] from the HTTP
///   status and Drive's `reason`. `BackupService` decides what they mean.
/// - **No folder is created here.** A missing or trashed folder makes
///   [hasWritePermission] answer `false`; recreating it belongs to the
///   interactive "Reconnect Google Drive" ([DriveBackupFolderResolver]).
///
/// # One `http.Client` per operation
///
/// Each public method opens its own client and closes it when done. A
/// long-lived client would have to be closed when the destination changes,
/// possibly under a backup still using it; per-operation clients have no
/// shared lifetime to get wrong, and cost a handshake per call on an operation
/// that runs at most every couple of minutes.
class DriveBackupStorageClient implements BackupStorageClient {
  /// Creates a client for the backup folder [folderId].
  DriveBackupStorageClient({
    required AccessTokenSource tokens,
    required this.folderId,
    HttpClientFactory? httpClientFactory,
  }) : _rest = _DriveRest(tokens, httpClientFactory ?? http.Client.new);

  /// Drive file id of the backup folder.
  final String folderId;

  final _DriveRest _rest;

  /// MIME type snapshots are uploaded with, as the T11 Drive client did.
  static const String snapshotMimeType = 'application/x-sqlite3';

  /// Whether the folder still accepts new snapshots: a token is obtainable
  /// without UI **and** the folder exists, is not trashed and grants
  /// `canAddChildren` (ADR-11, D1).
  ///
  /// "No token" is not answered with `false`: without a token the folder cannot
  /// even be checked, so the question fails with
  /// [BackupStorageErrorKind.authorizationRequired], which `BackupService`
  /// reports as such rather than as a revoked folder.
  @override
  Future<bool> hasWritePermission() {
    return _rest.run('check the backup folder', (drive) async {
      final folder = await drive.getFileOrNull(folderId, _folderFields);
      return folder != null && _isUsableFolder(folder);
    });
  }

  @override
  Future<List<BackupSnapshot>> listSnapshots() {
    return _rest.run('list snapshots', (drive) async {
      final files = await drive.listFiles(
        query:
            '${_quote(folderId)} in parents and trashed = false and '
            "mimeType != '$_folderMimeType'",
        fields: 'id,name,size',
        orderBy: 'name desc',
      );
      final snapshots = <BackupSnapshot>[];
      for (final file in files) {
        final id = file['id'];
        final name = file['name'];
        if (id is! String || name is! String) {
          continue;
        }
        final parsed = BackupSnapshotNaming.parse(name);
        if (parsed == null) {
          // Not one of ours (or a future format): invisible to retention and
          // to the restore picker, as in `SafStorageClient`.
          continue;
        }
        snapshots.add(
          BackupSnapshot(
            uri: id,
            name: name,
            createdAt: parsed.createdAt,
            sizeBytes: int.tryParse('${file['size']}') ?? 0,
            schemaVersion: parsed.schemaVersion,
            deviceId: parsed.deviceId,
          ),
        );
      }
      // Sorted here too: the server-side order is a request, and retention's
      // correctness must not rest on it.
      snapshots.sort((a, b) => b.name.compareTo(a.name));
      return snapshots;
    });
  }

  @override
  Future<BackupSnapshot> uploadSnapshot({
    required String fileName,
    required File file,
  }) {
    return _rest.run('upload snapshot', (drive) async {
      final created = await drive.uploadFile(
        metadata: <String, Object?>{
          'name': fileName,
          'parents': <String>[folderId],
          'mimeType': snapshotMimeType,
        },
        file: file,
        mimeType: snapshotMimeType,
      );
      final id = created['id'];
      if (id is! String) {
        throw const FormatException('Drive did not return a file id.');
      }
      final parsed = BackupSnapshotNaming.parse(fileName);
      return BackupSnapshot(
        uri: id,
        name: fileName,
        createdAt: parsed?.createdAt ?? DateTime.now().toUtc(),
        sizeBytes: int.tryParse('${created['size']}') ?? await file.length(),
        schemaVersion: parsed?.schemaVersion,
        deviceId: parsed?.deviceId,
      );
    });
  }

  /// Streams the snapshot [uri] (a Drive file id) into [destination].
  ///
  /// Local write failures are left as [FileSystemException], which
  /// `BackupService.restore` reports as a local I/O problem; everything about
  /// the transfer itself becomes a [BackupStorageException].
  @override
  Future<void> downloadSnapshot({
    required String uri,
    required File destination,
  }) {
    return _rest.run(
      'download snapshot',
      (drive) => drive.download(uri, destination),
      fileSystemErrorsAreLocal: true,
    );
  }

  @override
  Future<void> deleteSnapshot(String uri) {
    return _rest.run('delete snapshot', (drive) => drive.delete(uri));
  }
}

/// Finds or creates the app's `Open Fridge Manager/Backup` folder in the
/// user's My Drive (ADR-11, D1).
///
/// Interactive context only: it is called by Settings right after the user
/// connected or reconnected Google Drive, never by a backup. It still never
/// prompts by itself — it uses the token the user has just granted.
///
/// # Found through `appProperties`, not names
///
/// Both folders carry a private `appProperties` marker ([roleKey]), visible
/// only to this app's OAuth project. A folder the user renamed is still found;
/// a folder of the same name the user made by hand is not mistaken for it.
/// Lookups stay inside known parents (`'root'`, then the app folder), as
/// ADR-11 D2 requires of every query. When several match — two devices of the
/// same account setting up at the same moment — the oldest wins, so every
/// device that resolves later converges on the same one.
class DriveBackupFolderResolver {
  /// Creates a resolver.
  DriveBackupFolderResolver({
    required AccessTokenSource tokens,
    HttpClientFactory? httpClientFactory,
  }) : _rest = _DriveRest(tokens, httpClientFactory ?? http.Client.new);

  final _DriveRest _rest;

  /// Name of the app folder created in the root of My Drive.
  static const String appFolderName = 'Open Fridge Manager';

  /// Name of the backup folder created inside [appFolderName].
  static const String backupFolderName = 'Backup';

  /// `appProperties` key marking the app's folders.
  static const String roleKey = 'ofmRole';

  /// [roleKey] value of the app folder.
  static const String appFolderRole = 'appFolder';

  /// [roleKey] value of the backup folder.
  static const String backupFolderRole = 'backupFolder';

  /// Returns the id of a usable backup folder, creating what is missing.
  ///
  /// [knownFolderId] — the folder recorded in settings — is returned as is
  /// when it still exists, is not trashed and accepts children: reconnecting
  /// must not move backups to a new folder for no reason. Otherwise the folder
  /// is looked up by marker, and created only when none is found.
  Future<String> ensureBackupFolder({String? knownFolderId}) {
    return _rest.run('prepare the backup folder', (drive) async {
      if (knownFolderId != null) {
        final known = await drive.getFileOrNull(knownFolderId, _folderFields);
        if (known != null && _isUsableFolder(known)) {
          return knownFolderId;
        }
      }
      final appFolder = await _findOrCreate(
        drive,
        parentId: 'root',
        name: appFolderName,
        role: appFolderRole,
      );
      return _findOrCreate(
        drive,
        parentId: appFolder,
        name: backupFolderName,
        role: backupFolderRole,
      );
    });
  }

  Future<String> _findOrCreate(
    _DriveSession drive, {
    required String parentId,
    required String name,
    required String role,
  }) async {
    final matches = await drive.listFiles(
      query:
          '${_quote(parentId)} in parents and trashed = false and '
          "mimeType = '$_folderMimeType' and "
          'appProperties has { key=${_quote(roleKey)} and '
          'value=${_quote(role)} }',
      fields: _folderFields,
      orderBy: 'createdTime',
    );
    for (final folder in matches) {
      final id = folder['id'];
      if (id is String && _isUsableFolder(folder)) {
        return id;
      }
    }
    final created = await drive.createFolder(<String, Object?>{
      'name': name,
      'mimeType': _folderMimeType,
      'parents': <String>[parentId],
      'appProperties': <String, String>{roleKey: role},
    });
    final id = created['id'];
    if (id is! String) {
      throw const FormatException('Drive did not return a folder id.');
    }
    return id;
  }
}

/// MIME type Drive uses for folders.
const String _folderMimeType = 'application/vnd.google-apps.folder';

/// Fields needed to judge whether a folder can receive snapshots.
const String _folderFields = 'id,mimeType,trashed,capabilities(canAddChildren)';

/// Whether [file] is a folder, not trashed, that accepts new children.
bool _isUsableFolder(Map<String, Object?> file) {
  final capabilities = file['capabilities'];
  return file['mimeType'] == _folderMimeType &&
      file['trashed'] != true &&
      capabilities is Map &&
      capabilities['canAddChildren'] == true;
}

/// Quotes [value] as a Drive query string literal.
String _quote(String value) =>
    "'${value.replaceAll(r'\', r'\\').replaceAll("'", r"\'")}'";

/// An HTTP answer from Drive that is not a success, with Drive's `reason`s.
class _DriveHttpException implements Exception {
  _DriveHttpException(
    this.statusCode,
    this.message, {
    this.reasons = const <String>{},
    this.wwwAuthenticate,
  });

  /// Parses Drive's error body (`{"error": {"message", "errors": [{reason}],
  /// "details": [{reason}]}}`), tolerating anything else.
  factory _DriveHttpException.fromResponse(
    int statusCode,
    String body,
    Map<String, String> headers,
  ) {
    var message = body.length > 300 ? '${body.substring(0, 300)}…' : body;
    final reasons = <String>{};
    try {
      final decoded = jsonDecode(body);
      final error = decoded is Map ? decoded['error'] : null;
      if (error is Map) {
        if (error['message'] is String) {
          message = error['message'] as String;
        }
        for (final key in const ['errors', 'details']) {
          final entries = error[key];
          if (entries is List) {
            for (final entry in entries) {
              if (entry is Map && entry['reason'] is String) {
                reasons.add(entry['reason'] as String);
              }
            }
          }
        }
      }
    } on FormatException {
      // Not JSON: keep the raw (truncated) body as the message.
    }
    return _DriveHttpException(
      statusCode,
      message,
      reasons: reasons,
      wwwAuthenticate: headers['www-authenticate'],
    );
  }

  final int statusCode;
  final String message;
  final Set<String> reasons;
  final String? wwwAuthenticate;

  /// Reasons for a 403 that a new authorization fixes: the token lacks a
  /// scope. `insufficientFilePermissions` (the *user* may not write) is
  /// deliberately absent.
  static const Set<String> _scopeReasons = {
    'insufficientPermissions',
    'insufficientScopes',
    'ACCESS_TOKEN_SCOPE_INSUFFICIENT',
    'authError',
  };

  BackupStorageErrorKind? get kind {
    if (statusCode == 401) {
      return BackupStorageErrorKind.authorizationRequired;
    }
    if (statusCode == 403) {
      if (reasons.any(_scopeReasons.contains) ||
          (wwwAuthenticate?.contains('insufficient_scope') ?? false)) {
        return BackupStorageErrorKind.authorizationRequired;
      }
      if (reasons.contains('storageQuotaExceeded')) {
        return BackupStorageErrorKind.quotaExceeded;
      }
      return null;
    }
    if (statusCode == 404) {
      return BackupStorageErrorKind.notFound;
    }
    return null;
  }

  @override
  String toString() =>
      'HTTP $statusCode${reasons.isEmpty ? '' : ' $reasons'}: $message';
}

/// Runs Drive operations on a fresh authorized client and translates every
/// failure into a [BackupStorageException].
class _DriveRest {
  _DriveRest(this._tokens, this._httpClientFactory);

  final AccessTokenSource _tokens;
  final HttpClientFactory _httpClientFactory;

  /// Runs [action] and closes its client.
  ///
  /// With [fileSystemErrorsAreLocal], a [FileSystemException] (the local
  /// destination of a download) is rethrown as is instead of being wrapped,
  /// so the caller can report it as a local I/O failure.
  Future<T> run<T>(
    String what,
    Future<T> Function(_DriveSession drive) action, {
    bool fileSystemErrorsAreLocal = false,
  }) async {
    final client = AuthorizedHttpClient(_tokens, inner: _httpClientFactory());
    try {
      return await action(_DriveSession(client));
    } on BackupStorageException {
      rethrow;
    } on GoogleAuthorizationRequiredException catch (e, stack) {
      Error.throwWithStackTrace(
        BackupStorageException(
          'Failed to $what: Google Drive needs to be reconnected.',
          cause: e,
          kind: BackupStorageErrorKind.authorizationRequired,
        ),
        stack,
      );
    } on _DriveHttpException catch (e, stack) {
      Error.throwWithStackTrace(
        BackupStorageException('Failed to $what: $e', cause: e, kind: e.kind),
        stack,
      );
    } on FileSystemException catch (e, stack) {
      if (fileSystemErrorsAreLocal) {
        rethrow;
      }
      Error.throwWithStackTrace(
        BackupStorageException('Failed to $what: ${e.message}', cause: e),
        stack,
      );
    } on Object catch (e, stack) {
      Error.throwWithStackTrace(
        BackupStorageException(
          'Failed to $what: $e',
          cause: e,
          kind: _isNetworkError(e) ? BackupStorageErrorKind.network : null,
        ),
        stack,
      );
    } finally {
      client.close();
    }
  }
}

/// Whether [error] means the request got no HTTP answer at all.
bool _isNetworkError(Object error) =>
    error is http.ClientException ||
    error is SocketException ||
    error is TlsException ||
    error is TimeoutException;

/// The Drive v3 calls, over one authorized client.
class _DriveSession {
  _DriveSession(this._client);

  final http.Client _client;

  static const String _host = 'www.googleapis.com';

  /// How many times an upload is (re)attempted against one resumable session
  /// before giving up. The next backup starts over anyway: a failed backup only
  /// ever leaves the existing snapshots untouched.
  static const int maxUploadAttempts = 3;

  static Uri _files([String? id, Map<String, String>? query]) => Uri.https(
    _host,
    id == null ? '/drive/v3/files' : '/drive/v3/files/$id',
    query,
  );

  /// Metadata of [id], or `null` when Drive says it does not exist or the
  /// app may not see it (`drive.file` and a file it did not create).
  Future<Map<String, Object?>?> getFileOrNull(String id, String fields) async {
    final response = await _client.get(_files(id, {'fields': fields}));
    if (response.statusCode == 200) {
      return _decodeObject(response.body);
    }
    final error = _DriveHttpException.fromResponse(
      response.statusCode,
      response.body,
      response.headers,
    );
    if (response.statusCode == 404 ||
        (response.statusCode == 403 &&
            error.reasons.contains('appNotAuthorizedToFile'))) {
      return null;
    }
    throw error;
  }

  /// Every file matching [query], following `nextPageToken`.
  Future<List<Map<String, Object?>>> listFiles({
    required String query,
    required String fields,
    String? orderBy,
  }) async {
    final files = <Map<String, Object?>>[];
    final seenTokens = <String>{};
    String? pageToken;
    do {
      final response = await _client.get(
        _files(null, {
          'q': query,
          'fields': 'nextPageToken,files($fields)',
          'pageSize': '100',
          'spaces': 'drive',
          'orderBy': ?orderBy,
          'pageToken': ?pageToken,
        }),
      );
      final page = _expectJson(response);
      final entries = page['files'];
      if (entries is List) {
        for (final entry in entries) {
          if (entry is Map) {
            files.add(entry.cast<String, Object?>());
          }
        }
      }
      final next = page['nextPageToken'];
      pageToken = next is String ? next : null;
      if (pageToken != null && !seenTokens.add(pageToken)) {
        throw const FormatException('Drive returned the same page twice.');
      }
    } while (pageToken != null);
    return files;
  }

  /// Creates a folder (or any metadata-only file) from [metadata].
  Future<Map<String, Object?>> createFolder(
    Map<String, Object?> metadata,
  ) async {
    final response = await _client.post(
      _files(null, {'fields': 'id'}),
      headers: {'Content-Type': 'application/json; charset=UTF-8'},
      body: jsonEncode(metadata),
    );
    return _expectJson(response);
  }

  /// Deletes [id]; a file that is already gone counts as deleted.
  Future<void> delete(String id) async {
    final response = await _client.delete(_files(id));
    if (response.statusCode == 204 ||
        response.statusCode == 200 ||
        response.statusCode == 404) {
      return;
    }
    throw _DriveHttpException.fromResponse(
      response.statusCode,
      response.body,
      response.headers,
    );
  }

  /// Streams the content of [id] into [destination].
  Future<void> download(String id, File destination) async {
    final response = await _client.send(
      http.Request('GET', _files(id, {'alt': 'media'})),
    );
    if (response.statusCode != 200) {
      final body = await response.stream.bytesToString();
      throw _DriveHttpException.fromResponse(
        response.statusCode,
        body,
        response.headers,
      );
    }
    await destination.parent.create(recursive: true);
    final sink = destination.openWrite();
    var written = 0;
    try {
      await for (final chunk in response.stream) {
        sink.add(chunk);
        written += chunk.length;
      }
      await sink.flush();
    } finally {
      await sink.close();
    }
    final expected = response.contentLength;
    if (expected != null && written != expected) {
      throw http.ClientException(
        'Download truncated: $written of $expected bytes.',
      );
    }
  }

  /// Uploads [file] with a resumable session and returns the created file.
  ///
  /// # Protocol
  ///
  /// 1. `POST …/upload/drive/v3/files?uploadType=resumable` with the metadata
  ///    opens a session; Drive answers with its URI in `Location`. This is an
  ///    `http.Request`, so `AuthorizedHttpClient` already retries its 401.
  /// 2. `PUT <session>` streams the file from disk, never through the heap.
  /// 3. If that fails without a final answer — a dropped connection, a 5xx,
  ///    an unexpected 308 — or with a 401, `PUT <session>` with
  ///    `Content-Range: bytes */<length>` asks how much arrived, and the
  ///    upload resumes from there with a **new** request.
  ///
  /// # The 401, which `AuthorizedHttpClient` cannot retry
  ///
  /// The body of step 2 is a stream, consumed by the first attempt, so
  /// `AuthorizedHttpClient` only clears the rejected token and returns the
  /// 401. The retry is rebuilt here from the file, and the status query in
  /// between fetches a fresh token. One retry only: a second 401 means the
  /// token is refused, not stale, and the failure is
  /// [BackupStorageErrorKind.authorizationRequired].
  Future<Map<String, Object?>> uploadFile({
    required Map<String, Object?> metadata,
    required File file,
    required String mimeType,
  }) async {
    final length = await file.length();
    final session = await _startUpload(metadata, length, mimeType);
    var offset = 0;
    var retriedUnauthorized = false;
    for (var attempt = 1; ; attempt++) {
      Object failure;
      try {
        final response = await _client.send(
          _FileUploadRequest(
            session,
            file: file,
            offset: offset,
            length: length,
            mimeType: mimeType,
          ),
        );
        final body = await response.stream.bytesToString();
        final status = response.statusCode;
        if (status == 200 || status == 201) {
          return _decodeObject(body);
        }
        failure = _DriveHttpException.fromResponse(
          status,
          body,
          response.headers,
        );
        if (status == 401) {
          if (retriedUnauthorized) {
            throw failure;
          }
          retriedUnauthorized = true;
        } else if (status != 308 && status < 500) {
          // A 4xx other than 401 is final: a 404/410 is an expired session,
          // a 403 a refusal that resending the same bytes will not change.
          throw failure;
        }
      } on Exception catch (e) {
        if (e is _DriveHttpException || !_isNetworkError(e)) {
          rethrow;
        }
        failure = e;
      }
      if (attempt >= maxUploadAttempts) {
        throw failure;
      }
      final progress = await _queryUpload(session, length);
      if (progress.created != null) {
        return progress.created!;
      }
      offset = progress.offset;
    }
  }

  Future<Uri> _startUpload(
    Map<String, Object?> metadata,
    int length,
    String mimeType,
  ) async {
    final response = await _client.post(
      Uri.https(_host, '/upload/drive/v3/files', {
        'uploadType': 'resumable',
        'fields': 'id,name,size',
      }),
      headers: {
        'Content-Type': 'application/json; charset=UTF-8',
        'X-Upload-Content-Type': mimeType,
        'X-Upload-Content-Length': '$length',
      },
      body: jsonEncode(metadata),
    );
    if (response.statusCode != 200) {
      throw _DriveHttpException.fromResponse(
        response.statusCode,
        response.body,
        response.headers,
      );
    }
    final location = response.headers['location'];
    if (location == null) {
      throw const FormatException('Drive did not return an upload session.');
    }
    return Uri.parse(location);
  }

  /// Asks the session how many bytes it holds.
  Future<({Map<String, Object?>? created, int offset})> _queryUpload(
    Uri session,
    int length,
  ) async {
    final request = http.Request('PUT', session)
      ..headers['Content-Range'] = 'bytes */$length';
    final response = await http.Response.fromStream(
      await _client.send(request),
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      return (created: _decodeObject(response.body), offset: length);
    }
    if (response.statusCode != 308) {
      throw _DriveHttpException.fromResponse(
        response.statusCode,
        response.body,
        response.headers,
      );
    }
    final range = response.headers['range'];
    if (range == null) {
      return (created: null, offset: 0);
    }
    final match = RegExp(r'^bytes=0-(\d+)$').firstMatch(range.trim());
    final last = match == null ? null : int.tryParse(match.group(1)!);
    if (last == null || last + 1 > length) {
      throw FormatException('Unexpected upload Range header: $range');
    }
    return (created: null, offset: last + 1);
  }

  static Map<String, Object?> _expectJson(http.Response response) {
    if (response.statusCode != 200) {
      throw _DriveHttpException.fromResponse(
        response.statusCode,
        response.body,
        response.headers,
      );
    }
    return _decodeObject(response.body);
  }

  static Map<String, Object?> _decodeObject(String body) {
    final decoded = jsonDecode(body);
    if (decoded is! Map) {
      throw const FormatException('Drive returned an unexpected body.');
    }
    return decoded.cast<String, Object?>();
  }
}

/// A `PUT` whose body is [file] from [offset], read lazily from disk only when
/// the request is actually sent.
///
/// A custom request rather than `http.StreamedRequest`: the latter needs the
/// body pushed into its sink, which buffers the whole file in memory if the
/// send fails before reading it (for instance when no token is available).
class _FileUploadRequest extends http.BaseRequest {
  _FileUploadRequest(
    Uri url, {
    required this.file,
    required this.offset,
    required int length,
    required String mimeType,
  }) : super('PUT', url) {
    contentLength = length - offset;
    headers['Content-Type'] = mimeType;
    if (offset > 0) {
      headers['Content-Range'] = 'bytes $offset-${length - 1}/$length';
    }
  }

  final File file;
  final int offset;

  @override
  http.ByteStream finalize() {
    super.finalize();
    return http.ByteStream(file.openRead(offset));
  }
}
