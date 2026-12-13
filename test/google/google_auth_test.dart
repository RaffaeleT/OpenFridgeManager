import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:open_fridge_manager/data/google/authorized_http_client.dart';
import 'package:open_fridge_manager/data/google/google_auth_service.dart';
import 'package:open_fridge_manager/data/google/google_sign_in_auth_service.dart';

import 'fake_google_auth_service.dart';

class _Tokens implements AccessTokenSource {
  _Tokens(this.queue);
  final List<String?> queue;
  final List<String> cleared = <String>[];
  int asked = 0;

  @override
  Future<String?> silentAccessToken() async {
    asked++;
    return queue.isEmpty ? null : queue.removeAt(0);
  }

  @override
  Future<void> clearAccessToken(String accessToken) async =>
      cleared.add(accessToken);
}

void main() {
  group('AuthorizedHttpClient', () {
    test('asks for a token on every request', () async {
      final seen = <String?>[];
      final tokens = _Tokens(['a', 'b']);
      final client = AuthorizedHttpClient(
        tokens,
        inner: MockClient((r) async {
          seen.add(r.headers['Authorization']);
          return http.Response('ok', 200);
        }),
      );
      await client.get(Uri.parse('https://x/1'));
      await client.get(Uri.parse('https://x/2'));
      expect(seen, ['Bearer a', 'Bearer b']);
      expect(tokens.asked, 2);
    });

    test('on 401 clears the token and retries once with a new one', () async {
      final seen = <String?>[];
      final bodies = <String>[];
      final tokens = _Tokens(['old', 'new']);
      final client = AuthorizedHttpClient(
        tokens,
        inner: MockClient((r) async {
          seen.add(r.headers['Authorization']);
          bodies.add(utf8.decode(r.bodyBytes));
          return http.Response('', seen.length == 1 ? 401 : 200);
        }),
      );
      final response = await client.post(Uri.parse('https://x'), body: 'data');
      expect(response.statusCode, 200);
      expect(seen, ['Bearer old', 'Bearer new']);
      expect(bodies, ['data', 'data']);
      expect(tokens.cleared, ['old']);
    });

    test('a second 401 is propagated, with no third attempt', () async {
      var calls = 0;
      final tokens = _Tokens(['t1', 't2', 't3']);
      final client = AuthorizedHttpClient(
        tokens,
        inner: MockClient((r) async {
          calls++;
          return http.Response('', 401);
        }),
      );
      final response = await client.get(Uri.parse('https://x'));
      expect(response.statusCode, 401);
      expect(calls, 2);
      expect(tokens.cleared, ['t1']);
    });

    test('throws authorizationRequired when no silent token exists', () async {
      var calls = 0;
      final client = AuthorizedHttpClient(
        _Tokens([]),
        inner: MockClient((r) async {
          calls++;
          return http.Response('', 200);
        }),
      );
      await expectLater(
        client.get(Uri.parse('https://x')),
        throwsA(isA<GoogleAuthorizationRequiredException>()),
      );
      expect(calls, 0);
    });

    test('a streamed request is not replayed after a 401', () async {
      var calls = 0;
      final tokens = _Tokens(['t1', 't2']);
      final client = AuthorizedHttpClient(
        tokens,
        inner: MockClient.streaming((r, body) async {
          calls++;
          await body.drain<void>();
          return http.StreamedResponse(const Stream.empty(), 401);
        }),
      );
      final request = http.StreamedRequest('PUT', Uri.parse('https://x'))
        ..sink.close();
      final response = await client.send(request);
      expect(response.statusCode, 401);
      expect(calls, 1);
      expect(tokens.cleared, ['t1']);
    });
  });

  group('GoogleSignInAuthService availability', () {
    test(
      'is unavailable without a server client id and does not crash',
      () async {
        final service = GoogleSignInAuthService(serverClientId: '');
        expect(service.isAvailable, isFalse);
        expect(service.currentAccount, isNull);
        expect(await service.restoreSession(), isNull);
        expect(await service.silentAccessToken(), isNull);
        await service.signOut();
        await service.disconnect();
        await expectLater(service.connect(), throwsStateError);
      },
    );

    test('is available with a server client id', () {
      expect(GoogleSignInAuthService(serverClientId: 'x').isAvailable, isTrue);
    });
  });

  group('FakeGoogleAuthService', () {
    const account = GoogleAccount(id: '1', email: 'a@b.c');

    test('silent token is null until connect, never prompts', () async {
      final fake = FakeGoogleAuthService(account: account);
      expect(await fake.silentAccessToken(), isNull);
      expect(fake.connectCalls, 0);
      expect(await fake.connect(), account);
      expect(await fake.silentAccessToken(), 'token-1');
      expect(fake.currentAccount, account);
    });

    test('cancel leaves it disconnected; disconnect clears', () async {
      final fake = FakeGoogleAuthService();
      expect(await fake.connect(), isNull);
      expect(await fake.silentAccessToken(), isNull);
      fake.account = account;
      await fake.connect();
      await fake.disconnect();
      expect(fake.currentAccount, isNull);
    });

    test('drives the authorized client through the extension', () async {
      final fake = FakeGoogleAuthService(account: account);
      await fake.connect();
      final client = fake.authorizedClient(
        MockClient(
          (r) async => http.Response(r.headers['Authorization']!, 200),
        ),
      );
      expect((await client.get(Uri.parse('https://x'))).body, 'Bearer token-1');
    });
  });
}
