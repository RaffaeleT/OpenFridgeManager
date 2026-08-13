import 'dart:async';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;

/// The signed-in Google account, reduced to what this app stores and displays.
class DriveAccount {
  /// Creates an account descriptor.
  const DriveAccount({required this.id, required this.email});

  /// Stable Google account id.
  final String id;

  /// Account email, shown in Settings and persisted in `app_settings`.
  final String email;

  @override
  String toString() => 'DriveAccount($email)';
}

/// Google authentication and Drive authorization.
///
/// Split from [DriveApiClient] because the two have different failure modes and
/// different test strategies: authentication cannot be faked meaningfully (it
/// is entirely platform UI), while the API surface can.
abstract interface class DriveAuth {
  /// Restores a previous session without showing UI, returning `null` when
  /// there is nothing to restore.
  Future<DriveAccount?> restoreSession();

  /// Runs the interactive sign-in flow and requests the backup scope.
  ///
  /// Returns `null` when the user cancels.
  Future<DriveAccount?> signIn();

  /// Signs out and forgets the cached authorization.
  Future<void> signOut();

  /// Returns an authenticated [http.Client] for the Drive API, or `null` when
  /// no valid authorization is available without user interaction.
  ///
  /// Callers must [http.Client.close] the returned client.
  Future<http.Client?> authorizedClient({bool promptIfNecessary = false});
}

/// [DriveAuth] backed by `google_sign_in` 7.x.
///
/// # Why this does not use `extension_google_sign_in_as_googleapis_auth`
///
/// That package exposes `GoogleSignInAccount.authHeaders`, an API that
/// `google_sign_in` 7.0 removed when it split authentication from
/// authorization; it is not a dependency of this project and does not apply to
/// the installed 7.2.0. The replacement is built in:
/// [GoogleSignInAuthorizationClient.authorizationHeaders] returns exactly the
/// `Authorization: Bearer …` map `googleapis` needs, so the authenticated
/// client is a five-line [http.BaseClient] over those headers
/// ([_AuthorizedClient]) with no extra dependency and no token handling of our
/// own.
///
/// # Incremental scopes
///
/// Authorization is requested for [scopes] only — `drive.appdata`, which grants
/// access to a per-app hidden folder and *nothing else in the user's Drive*.
/// In 7.x, scopes are requested against
/// [GoogleSignInAccount.authorizationClient], separately from sign-in, so a
/// later feature (the recipe RAG, which will want `drive.readonly`) can call
/// `authorizeScopes` for the additional scope on the already-signed-in account
/// without invalidating this one. Passing `scopeHint` to [GoogleSignIn.authenticate]
/// only asks the platform to *combine* the two prompts where it can; the
/// authorization result is still read back through the authorization client,
/// because the plugin documents that `scopeHint` may be ignored.
class GoogleSignInDriveAuth implements DriveAuth {
  /// Creates the auth wrapper.
  ///
  /// [signIn] defaults to the `GoogleSignIn` singleton; tests inject nothing
  /// here — this class is the part that genuinely cannot be tested without
  /// credentials, which is why everything else is kept out of it.
  GoogleSignInDriveAuth({GoogleSignIn? signIn, this.clientId})
    : _signIn = signIn ?? GoogleSignIn.instance;

  /// The OAuth scopes this app requests.
  ///
  /// `drive.appdata` is the narrowest scope that allows a backup: it can only
  /// see the hidden application data folder, so even a total compromise of
  /// this app cannot read the user's documents or photos. Chosen over
  /// `drive.file` (which would let the user see the backups in their Drive UI)
  /// because a database file the user can move or delete by accident is a
  /// support problem, and over `drive` (full access), which is grossly
  /// disproportionate and triggers Google's restricted-scope verification.
  static const List<String> scopes = <String>[drive.DriveApi.driveAppdataScope];

  /// OAuth client id, when it must be supplied from Dart rather than from the
  /// Android resource configuration.
  final String? clientId;

  final GoogleSignIn _signIn;
  Future<void>? _initialization;
  DriveAccount? _account;

  /// Initializes the plugin exactly once.
  ///
  /// `GoogleSignIn.initialize` must be called once and awaited before any
  /// other call, and calling it twice is documented as undefined behaviour.
  /// Since [connect], [restoreSession] and [authorizedClient] can all be the
  /// first call in a session — and `backupNow` can race a user tapping
  /// *Connect* — the future is memoized rather than guarded by a bool, so
  /// concurrent callers await the *same* initialization instead of starting a
  /// second one.
  Future<void> _ensureInitialized() {
    return _initialization ??= _signIn.initialize(clientId: clientId);
  }

  @override
  Future<DriveAccount?> restoreSession() async {
    await _ensureInitialized();
    final attempt = _signIn.attemptLightweightAuthentication();
    if (attempt == null) {
      // The platform reports sign-in through the event stream only (web
      // FedCM). Nothing to restore synchronously; the user can still connect
      // explicitly.
      return null;
    }
    final account = await attempt;
    return _account = account == null ? null : _toAccount(account);
  }

  @override
  Future<DriveAccount?> signIn() async {
    await _ensureInitialized();
    if (!_signIn.supportsAuthenticate()) {
      throw StateError(
        'This platform does not support programmatic Google sign-in.',
      );
    }
    try {
      // `scopeHint` lets Android merge the consent screens; the authorization
      // below is still mandatory, because the hint may be ignored.
      final account = await _signIn.authenticate(scopeHint: scopes);
      await account.authorizationClient.authorizeScopes(scopes);
      return _account = _toAccount(account);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<void> signOut() async {
    await _ensureInitialized();
    _account = null;
    // `disconnect` rather than `signOut`: it also revokes the granted scopes,
    // so "disconnect" in Settings genuinely withdraws this app's access to the
    // user's Drive instead of just forgetting the local session.
    await _signIn.disconnect();
  }

  @override
  Future<http.Client?> authorizedClient({
    bool promptIfNecessary = false,
  }) async {
    await _ensureInitialized();
    final authorizationClient = await _authorizationClient();
    if (authorizationClient == null) {
      return null;
    }
    final headers = await authorizationClient.authorizationHeaders(
      scopes,
      promptIfNecessary: promptIfNecessary,
    );
    if (headers == null) {
      return null;
    }
    return _AuthorizedClient(http.Client(), headers);
  }

  Future<GoogleSignInAuthorizationClient?> _authorizationClient() async {
    if (_account != null) {
      // A cached identity is not proof of a live authorization; the headers
      // call below is what actually validates it.
      return _signIn.authorizationClient;
    }
    final restored = await restoreSession();
    return restored == null ? null : _signIn.authorizationClient;
  }

  static DriveAccount _toAccount(GoogleSignInAccount account) =>
      DriveAccount(id: account.id, email: account.email);
}

/// An [http.Client] that adds Google's authorization headers to every request.
///
/// Deliberately does not refresh tokens: `google_sign_in` owns the token cache
/// and hands out a valid access token per call, so the correct response to a
/// 401 is to ask it for headers again on the next operation, not to manage
/// refresh tokens here.
class _AuthorizedClient extends http.BaseClient {
  _AuthorizedClient(this._inner, this._headers);

  final http.Client _inner;
  final Map<String, String> _headers;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.addAll(_headers);
    return _inner.send(request);
  }

  @override
  void close() => _inner.close();
}
