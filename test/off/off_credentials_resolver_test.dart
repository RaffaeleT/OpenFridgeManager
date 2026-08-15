import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/secure/off_credentials_resolver.dart';
import 'package:open_fridge_manager/data/secure/off_credentials_store.dart';

import '../settings/fake_off_credentials_store.dart';

void main() {
  late FakeOffCredentialsStore userStore;

  const userCredentials = OffCredentials(username: 'alice', password: 'secret');
  const fallbackCredentials = OffCredentials(
    username: 'ofm-bot',
    password: 'fallback-secret',
  );

  setUp(() {
    userStore = FakeOffCredentialsStore();
  });

  group('read', () {
    test('prefers the user account when one is configured', () async {
      await userStore.save(userCredentials);
      final resolver = OffCredentialsResolver(
        userStore,
        fallback: fallbackCredentials,
      );

      expect(await resolver.read(), userCredentials);
      expect(await resolver.currentAccountKind(), OffAccountKind.user);
    });

    test('falls back when no user account is configured', () async {
      final resolver = OffCredentialsResolver(
        userStore,
        fallback: fallbackCredentials,
      );

      expect(await resolver.read(), fallbackCredentials);
      expect(await resolver.currentAccountKind(), OffAccountKind.fallback);
    });

    test('returns null when neither account is available', () async {
      final resolver = OffCredentialsResolver(userStore);

      expect(await resolver.read(), isNull);
      expect(await resolver.currentAccountKind(), OffAccountKind.none);
      expect(resolver.hasFallback, isFalse);
    });

    test('degrades to the user store when the build has no fallback', () async {
      await userStore.save(userCredentials);
      final resolver = OffCredentialsResolver(userStore);

      expect(await resolver.read(), userCredentials);
      expect(await resolver.currentAccountKind(), OffAccountKind.user);
    });
  });

  group('empty-field guard', () {
    // The settings form does not validate its fields, so these pairs are
    // reachable in production and must not shadow the fallback.
    final unusablePairs = <String, OffCredentials>{
      'both fields empty': const OffCredentials(username: '', password: ''),
      'empty username': const OffCredentials(username: '', password: 'secret'),
      'empty password': const OffCredentials(username: 'alice', password: ''),
      'whitespace username': const OffCredentials(
        username: '   ',
        password: 'secret',
      ),
      'whitespace password': const OffCredentials(
        username: 'alice',
        password: '  \t ',
      ),
    };

    for (final entry in unusablePairs.entries) {
      test('${entry.key} resolves to the fallback', () async {
        await userStore.save(entry.value);
        final resolver = OffCredentialsResolver(
          userStore,
          fallback: fallbackCredentials,
        );

        expect(await resolver.read(), fallbackCredentials);
        expect(await resolver.currentAccountKind(), OffAccountKind.fallback);
      });

      test('${entry.key} resolves to null without a fallback', () async {
        await userStore.save(entry.value);
        final resolver = OffCredentialsResolver(userStore);

        expect(await resolver.read(), isNull);
        expect(await resolver.currentAccountKind(), OffAccountKind.none);
      });
    }

    test('keeps surrounding whitespace in an otherwise usable password',
        () async {
      const padded = OffCredentials(username: 'alice', password: ' secret ');
      await userStore.save(padded);
      final resolver = OffCredentialsResolver(
        userStore,
        fallback: fallbackCredentials,
      );

      // Trimming is only a validity check: the stored password is returned
      // verbatim, since spaces may be part of it.
      expect(await resolver.read(), padded);
    });
  });

  group('writes', () {
    test('save always targets the user store, never the fallback', () async {
      final resolver = OffCredentialsResolver(
        userStore,
        fallback: fallbackCredentials,
      );

      await resolver.save(userCredentials);

      expect(await userStore.read(), userCredentials);
      expect(await resolver.read(), userCredentials);
      expect(await resolver.currentAccountKind(), OffAccountKind.user);
    });

    test('clear removes the user account and re-exposes the fallback',
        () async {
      await userStore.save(userCredentials);
      final resolver = OffCredentialsResolver(
        userStore,
        fallback: fallbackCredentials,
      );

      await resolver.clear();

      expect(await userStore.read(), isNull);
      expect(await resolver.read(), fallbackCredentials);
      expect(await resolver.currentAccountKind(), OffAccountKind.fallback);
    });

    test('clear without a fallback leaves no account at all', () async {
      await userStore.save(userCredentials);
      final resolver = OffCredentialsResolver(userStore);

      await resolver.clear();

      expect(await resolver.read(), isNull);
      expect(await resolver.currentAccountKind(), OffAccountKind.none);
    });
  });

  group('toString', () {
    test('never exposes the fallback password', () {
      final resolver = OffCredentialsResolver(
        userStore,
        fallback: fallbackCredentials,
      );

      expect(resolver.toString(), isNot(contains('fallback-secret')));
      expect(resolver.toString(), isNot(contains('ofm-bot')));
      expect(resolver.toString(), contains('hasFallback: true'));
    });
  });
}
