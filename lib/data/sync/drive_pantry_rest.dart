/// The plumbing `DriveSyncTransport` and `DrivePantryMembership` share: one
/// authorized client per operation, a time limit per request and the
/// translation of every failure into a [SyncTransportException].
///
/// REST over `http`, like `DriveBackupStorageClient` and for the same reason.
/// Every request here is an [http.Request] with its whole body in memory (the
/// pantry file stays in the hundreds of KB, ADR-11 D3), so
/// `AuthorizedHttpClient` can replay any of them: the single retry of a 401
/// is its job, and nothing here retries on its own. A failed cycle is simply
/// run again later.
library;

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../backup/backup_storage_client.dart';
import '../backup/drive_backup_storage_client.dart';
import '../google/authorized_http_client.dart';
import '../google/drive_http_exception.dart';
import '../google/google_auth_service.dart';
import 'sync_transport.dart';

/// Host of the Drive API.
const String _host = 'www.googleapis.com';

/// A Drive file or permission id: nothing that could change the path or the
/// query of a request.
final RegExp _idPattern = RegExp(r'^[A-Za-z0-9_-]+$');

/// See the library documentation.
class DrivePantryRest {
  /// Creates the helper.
  DrivePantryRest(
    this.tokens, {
    HttpClientFactory? httpClientFactory,
    this.requestTimeout = defaultRequestTimeout,
  }) : httpClientFactory = httpClientFactory ?? http.Client.new;

  /// How long one request may take. A sync operation holds the `SyncGate`,
  /// which a restore waits for: a connection that hangs must not hang it.
  static const Duration defaultRequestTimeout = Duration(seconds: 60);

  /// Silent tokens for the pantry scopes.
  final AccessTokenSource tokens;

  /// Creates the unauthorized client of each operation.
  final HttpClientFactory httpClientFactory;

  /// Time limit of each request.
  final Duration requestTimeout;

  /// `/drive/v3/files[/segments…]`.
  static Uri files([
    List<String> segments = const <String>[],
    Map<String, String>? query,
  ]) => Uri.https(_host, ['/drive/v3/files', ...segments].join('/'), query);

  /// `/upload/drive/v3/files[/id]`.
  static Uri uploads(String? id, Map<String, String> query) => Uri.https(
    _host,
    id == null ? '/upload/drive/v3/files' : '/upload/drive/v3/files/$id',
    query,
  );

  /// Returns [id] if it is well formed; otherwise no such file can exist.
  static String checkId(String id) {
    if (!_idPattern.hasMatch(id)) {
      throw const SyncTransportException(
        SyncTransportFailure.notFound,
        'Not a Drive id.',
      );
    }
    return id;
  }

  /// Runs [action] on a fresh authorized client, closes it and translates
  /// every failure.
  Future<T> run<T>(
    String what,
    Future<T> Function(http.Client client) action,
  ) async {
    final client = AuthorizedHttpClient(tokens, inner: httpClientFactory());
    try {
      return await action(client);
    } on Object catch (e, stack) {
      Error.throwWithStackTrace(_translate(what, e), stack);
    } finally {
      client.close();
    }
  }

  /// Sends [request] and reads the whole answer, within [requestTimeout].
  Future<http.Response> send(http.Client client, http.Request request) => client
      .send(request)
      .then(http.Response.fromStream)
      .timeout(requestTimeout);

  /// A request with an optional JSON [body].
  static http.Request jsonRequest(String method, Uri url, [Object? body]) {
    final request = http.Request(method, url);
    if (body != null) {
      request
        ..headers['Content-Type'] = 'application/json; charset=UTF-8'
        ..bodyBytes = utf8.encode(jsonEncode(body));
    }
    return request;
  }

  /// Sends [request] and returns the JSON object of a 200 answer.
  Future<Map<String, Object?>> sendForJson(
    http.Client client,
    http.Request request,
  ) async {
    final response = await send(client, request);
    if (response.statusCode != 200) {
      throw failureOf(response);
    }
    return decodeObject(response);
  }

  /// The exception describing an unsuccessful [response].
  static DriveHttpException failureOf(http.Response response) =>
      DriveHttpException.fromResponse(
        response.statusCode,
        utf8.decode(response.bodyBytes, allowMalformed: true),
        response.headers,
      );

  /// The body of [response] as a JSON object. Decoded as UTF-8 whatever the
  /// `Content-Type` says.
  static Map<String, Object?> decodeObject(http.Response response) {
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map) {
      throw const FormatException('Drive returned an unexpected body.');
    }
    return decoded.cast<String, Object?>();
  }

  static SyncTransportException _translate(String what, Object error) {
    if (error is SyncTransportException) {
      return error;
    }
    // The app-folder calls go through `DriveBackupFolderResolver`, which
    // wraps the original error.
    final cause = error is BackupStorageException
        ? error.cause ?? error
        : error;
    final kind = switch (cause) {
      GoogleAuthorizationRequiredException() =>
        SyncTransportFailure.authorizationRequired,
      DriveHttpException() => _kindOf(cause),
      _ when isNetworkError(cause) => SyncTransportFailure.network,
      _ => SyncTransportFailure.unexpected,
    };
    return SyncTransportException(
      kind,
      'Failed to $what: $cause',
      cause is DriveHttpException
          ? SyncHttpError(cause.statusCode, cause.reasons)
          : null,
    );
  }

  /// Reasons of answers that a later attempt can get past.
  static const Set<String> _transientReasons = {
    'rateLimitExceeded',
    'userRateLimitExceeded',
    'sharingRateLimitExceeded',
    'dailyLimitExceeded',
    'RATE_LIMIT_EXCEEDED',
  };

  /// Reasons of a 403 that say nothing about this account's access to the
  /// file.
  static const Set<String> _notAccessReasons = {
    'storageQuotaExceeded',
    'accessNotConfigured',
    'SERVICE_DISABLED',
  };

  static SyncTransportFailure _kindOf(DriveHttpException error) {
    final status = error.statusCode;
    if (error.isAuthorizationFailure) {
      return SyncTransportFailure.authorizationRequired;
    }
    if (status == 404) {
      return SyncTransportFailure.notFound;
    }
    if (status == 408 ||
        status == 429 ||
        status >= 500 ||
        error.reasons.any(_transientReasons.contains)) {
      return SyncTransportFailure.network;
    }
    if (status == 403 && !error.reasons.any(_notAccessReasons.contains)) {
      return SyncTransportFailure.accessDenied;
    }
    return SyncTransportFailure.unexpected;
  }
}
