import 'package:http/http.dart' as http;

import 'authorized_http_client.dart';

/// The Google account currently linked to the app, reduced to what it displays.
///
/// One account per installation (ADR-11): persisting the email in
/// `app_settings` is the job of the C2 migration, not of this layer.
class GoogleAccount {
  /// Creates an account descriptor.
  const GoogleAccount({required this.id, required this.email});

  /// Stable Google account id.
  final String id;

  /// Account email.
  final String email;

  @override
  bool operator ==(Object other) =>
      other is GoogleAccount && other.id == id && other.email == email;

  @override
  int get hashCode => Object.hash(id, email);

  @override
  String toString() => 'GoogleAccount($email)';
}

/// Thrown when a call needs a token that cannot be obtained without UI.
///
/// Background code (the automatic backup) must catch this, record the failure
/// and stop: it must never open a prompt. Only a user action in the UI may call
/// [GoogleAuthService.connect].
class GoogleAuthorizationRequiredException implements Exception {
  /// Creates the exception.
  const GoogleAuthorizationRequiredException([this.message]);

  /// Optional detail.
  final String? message;

  @override
  String toString() => message == null
      ? 'GoogleAuthorizationRequiredException'
      : 'GoogleAuthorizationRequiredException: $message';
}

/// Source of OAuth access tokens, one token per call and never cached by the
/// caller. Split from [GoogleAuthService] so the http client can be tested
/// against a minimal fake.
abstract interface class AccessTokenSource {
  /// Returns a valid access token **without any UI**, or `null` when the user
  /// must (re)authorize first.
  Future<String?> silentAccessToken();

  /// Tells the platform that [accessToken] was rejected (HTTP 401), so the
  /// next [silentAccessToken] does not return it again.
  Future<void> clearAccessToken(String accessToken);
}

/// Google authentication and authorization for Drive, with an explicit split
/// between what may run in the background and what needs the user.
abstract interface class GoogleAuthService implements AccessTokenSource {
  /// Whether Google features are configured in this build.
  ///
  /// `false` when `GOOGLE_SERVER_CLIENT_ID` was not provided (see
  /// `docs/drive-setup.md`). Drive options must not be shown then, and no
  /// other member may be relied upon.
  bool get isAvailable;

  /// The account known to the plugin right now, or `null`.
  GoogleAccount? get currentAccount;

  /// Restores a previous session; `null` when there is none. **May show the
  /// platform's account picker** (Android): call only from a user action.
  /// Tokens for background work come from [silentAccessTokenFor], which
  /// needs no session.
  Future<GoogleAccount?> restoreSession();

  /// Like [silentAccessToken], but for [scopes] instead of the default ones.
  Future<String?> silentAccessTokenFor(List<String> scopes);

  /// INTERACTIVE. Signs in if needed and requests [scopes] (the default ones
  /// when omitted), showing the platform UI. Call only from a user action.
  /// Returns `null` if the user cancels.
  Future<GoogleAccount?> connect({List<String>? scopes});

  /// Signs out locally, keeping the granted authorization.
  Future<void> signOut();

  /// Signs out and revokes the authorization granted to the app.
  Future<void> disconnect();
}

/// The silent tokens of a [GoogleAuthService] for a specific set of scopes.
class ScopedAccessTokenSource implements AccessTokenSource {
  /// Creates a source of tokens for [scopes].
  const ScopedAccessTokenSource(this._auth, this.scopes);

  final GoogleAuthService _auth;

  /// The scopes each token is asked for.
  final List<String> scopes;

  @override
  Future<String?> silentAccessToken() => _auth.silentAccessTokenFor(scopes);

  @override
  Future<void> clearAccessToken(String accessToken) =>
      _auth.clearAccessToken(accessToken);
}

/// Conveniences over any [GoogleAuthService].
extension GoogleAuthServiceHttp on GoogleAuthService {
  /// An [http.Client] that authorizes every request silently and throws
  /// [GoogleAuthorizationRequiredException] when it cannot. Callers close it.
  http.Client authorizedClient([http.Client? inner]) =>
      AuthorizedHttpClient(this, inner: inner);
}
