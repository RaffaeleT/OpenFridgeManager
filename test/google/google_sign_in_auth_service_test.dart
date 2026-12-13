import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:open_fridge_manager/data/google/google_scopes.dart';
import 'package:open_fridge_manager/data/google/google_sign_in_auth_service.dart';

/// `GoogleSignInAuthService` over a fake of the plugin's app-facing API.
///
/// The point under test (ADR-11, D1; C6): background tokens never go through
/// `attemptLightweightAuthentication`, which on Android may show the account
/// bottom sheet when auto-selection fails (`google_sign_in_android` 7.2.20).
void main() {
  late _FakeSignIn signIn;
  late GoogleSignInAuthService service;

  setUp(() {
    signIn = _FakeSignIn();
    service = GoogleSignInAuthService(serverClientId: 'web-id', signIn: signIn);
  });

  test('a silent token after a restart never runs the lightweight '
      'authentication, which may show UI', () async {
    // What the old path relied on: an account the lightweight call would
    // have "silently" restored.
    signIn.lightweightAccount = _FakeAccount(_FakeAuthorization('bound'));

    final token = await service.silentAccessTokenFor(const [
      googleDriveFileScope,
    ]);

    expect(signIn.lightweightCalls, 0);
    expect(signIn.authenticateCalls, 0);
    expect(token, 'account-less');
    expect(signIn.accountLess.silentRequests, [
      [googleDriveFileScope],
    ]);
    expect(signIn.accountLess.promptRequests, isEmpty);
  });

  test('no grant: null, still without any interactive call', () async {
    signIn.accountLess.token = null;

    expect(await service.silentAccessToken(), isNull);
    expect(signIn.lightweightCalls, 0);
    expect(signIn.authenticateCalls, 0);
    expect(signIn.accountLess.promptRequests, isEmpty);
  });

  test(
    'after connect, silent tokens are bound to the connected account',
    () async {
      final bound = _FakeAuthorization('bound');
      signIn.lightweightAccount = _FakeAccount(bound);

      await service.connect(scopes: const [googleDriveScope]);
      final token = await service.silentAccessTokenFor(const [
        googleDriveScope,
      ]);

      expect(token, 'bound');
      expect(bound.promptRequests, [
        [googleDriveScope],
      ]);
      expect(bound.silentRequests, [
        [googleDriveScope],
      ]);
      expect(signIn.accountLess.silentRequests, isEmpty);
    },
  );

  test('the default scopes, the backup\'s, are drive.file only: connecting '
      'and silent tokens never ask for drive (ADR-11, E10)', () async {
    final bound = _FakeAuthorization('bound');
    signIn.lightweightAccount = _FakeAccount(bound);

    // What the backup does: `connect()` and `silentAccessToken()` with no
    // scopes of their own.
    await service.connect();
    await service.silentAccessToken();

    expect(bound.promptRequests, [
      [googleDriveFileScope],
    ]);
    expect(bound.silentRequests, [
      [googleDriveFileScope],
    ]);
    expect(defaultGoogleScopes, isNot(contains(googleDriveScope)));
  });

  test('without a server client id nothing reaches the plugin', () async {
    final unconfigured = GoogleSignInAuthService(
      serverClientId: '',
      signIn: signIn,
    );

    expect(await unconfigured.silentAccessToken(), isNull);
    expect(signIn.initializeCalls, 0);
  });
}

class _FakeSignIn implements GoogleSignIn {
  int initializeCalls = 0;
  int lightweightCalls = 0;
  int authenticateCalls = 0;
  GoogleSignInAccount? lightweightAccount;
  final _FakeAuthorization accountLess = _FakeAuthorization('account-less');

  @override
  Future<void> initialize({
    String? clientId,
    String? serverClientId,
    String? nonce,
    String? hostedDomain,
  }) async {
    initializeCalls++;
  }

  @override
  Future<GoogleSignInAccount?>? attemptLightweightAuthentication({
    bool reportAllExceptions = false,
  }) async {
    lightweightCalls++;
    return lightweightAccount;
  }

  @override
  bool supportsAuthenticate() => true;

  @override
  Future<GoogleSignInAccount> authenticate({
    List<String> scopeHint = const <String>[],
  }) async {
    authenticateCalls++;
    throw const GoogleSignInException(code: GoogleSignInExceptionCode.canceled);
  }

  @override
  GoogleSignInAuthorizationClient get authorizationClient => accountLess;

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAccount implements GoogleSignInAccount {
  _FakeAccount(this.authorizationClient);

  @override
  final GoogleSignInAuthorizationClient authorizationClient;

  @override
  String get email => 'a@example.com';

  @override
  String get id => 'account-a';

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAuthorization implements GoogleSignInAuthorizationClient {
  _FakeAuthorization(this.token);

  String? token;
  final List<List<String>> silentRequests = <List<String>>[];
  final List<List<String>> promptRequests = <List<String>>[];

  @override
  Future<GoogleSignInClientAuthorization?> authorizationForScopes(
    List<String> scopes,
  ) async {
    silentRequests.add(scopes);
    final value = token;
    return value == null
        ? null
        : GoogleSignInClientAuthorization(accessToken: value);
  }

  @override
  Future<GoogleSignInClientAuthorization> authorizeScopes(
    List<String> scopes,
  ) async {
    promptRequests.add(scopes);
    return GoogleSignInClientAuthorization(accessToken: token ?? 'granted');
  }

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
