import 'dart:convert';

import 'package:http/http.dart' as http;

import '../backup/drive_backup_storage_client.dart';
import '../google/google_auth_service.dart';
import 'drive_pantry_rest.dart';
import 'sync_transport.dart';

/// [SyncTransport] over the Google Drive v3 REST API (ADR-11, D3): the pantry
/// is one JSON file, `Open Fridge Manager/Dispensa condivisa`, in the Drive of
/// whoever created it. Transport only: what the content means is the engine's
/// business.
///
/// - **Never any UI**: tokens are silent; without one every operation fails
///   with [SyncTransportFailure.authorizationRequired].
/// - **A trashed file is [SyncTransportFailure.notFound]**: Drive keeps
///   serving it to who had access until it is deleted for good, while for
///   the pantry the owner trashing it means it is gone (D6). [fetchVersion],
///   which the engine calls before reading, is where this is checked.
/// - **Uploads overwrite**, through a resumable session: the content is
///   replaced only once all of it has arrived.
class DriveSyncTransport implements SyncTransport {
  /// Creates a transport. [tokens] must yield tokens for the pantry scopes.
  DriveSyncTransport({
    required AccessTokenSource tokens,
    HttpClientFactory? httpClientFactory,
    Duration requestTimeout = DrivePantryRest.defaultRequestTimeout,
  }) : _rest = DrivePantryRest(
         tokens,
         httpClientFactory: httpClientFactory,
         requestTimeout: requestTimeout,
       );

  /// Name of the pantry file.
  static const String fileName = 'Dispensa condivisa';

  /// MIME type of the pantry file.
  static const String mimeType = 'application/json';

  /// `appProperties` value (under [DriveBackupFolderResolver.roleKey]) marking
  /// the pantry file, so the owner's other devices find it.
  static const String pantryFileRole = 'pantryFile';

  final DrivePantryRest _rest;

  @override
  Future<String> fetchVersion(String fileId) {
    return _rest.run('read the pantry version', (client) async {
      final file = await _rest.sendForJson(
        client,
        http.Request(
          'GET',
          DrivePantryRest.files(
            [DrivePantryRest.checkId(fileId)],
            {'fields': 'version,trashed'},
          ),
        ),
      );
      if (file['trashed'] == true) {
        throw const SyncTransportException(
          SyncTransportFailure.notFound,
          'The pantry file is in the trash.',
        );
      }
      return _version(file);
    });
  }

  @override
  Future<String> download(String fileId) {
    return _rest.run('download the pantry', (client) async {
      final response = await _rest.send(
        client,
        http.Request(
          'GET',
          DrivePantryRest.files(
            [DrivePantryRest.checkId(fileId)],
            {'alt': 'media'},
          ),
        ),
      );
      if (response.statusCode != 200) {
        throw DrivePantryRest.failureOf(response);
      }
      // A truncated body would fail validation, and the engine does not read
      // a refused version again: report it as the network failure it is.
      final expected = response.contentLength;
      if (expected != null && response.bodyBytes.length != expected) {
        throw http.ClientException(
          'Download truncated: ${response.bodyBytes.length} of $expected '
          'bytes.',
        );
      }
      return utf8.decode(response.bodyBytes);
    });
  }

  @override
  Future<String> upload(String fileId, String content) {
    return _rest.run('upload the pantry', (client) async {
      final file = await _write(
        client,
        method: 'PATCH',
        fileId: DrivePantryRest.checkId(fileId),
        metadata: const <String, Object?>{},
        content: content,
      );
      return _version(file);
    });
  }

  @override
  Future<({String fileId, String version})> create(String content) {
    return _rest.run('create the pantry', (client) async {
      final folderId = await DriveBackupFolderResolver(
        tokens: _rest.tokens,
        httpClientFactory: _rest.httpClientFactory,
      ).ensureAppFolder().timeout(_rest.requestTimeout);
      final file = await _write(
        client,
        method: 'POST',
        metadata: <String, Object?>{
          'name': fileName,
          'parents': <String>[folderId],
          'mimeType': mimeType,
          'appProperties': <String, String>{
            DriveBackupFolderResolver.roleKey: pantryFileRole,
          },
        },
        content: content,
      );
      final id = file['id'];
      if (id is! String) {
        throw const FormatException('Drive did not return a file id.');
      }
      return (fileId: id, version: _version(file));
    });
  }

  /// Writes [content] through a resumable session and returns the file as it
  /// is after the write.
  Future<Map<String, Object?>> _write(
    http.Client client, {
    required String method,
    required Map<String, Object?> metadata,
    required String content,
    String? fileId,
  }) async {
    final bytes = utf8.encode(content);
    final start = DrivePantryRest.jsonRequest(
      method,
      DrivePantryRest.uploads(fileId, {
        'uploadType': 'resumable',
        'fields': 'id,version',
      }),
      metadata,
    );
    start.headers['X-Upload-Content-Type'] = mimeType;
    start.headers['X-Upload-Content-Length'] = '${bytes.length}';
    final session = await _rest.send(client, start);
    if (session.statusCode != 200) {
      throw DrivePantryRest.failureOf(session);
    }
    final location = session.headers['location'];
    if (location == null) {
      throw const FormatException('Drive did not return an upload session.');
    }

    final put = http.Request('PUT', Uri.parse(location))
      ..headers['Content-Type'] = mimeType
      ..bodyBytes = bytes;
    final response = await _rest.send(client, put);
    final status = response.statusCode;
    // An incomplete or expired session says nothing about the file itself:
    // the next cycle opens a new one.
    if (status == 308 || status == 404 || status == 410) {
      throw SyncTransportException(
        SyncTransportFailure.network,
        'The upload session ended with HTTP $status.',
      );
    }
    if (status != 200 && status != 201) {
      throw DrivePantryRest.failureOf(response);
    }
    return DrivePantryRest.decodeObject(response);
  }

  static String _version(Map<String, Object?> file) {
    final version = file['version'];
    if (version is! String) {
      throw const FormatException('Drive did not return a file version.');
    }
    return version;
  }
}
