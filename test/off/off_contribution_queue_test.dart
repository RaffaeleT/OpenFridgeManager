import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/off/off_contribution_failure_reason.dart';
import 'package:open_fridge_manager/data/off/off_contribution_payload.dart';
import 'package:open_fridge_manager/data/off/off_contribution_queue.dart';
import 'package:open_fridge_manager/data/secure/off_credentials_resolver.dart';
import 'package:open_fridge_manager/data/secure/off_credentials_store.dart';

import '../settings/fake_off_credentials_store.dart';
import 'fake_off_write_client.dart';

void main() {
  late FakeOffWriteClient writeClient;
  late FakeOffCredentialsStore credentialsStore;
  late OffContributionQueue queue;

  const payload = OffContributionPayload(
    barcode: '0000000000000',
    name: 'Plain Yogurt',
    brand: 'Acme',
    quantity: '500 g',
    offCategoryTag: 'en:dairies',
  );

  const credentials = OffCredentials(username: 'alice', password: 'secret');

  /// Stands in for the developer account a release build injects via
  /// `--dart-define`. Passed explicitly to [OffCredentialsResolver] because
  /// [String.fromEnvironment] is fixed at compile time and cannot be varied
  /// from a test.
  const fallbackCredentials = OffCredentials(
    username: 'off-app-fallback',
    password: 'fallback-secret',
  );

  setUp(() {
    writeClient = FakeOffWriteClient();
    credentialsStore = FakeOffCredentialsStore();
    queue = OffContributionQueue(
      writeClient,
      credentialsStore,
      initialBackoff: const Duration(milliseconds: 10),
      maxBackoff: const Duration(milliseconds: 100),
    );
  });

  group('no account at all (no user credentials, no build-time fallback)', () {
    // The queue resolves credentials through whatever OffCredentialsStore it
    // is given. In production that is an OffCredentialsResolver, which only
    // ever returns null when the user has configured nothing *and* the build
    // carries no fallback account. Injecting an empty FakeOffCredentialsStore
    // reproduces exactly that state, so these expectations still describe the
    // real "nothing to send with" case.
    test('never calls the write client and does not crash', () async {
      await queue.enqueue(payload);

      expect(writeClient.callCount, 0);
      expect(queue.status.pending, 1);
      expect(queue.status.succeeded, 0);
      expect(queue.status.abandoned, 0);
    });
  });

  group('fallback account only', () {
    test('sends with the fallback credentials when the user has none', () async {
      // A build carrying the developer fallback, with nothing in the user's
      // keystore: the resolver must hand the fallback to the write client
      // rather than stalling the queue.
      final resolver = OffCredentialsResolver(
        FakeOffCredentialsStore(),
        fallback: fallbackCredentials,
      );
      final fallbackQueue = OffContributionQueue(writeClient, resolver);

      await fallbackQueue.enqueue(payload);

      expect(writeClient.callCount, 1);
      expect(writeClient.receivedCredentials.single, fallbackCredentials);
      expect(fallbackQueue.status.succeeded, 1);
      expect(fallbackQueue.status.pending, 0);
      expect(fallbackQueue.status.abandoned, 0);
    });

    test('a configured user account takes precedence over the fallback', () async {
      final userStore = FakeOffCredentialsStore();
      await userStore.save(credentials);
      final resolver = OffCredentialsResolver(
        userStore,
        fallback: fallbackCredentials,
      );
      final userQueue = OffContributionQueue(writeClient, resolver);

      await userQueue.enqueue(payload);

      expect(writeClient.receivedCredentials.single, credentials);
      expect(userQueue.status.succeeded, 1);
    });
  });

  group('successful send', () {
    test('drains the queue and reports success', () async {
      await credentialsStore.save(credentials);

      await queue.enqueue(payload);

      expect(writeClient.callCount, 1);
      expect(writeClient.sentPayloads.single, payload);
      expect(writeClient.receivedCredentials.single, credentials);
      expect(queue.status.pending, 0);
      expect(queue.status.succeeded, 1);
      expect(queue.status.abandoned, 0);
    });
  });

  group('transient failure', () {
    test('retries with backoff and eventually succeeds', () {
      fakeAsync((async) {
        credentialsStore.save(credentials);
        async.elapse(Duration.zero);

        writeClient.failuresToReturn.addAll([
          OffContributionFailureReason.offline,
          OffContributionFailureReason.timeout,
        ]);

        queue.enqueue(payload);
        async.elapse(const Duration(seconds: 1));

        expect(writeClient.callCount, 3);
        expect(queue.status.succeeded, 1);
        expect(queue.status.abandoned, 0);
        expect(queue.status.pending, 0);
      });
    });

    test('is abandoned after maxAttempts transient failures', () {
      fakeAsync((async) {
        credentialsStore.save(credentials);
        async.elapse(Duration.zero);

        writeClient.alwaysFail = OffContributionFailureReason.serverError;

        queue.enqueue(payload);
        async.elapse(const Duration(seconds: 10));

        expect(writeClient.callCount, queue.maxAttempts);
        expect(queue.status.succeeded, 0);
        expect(queue.status.abandoned, 1);
        expect(queue.status.pending, 0);
      });
    });
  });

  group('permanent failure', () {
    test('unauthorized is never retried', () async {
      await credentialsStore.save(credentials);
      writeClient.alwaysFail = OffContributionFailureReason.unauthorized;

      await queue.enqueue(payload);

      expect(writeClient.callCount, 1);
      expect(queue.status.succeeded, 0);
      expect(queue.status.abandoned, 1);
      expect(queue.status.pending, 0);
    });

    test('rejected payload is never retried', () async {
      await credentialsStore.save(credentials);
      writeClient.alwaysFail = OffContributionFailureReason.rejected;

      await queue.enqueue(payload);

      expect(writeClient.callCount, 1);
      expect(queue.status.succeeded, 0);
      expect(queue.status.abandoned, 1);
    });

    test('a banned fallback account is abandoned, not retried forever', () {
      // A fallback account that OFF has banned returns `unauthorized` for
      // every user of that build, and unlike a user account nobody can fix it
      // from Settings. `unauthorized` must therefore stay permanent: were it
      // transient, every contribution would burn maxAttempts requests with
      // backoff against an account that can never succeed.
      fakeAsync((async) {
        final resolver = OffCredentialsResolver(
          FakeOffCredentialsStore(),
          fallback: fallbackCredentials,
        );
        final fallbackQueue = OffContributionQueue(
          writeClient,
          resolver,
          initialBackoff: const Duration(milliseconds: 10),
          maxBackoff: const Duration(milliseconds: 100),
        );
        writeClient.alwaysFail = OffContributionFailureReason.unauthorized;

        fallbackQueue.enqueue(payload);
        async.elapse(const Duration(minutes: 5));

        expect(writeClient.callCount, 1);
        expect(writeClient.receivedCredentials.single, fallbackCredentials);
        expect(fallbackQueue.status.abandoned, 1);
        expect(fallbackQueue.status.pending, 0);
      });
    });
  });

  group('non-blocking behaviour', () {
    test('enqueue never throws even when everything fails', () async {
      writeClient.alwaysFail = OffContributionFailureReason.serverError;
      // Neither a user account nor a build-time fallback (the injected store
      // is empty, so this matches an OffCredentialsResolver with no fallback
      // compiled in): the queue must not throw, must not hang the caller, and
      // must leave a clear, inspectable state.
      await expectLater(queue.enqueue(payload), completes);
      expect(queue.status.pending, 1);
    });
  });
}
