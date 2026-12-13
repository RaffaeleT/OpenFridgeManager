import 'package:http/http.dart' as http;

import 'google_auth_service.dart';

/// An [http.Client] that authorizes each request with a freshly requested
/// access token.
///
/// The token is **never cached here**: the platform owns the token cache and
/// its expiry, so asking on every request is both correct and cheap. On a 401
/// the rejected token is cleared and the request is retried **once** with a new
/// one; a second 401 is returned to the caller as is.
///
/// Only requests whose body can be replayed ([http.Request]) are retried. A
/// streamed or multipart body is consumed by the first attempt, and buffering
/// it would defeat streaming uploads; for those the token is still cleared and
/// the 401 is returned, so the caller's own next attempt gets a fresh token.
///
/// When no token is available without UI, [send] throws
/// [GoogleAuthorizationRequiredException]; this client never prompts.
class AuthorizedHttpClient extends http.BaseClient {
  /// Creates a client over [_tokens]; [inner] defaults to a plain client.
  AuthorizedHttpClient(this._tokens, {http.Client? inner})
    : _inner = inner ?? http.Client();

  final AccessTokenSource _tokens;
  final http.Client _inner;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final token = await _requireToken();
    final retryable = request is http.Request ? _copy(request) : null;

    final response = await _inner.send(_authorize(request, token));
    if (response.statusCode != 401) {
      return response;
    }
    await _tokens.clearAccessToken(token);
    if (retryable == null) {
      return response;
    }
    await response.stream.drain<void>();
    final fresh = await _requireToken();
    return _inner.send(_authorize(retryable, fresh));
  }

  Future<String> _requireToken() async {
    final token = await _tokens.silentAccessToken();
    if (token == null) {
      throw const GoogleAuthorizationRequiredException();
    }
    return token;
  }

  static http.BaseRequest _authorize(http.BaseRequest request, String token) {
    request.headers['Authorization'] = 'Bearer $token';
    return request;
  }

  /// A pristine copy of [request], taken before the first attempt finalizes it.
  static http.Request _copy(http.Request request) {
    return http.Request(request.method, request.url)
      ..headers.addAll(request.headers)
      ..bodyBytes = request.bodyBytes
      ..followRedirects = request.followRedirects
      ..maxRedirects = request.maxRedirects
      ..persistentConnection = request.persistentConnection;
  }

  @override
  void close() => _inner.close();
}
