import 'package:google_sign_in/google_sign_in.dart';

import 'google_auth_service.dart';
import 'google_scopes.dart';

/// OAuth *web* client id, passed with `--dart-define=GOOGLE_SERVER_CLIENT_ID=…`.
///
/// `google_sign_in_android` fails with "serverClientId must be provided on
/// Android" without it when there is no `google-services.json`. Empty means
/// Google features are not configured (see `docs/drive-setup.md`).
const String googleServerClientId = String.fromEnvironment(
  'GOOGLE_SERVER_CLIENT_ID',
);

/// [GoogleAuthService] backed by `google_sign_in` 7.x.
///
/// Not unit-tested: it is a thin shell over platform UI. Everything with logic
/// lives in [AuthorizedHttpClient] and is tested against fakes.
///
/// The plugin's silent calls (`attemptLightweightAuthentication`,
/// `authorizationForScopes`) are the only ones used outside [connect];
/// `authorizeScopes` and `authenticate` are reachable only through [connect],
/// which the UI calls from a user action.
class GoogleSignInAuthService implements GoogleAuthService {
  /// Creates the service. [serverClientId] defaults to the compile-time
  /// `GOOGLE_SERVER_CLIENT_ID`; [signIn] to the plugin singleton.
  GoogleSignInAuthService({
    String serverClientId = googleServerClientId,
    List<String> scopes = defaultGoogleScopes,
    GoogleSignIn? signIn,
  }) : _serverClientId = serverClientId, // ignore: prefer_initializing_formals
       _scopes = scopes, // ignore: prefer_initializing_formals
       _signIn = signIn ?? GoogleSignIn.instance;

  final String _serverClientId;
  final List<String> _scopes;
  final GoogleSignIn _signIn;

  Future<void>? _initialization;
  GoogleSignInAccount? _account;

  @override
  bool get isAvailable => _serverClientId.isNotEmpty;

  @override
  GoogleAccount? get currentAccount => _toAccount(_account);

  /// `initialize` must run once and be awaited before any other call; the
  /// future is memoized so concurrent first callers share it.
  Future<void> _ensureInitialized() {
    return _initialization ??= _signIn.initialize(
      serverClientId: _serverClientId,
    );
  }

  @override
  Future<GoogleAccount?> restoreSession() async {
    if (!isAvailable) {
      return null;
    }
    await _ensureInitialized();
    // Null future: the platform reports sign-in through events only (web).
    _account = await _signIn.attemptLightweightAuthentication();
    return currentAccount;
  }

  @override
  Future<GoogleAccount?> connect({List<String>? scopes}) async {
    final requested = scopes ?? _scopes;
    if (!isAvailable) {
      throw StateError('GOOGLE_SERVER_CLIENT_ID is not configured.');
    }
    await _ensureInitialized();
    try {
      var account =
          _account ?? await _signIn.attemptLightweightAuthentication();
      if (account == null) {
        if (!_signIn.supportsAuthenticate()) {
          throw StateError('Programmatic Google sign-in is not supported.');
        }
        account = await _signIn.authenticate(scopeHint: requested);
      }
      _account = account;
      await account.authorizationClient.authorizeScopes(requested);
      return currentAccount;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<String?> silentAccessToken() => silentAccessTokenFor(_scopes);

  @override
  Future<String?> silentAccessTokenFor(List<String> scopes) async {
    if (!isAvailable) {
      return null;
    }
    if (_account == null) {
      await restoreSession();
    }
    final account = _account;
    if (account == null) {
      return null;
    }
    final authorization = await account.authorizationClient
        .authorizationForScopes(scopes);
    return authorization?.accessToken;
  }

  @override
  Future<void> clearAccessToken(String accessToken) async {
    await _ensureInitialized();
    await _signIn.authorizationClient.clearAuthorizationToken(
      accessToken: accessToken,
    );
  }

  @override
  Future<void> signOut() async {
    if (!isAvailable) {
      return;
    }
    await _ensureInitialized();
    _account = null;
    await _signIn.signOut();
  }

  @override
  Future<void> disconnect() async {
    if (!isAvailable) {
      return;
    }
    await _ensureInitialized();
    _account = null;
    await _signIn.disconnect();
  }

  static GoogleAccount? _toAccount(GoogleSignInAccount? account) =>
      account == null
      ? null
      : GoogleAccount(id: account.id, email: account.email);
}
