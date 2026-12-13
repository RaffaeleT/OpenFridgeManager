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

  @override
  GoogleAccount? get currentAccount => _current;

  @override
  Future<GoogleAccount?> restoreSession() async => _current;

  @override
  Future<GoogleAccount?> connect() async {
    connectCalls++;
    return _current = account;
  }

  @override
  Future<String?> silentAccessToken() async => _current == null ? null : token;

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
