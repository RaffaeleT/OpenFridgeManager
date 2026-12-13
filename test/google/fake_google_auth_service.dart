import 'package:open_fridge_manager/data/google/google_auth_service.dart';

/// An in-memory [GoogleAuthService]: no plugin, no network, no UI.
///
/// Mirrors the real contract: [silentAccessToken] never prompts and returns
/// `null` until [connect] succeeded; [connect] is the only interactive call.
class FakeGoogleAuthService implements GoogleAuthService {
  /// Creates a fake; set [isAvailable] to `false` to simulate a build without
  /// `GOOGLE_SERVER_CLIENT_ID`.
  FakeGoogleAuthService({this.isAvailable = true, this.account});

  @override
  final bool isAvailable;

  /// The account [connect] signs in, or `null` to simulate the user canceling.
  GoogleAccount? account;

  GoogleAccount? _current;

  /// Token returned by [silentAccessToken] while connected.
  String token = 'token-1';

  /// Tokens passed to [clearAccessToken], in call order.
  final List<String> cleared = <String>[];

  /// Number of calls to [connect].
  int connectCalls = 0;

  /// Scopes passed to the last [connect]; `null` when it used the default.
  List<String>? connectScopes;

  @override
  GoogleAccount? get currentAccount => _current;

  @override
  Future<GoogleAccount?> restoreSession() async => _current;

  @override
  Future<GoogleAccount?> connect({List<String>? scopes}) async {
    connectCalls++;
    connectScopes = scopes;
    return _current = account;
  }

  @override
  Future<String?> silentAccessToken() async => _current == null ? null : token;

  /// Scopes of every [silentAccessTokenFor] call, in order.
  final List<List<String>> silentScopes = <List<String>>[];

  @override
  Future<String?> silentAccessTokenFor(List<String> scopes) {
    silentScopes.add(scopes);
    return silentAccessToken();
  }

  @override
  Future<void> clearAccessToken(String accessToken) async {
    cleared.add(accessToken);
  }

  @override
  Future<void> signOut() async {
    _current = null;
  }

  @override
  Future<void> disconnect() async {
    _current = null;
  }
}
