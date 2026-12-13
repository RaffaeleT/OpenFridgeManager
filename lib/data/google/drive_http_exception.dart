import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// An HTTP answer from the Drive API that is not a success, with Drive's
/// `reason`s. Shared by the backup adapter and the pantry transport, which
/// map it onto their own error kinds.
class DriveHttpException implements Exception {
  /// Creates the exception.
  DriveHttpException(
    this.statusCode,
    this.message, {
    this.reasons = const <String>{},
    this.wwwAuthenticate,
  });

  /// Parses Drive's error body (`{"error": {"message", "errors": [{reason}],
  /// "details": [{reason}]}}`), tolerating anything else.
  factory DriveHttpException.fromResponse(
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
    return DriveHttpException(
      statusCode,
      message,
      reasons: reasons,
      wwwAuthenticate: headers['www-authenticate'],
    );
  }

  /// HTTP status.
  final int statusCode;

  /// Drive's message, or the truncated body.
  final String message;

  /// Drive's `reason`s.
  final Set<String> reasons;

  /// The `WWW-Authenticate` header, if any.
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

  /// Whether only a new authorization can fix this answer: a 401, or a 403
  /// for a missing scope.
  bool get isAuthorizationFailure =>
      statusCode == 401 ||
      (statusCode == 403 &&
          (reasons.any(_scopeReasons.contains) ||
              (wwwAuthenticate?.contains('insufficient_scope') ?? false)));

  @override
  String toString() =>
      'HTTP $statusCode${reasons.isEmpty ? '' : ' $reasons'}: $message';
}

/// Whether [error] means the request got no HTTP answer at all.
bool isNetworkError(Object error) =>
    error is http.ClientException ||
    error is SocketException ||
    error is TlsException ||
    error is TimeoutException;
