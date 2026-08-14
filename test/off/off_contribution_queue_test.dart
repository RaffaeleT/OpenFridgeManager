import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/off/off_contribution_failure_reason.dart';
import 'package:open_fridge_manager/data/off/off_contribution_payload.dart';
import 'package:open_fridge_manager/data/off/off_contribution_queue.dart';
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

  group('credentials missing', () {
    test('never calls the write client and does not crash', () async {
      await queue.enqueue(payload);

      expect(writeClient.callCount, 0);
      expect(queue.status.pending, 1);
      expect(queue.status.succeeded, 0);
      expect(queue.status.abandoned, 0);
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
  });

  group('non-blocking behaviour', () {
    test('enqueue never throws even when everything fails', () async {
      writeClient.alwaysFail = OffContributionFailureReason.serverError;
      // No credentials saved: the queue must not throw, must not hang the
      // caller, and must leave a clear, inspectable state.
      await expectLater(queue.enqueue(payload), completes);
      expect(queue.status.pending, 1);
    });
  });
}
