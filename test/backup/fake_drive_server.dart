import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:open_fridge_manager/data/google/google_auth_service.dart';

/// A file held by [FakeDriveServer].
class FakeDriveFile {
  FakeDriveFile({
    required this.id,
    required this.name,
    required this.mimeType,
    required this.parents,
    required this.createdOrder,
    Map<String, String>? appProperties,
    Uint8List? bytes,
  }) : appProperties = appProperties ?? <String, String>{},
       bytes = bytes ?? Uint8List(0);

  final String id;
  String name;
  final String mimeType;
  List<String> parents;
  final Map<String, String> appProperties;
  Uint8List bytes;
  bool trashed = false;
  bool canAddChildren = true;
  bool ownedByMe = true;

  /// Drive's `File.version`: bumped by every modification.
  int version = 1;

  /// Grants made on this file itself, besides the owner's, by permission id.
  /// Those of the parent folders are inherited.
  final Map<String, Map<String, Object?>> permissions =
      <String, Map<String, Object?>>{};

  /// Monotonic creation counter, standing in for `createdTime`.
  final int createdOrder;

  bool get isFolder => mimeType == FakeDriveServer.folderMimeType;

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'name': name,
    'mimeType': mimeType,
    'trashed': trashed,
    'parents': parents,
    'size': isFolder ? null : '${bytes.length}',
    'capabilities': <String, Object?>{
      'canAddChildren': canAddChildren,
      'canEdit': true,
      'canShare': ownedByMe,
    },
    'version': '$version',
    'ownedByMe': ownedByMe,
    'owners': [
      <String, Object?>{'emailAddress': 'owner@example.com'},
    ],
    'createdTime': DateTime.utc(2026, 12, 1, 0, createdOrder).toIso8601String(),
  };
}

/// What the next data `PUT` of a resumable upload does instead of succeeding.
enum UploadFault {
  /// Answers 401 without storing anything.
  unauthorized,

  /// Stores the first half of the body, then answers 503.
  serverErrorAfterHalf,

  /// Stores the first half of the body, then drops the connection.
  dropAfterHalf,
}

/// An in-memory Google Drive v3, served through a [MockClient].
///
/// Implements exactly the REST calls `DriveBackupStorageClient`,
/// `DriveBackupFolderResolver`, `DriveSyncTransport` and
/// `DrivePantryMembership` emit — and fails the test loudly on anything
/// else, including a query clause it does not understand — so the tests prove
/// the adapter speaks the protocol, not merely that it calls *something*.
///
/// Authorization is checked on every request: a token in [revokedTokens], or
/// a missing header, gets a 401.
class FakeDriveServer {
  static const String folderMimeType = 'application/vnd.google-apps.folder';
  static const String host = 'www.googleapis.com';

  /// Every file, by id, trashed ones included.
  final Map<String, FakeDriveFile> files = <String, FakeDriveFile>{};

  /// Tokens the server rejects with 401.
  final Set<String> revokedTokens = <String>{};

  /// Every request, as `METHOD path?query`, in order.
  final List<String> log = <String>[];

  /// `Authorization` headers seen, in order.
  final List<String?> authorizations = <String?>[];

  /// Faults applied to the next data `PUT`s of resumable uploads, in order.
  final List<UploadFault> uploadFaults = <UploadFault>[];

  /// When set, every request is answered with this status and a Drive error
  /// body carrying [forcedReason].
  int? forcedStatus;

  /// `reason` of the [forcedStatus] error body.
  String? forcedReason;

  /// When set, every request throws this, as a dropped connection would.
  Object? networkFailure;

  /// Ids whose permission list is answered with a 403.
  final Set<String> unreadablePermissions = <String>{};

  /// Upper bound on `pageSize`, to exercise pagination with few files.
  int maxPageSize = 100;

  /// Number of resumable sessions opened.
  int sessionsStarted = 0;

  int _nextId = 0;
  final Map<String, _Session> _sessions = <String, _Session>{};

  /// A client whose requests reach this server.
  http.Client client() => MockClient(_handle);

  /// Adds a folder.
  FakeDriveFile addFolder(
    String name, {
    String parent = 'root',
    Map<String, String>? appProperties,
  }) => _add(
    name: name,
    mimeType: folderMimeType,
    parents: <String>[parent],
    appProperties: appProperties,
  );

  /// Adds a regular file with [bytes].
  FakeDriveFile addFile(
    String name, {
    required String parent,
    List<int> bytes = const <int>[1, 2, 3],
    String mimeType = 'application/x-sqlite3',
  }) => _add(
    name: name,
    mimeType: mimeType,
    parents: <String>[parent],
    bytes: Uint8List.fromList(bytes),
  );

  /// Shares [id] with [email] from Drive itself, under [permissionId].
  void share(String id, String permissionId, String email) {
    files[id]!.permissions[permissionId] = <String, Object?>{
      'id': permissionId,
      'type': 'user',
      'role': 'writer',
      'emailAddress': email,
    };
  }

  /// Grants [file] gets from its parent folders.
  Map<String, Map<String, Object?>> _inherited(FakeDriveFile file) => {
    for (final parent in file.parents) ...?files[parent]?.permissions,
  };

  /// Non-trashed children of [parentId].
  List<FakeDriveFile> childrenOf(String parentId) => files.values
      .where((f) => !f.trashed && f.parents.contains(parentId))
      .toList();

  FakeDriveFile _add({
    required String name,
    required String mimeType,
    required List<String> parents,
    Map<String, String>? appProperties,
    Uint8List? bytes,
  }) {
    final id = 'id${_nextId++}';
    final file = FakeDriveFile(
      id: id,
      name: name,
      mimeType: mimeType,
      parents: parents,
      createdOrder: _nextId,
      appProperties: appProperties,
      bytes: bytes,
    );
    files[id] = file;
    return file;
  }

  Future<http.Response> _handle(http.Request request) async {
    final url = request.url;
    log.add(
      '${request.method} ${url.path}${url.hasQuery ? '?${url.query}' : ''}',
    );
    authorizations.add(request.headers['Authorization']);
    if (networkFailure != null) {
      throw networkFailure!;
    }
    if (url.host != host) {
      throw StateError('Unexpected host ${url.host}');
    }
    final auth = request.headers['Authorization'];
    if (auth == null ||
        !auth.startsWith('Bearer ') ||
        revokedTokens.contains(auth.substring('Bearer '.length))) {
      return _error(401, 'authError', 'Invalid Credentials');
    }
    if (forcedStatus != null) {
      return _error(forcedStatus!, forcedReason ?? 'forced', 'Forced error');
    }

    final path = url.path;
    if (path == '/upload/drive/v3/files' ||
        path.startsWith('/upload/drive/v3/files/')) {
      if (url.queryParameters['upload_id'] != null) {
        return _sessionPut(request);
      }
      return _startSession(request);
    }
    if (path == '/drive/v3/files') {
      return switch (request.method) {
        'GET' => _list(url.queryParameters),
        'POST' => _createMetadata(request),
        _ => throw StateError('Unexpected ${request.method} $path'),
      };
    }
    const prefix = '/drive/v3/files/';
    if (path.startsWith(prefix)) {
      final segments = path.substring(prefix.length).split('/');
      final id = segments.first;
      if (segments.length > 1 && segments[1] == 'permissions') {
        return _permissions(request, id, segments.skip(2).toList());
      }
      if (segments.length > 1) {
        throw StateError('Unexpected ${request.method} $path');
      }
      return switch (request.method) {
        'GET' => _get(id, url.queryParameters),
        'PATCH' => _patch(id, request),
        'DELETE' => _delete(id),
        _ => throw StateError('Unexpected ${request.method} $path'),
      };
    }
    throw StateError('Unexpected request ${request.method} $url');
  }

  http.Response _get(String id, Map<String, String> query) {
    final file = files[id];
    if (file == null) {
      return _error(404, 'notFound', 'File not found: $id.');
    }
    if (query['alt'] == 'media') {
      return http.Response.bytes(file.bytes, 200);
    }
    return _json(file.toJson());
  }

  http.Response _patch(String id, http.Request request) {
    final file = files[id];
    if (file == null) {
      return _error(404, 'notFound', 'File not found: $id.');
    }
    final body = jsonDecode(request.body) as Map<String, Object?>;
    if (body.keys.any((key) => key != 'trashed')) {
      throw StateError('Unexpected metadata update $body');
    }
    file
      ..trashed = body['trashed']! as bool
      ..version += 1;
    return _json(file.toJson());
  }

  http.Response _permissions(
    http.Request request,
    String fileId,
    List<String> rest,
  ) {
    final file = files[fileId];
    if (file == null) {
      return _error(404, 'notFound', 'File not found: $fileId.');
    }
    switch ((request.method, rest.length)) {
      case ('POST', 0):
        final body = jsonDecode(request.body) as Map<String, Object?>;
        final id = 'perm${_nextId++}';
        final permission = <String, Object?>{'id': id, ...body};
        file.permissions[id] = permission;
        file.version += 1;
        return _json(permission);
      case ('GET', 0):
        if (unreadablePermissions.contains(fileId)) {
          return _error(403, 'insufficientFilePermissions', 'Forbidden');
        }
        final all = <Map<String, Object?>>[
          <String, Object?>{
            'id': 'owner',
            'type': 'user',
            'role': 'owner',
            'emailAddress': 'owner@example.com',
            'displayName': 'Owner',
          },
          ...{..._inherited(file), ...file.permissions}.values,
        ];
        final size = maxPageSize;
        final start = int.parse(
          request.url.queryParameters['pageToken'] ?? '0',
        );
        return _json(<String, Object?>{
          'permissions': all.skip(start).take(size).toList(),
          'nextPageToken': ?(start + size < all.length
              ? '${start + size}'
              : null),
        });
      case ('DELETE', 1):
        // Assumed answer: the real one was never observed.
        if (_inherited(file).containsKey(rest.single)) {
          return _error(403, 'cannotDeletePermission', 'Inherited permission.');
        }
        if (file.permissions.remove(rest.single) == null) {
          return _error(404, 'notFound', 'Permission not found.');
        }
        file.version += 1;
        return http.Response('', 204);
      default:
        throw StateError('Unexpected ${request.method} ${request.url.path}');
    }
  }

  http.Response _delete(String id) {
    if (files.remove(id) == null) {
      return _error(404, 'notFound', 'File not found: $id.');
    }
    return http.Response('', 204);
  }

  http.Response _list(Map<String, String> query) {
    final matches = files.values.where(_parseQuery(query['q']!)).toList();
    final orderBy = query['orderBy'];
    if (orderBy == 'name desc') {
      matches.sort((a, b) => b.name.compareTo(a.name));
    } else if (orderBy == 'createdTime') {
      matches.sort((a, b) => a.createdOrder.compareTo(b.createdOrder));
    } else if (orderBy != null) {
      throw StateError('Unexpected orderBy $orderBy');
    }
    final pageSize = int.parse(query['pageSize'] ?? '100');
    final size = pageSize < maxPageSize ? pageSize : maxPageSize;
    final start = int.parse(query['pageToken'] ?? '0');
    final page = matches.skip(start).take(size).toList();
    final next = start + size < matches.length ? '${start + size}' : null;
    return _json(<String, Object?>{
      'files': [for (final f in page) f.toJson()],
      'nextPageToken': ?next,
    });
  }

  http.Response _createMetadata(http.Request request) {
    final body = jsonDecode(request.body) as Map<String, Object?>;
    final file = _add(
      name: body['name']! as String,
      mimeType: body['mimeType']! as String,
      parents: (body['parents']! as List).cast<String>(),
      appProperties: (body['appProperties'] as Map?)?.cast<String, String>(),
    );
    return _json(<String, Object?>{'id': file.id});
  }

  http.Response _startSession(http.Request request) {
    if (request.url.queryParameters['uploadType'] != 'resumable') {
      throw StateError('Only resumable uploads are expected');
    }
    final metadata = jsonDecode(request.body) as Map<String, Object?>;
    final segments = request.url.pathSegments;
    final updatedId = segments.length > 4 ? segments[4] : null;
    if (request.method != (updatedId == null ? 'POST' : 'PATCH')) {
      throw StateError('Unexpected ${request.method} ${request.url.path}');
    }
    if (updatedId != null && !files.containsKey(updatedId)) {
      return _error(404, 'notFound', 'File not found: $updatedId.');
    }
    final total = int.parse(request.headers['X-Upload-Content-Length']!);
    final id = 'session${sessionsStarted++}';
    _sessions[id] = _Session(metadata, total, updatedId);
    return http.Response(
      '',
      200,
      headers: {
        'location':
            'https://$host/upload/drive/v3/files?uploadType=resumable'
            '&upload_id=$id',
      },
    );
  }

  Future<http.Response> _sessionPut(http.Request request) async {
    final session = _sessions[request.url.queryParameters['upload_id']];
    if (session == null) {
      return _error(404, 'notFound', 'Upload session not found.');
    }
    final range = request.headers['Content-Range'];
    if (range != null && range.startsWith('bytes */')) {
      // Status query.
      if (session.created != null) {
        return _json(session.created!.toJson());
      }
      return http.Response(
        '',
        308,
        headers: {
          if (session.received.isNotEmpty)
            'range': 'bytes=0-${session.received.length - 1}',
        },
      );
    }

    var offset = 0;
    if (range != null) {
      final match = RegExp(r'^bytes (\d+)-(\d+)/(\d+)$').firstMatch(range)!;
      offset = int.parse(match.group(1)!);
    }
    if (offset != session.received.length) {
      throw StateError(
        'Upload resumed at $offset, but the session holds '
        '${session.received.length} bytes',
      );
    }
    final body = request.bodyBytes;
    final fault = uploadFaults.isEmpty ? null : uploadFaults.removeAt(0);
    switch (fault) {
      case UploadFault.unauthorized:
        return _error(401, 'authError', 'Invalid Credentials');
      case UploadFault.serverErrorAfterHalf:
        session.received.addAll(body.sublist(0, body.length ~/ 2));
        return _error(503, 'backendError', 'Backend Error');
      case UploadFault.dropAfterHalf:
        session.received.addAll(body.sublist(0, body.length ~/ 2));
        throw http.ClientException('Connection reset by peer');
      case null:
        session.received.addAll(body);
    }
    if (session.received.length < session.total) {
      return http.Response(
        '',
        308,
        headers: {'range': 'bytes=0-${session.received.length - 1}'},
      );
    }
    final bytes = Uint8List.fromList(session.received);
    final updatedId = session.updatedId;
    final file = updatedId == null
        ? _add(
            name: session.metadata['name']! as String,
            mimeType: session.metadata['mimeType']! as String,
            parents: (session.metadata['parents']! as List).cast<String>(),
            appProperties: (session.metadata['appProperties'] as Map?)
                ?.cast<String, String>(),
            bytes: bytes,
          )
        : (files[updatedId]!
            ..bytes = bytes
            ..version += 1);
    session.created = file;
    return _json(file.toJson());
  }

  /// Turns a Drive `q` into a predicate, understanding only the clauses the
  /// adapter is expected to emit.
  bool Function(FakeDriveFile) _parseQuery(String q) {
    final predicates = <bool Function(FakeDriveFile)>[];
    var rest = q;
    final appProps = RegExp(
      r"appProperties has \{ key='((?:[^'\\]|\\.)*)' and "
      r"value='((?:[^'\\]|\\.)*)' \}",
    );
    final propMatch = appProps.firstMatch(rest);
    if (propMatch != null) {
      final key = _unquote(propMatch.group(1)!);
      final value = _unquote(propMatch.group(2)!);
      predicates.add((f) => f.appProperties[key] == value);
      rest = rest.replaceFirst(propMatch.group(0)!, 'true');
    }
    for (final clause in rest.split(' and ')) {
      final c = clause.trim();
      final inParents = RegExp(r"^'((?:[^'\\]|\\.)*)' in parents$")
          .firstMatch(c);
      final mimeEq = RegExp(r"^mimeType (!?=) '([^']*)'$").firstMatch(c);
      if (c == 'true') {
        continue;
      } else if (inParents != null) {
        final parent = _unquote(inParents.group(1)!);
        predicates.add((f) => f.parents.contains(parent));
      } else if (c == 'trashed = false') {
        predicates.add((f) => !f.trashed);
      } else if (mimeEq != null) {
        final negate = mimeEq.group(1) == '!=';
        final mime = mimeEq.group(2)!;
        predicates.add((f) => (f.mimeType == mime) != negate);
      } else {
        throw StateError('Fake Drive does not understand query clause "$c"');
      }
    }
    return (f) => predicates.every((p) => p(f));
  }

  static String _unquote(String s) =>
      s.replaceAll(r"\'", "'").replaceAll(r'\\', r'\');

  static http.Response _json(Map<String, Object?> body) => http.Response(
    jsonEncode(body),
    200,
    headers: {'content-type': 'application/json; charset=UTF-8'},
  );

  static http.Response _error(int status, String reason, String message) =>
      http.Response(
        jsonEncode(<String, Object?>{
          'error': <String, Object?>{
            'code': status,
            'message': message,
            'errors': [
              <String, Object?>{'reason': reason, 'message': message},
            ],
          },
        }),
        status,
        headers: {'content-type': 'application/json; charset=UTF-8'},
      );
}

class _Session {
  _Session(this.metadata, this.total, this.updatedId);

  /// The file being overwritten, or `null` for a new one.
  final String? updatedId;

  final Map<String, Object?> metadata;
  final int total;
  final List<int> received = <int>[];
  FakeDriveFile? created;
}

/// An access token source whose token rotates when the current one is
/// cleared, like the platform cache after `clearAuthorizationToken`.
class RotatingTokens implements AccessTokenSource {
  RotatingTokens([List<String>? tokens])
    : _tokens = tokens ?? <String>['token-1', 'token-2', 'token-3'];

  final List<String> _tokens;
  int _index = 0;

  /// When `false`, [silentAccessToken] answers `null`: the user must
  /// reauthorize.
  bool available = true;

  /// Tokens passed to [clearAccessToken], in order.
  final List<String> cleared = <String>[];

  @override
  Future<String?> silentAccessToken() async =>
      available && _index < _tokens.length ? _tokens[_index] : null;

  @override
  Future<void> clearAccessToken(String accessToken) async {
    cleared.add(accessToken);
    if (_index < _tokens.length && _tokens[_index] == accessToken) {
      _index++;
    }
  }

  /// The token currently handed out.
  String? get current => _index < _tokens.length ? _tokens[_index] : null;
}
