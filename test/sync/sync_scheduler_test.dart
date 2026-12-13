import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/core/result.dart';
import 'package:open_fridge_manager/data/sync/sync_engine.dart';
import 'package:open_fridge_manager/data/sync/sync_scheduler.dart';

const _quiet = Result<SyncReport>.success(SyncReport(usedNetwork: true));
const _uploaded = Result<SyncReport>.success(
  SyncReport(usedNetwork: true, uploaded: true),
);

Result<SyncReport> _failed(SyncFailureReason reason) =>
    Result<SyncReport>.failure(Failure('x', cause: reason));

/// A scheduler whose cycles are recorded; [answer] is what each returns,
/// `null` meaning "not in a pantry".
class _Harness {
  final List<SyncTrigger> calls = <SyncTrigger>[];
  Result<SyncReport>? answer = _quiet;

  late final SyncScheduler scheduler = SyncScheduler(
    onSync: (trigger) async {
      calls.add(trigger);
      return answer;
    },
  );
}

void main() {
  const debounce = SyncScheduler.defaultDebounce;
  const interval = SyncScheduler.defaultInterval;
  const verification = SyncScheduler.defaultVerificationDelay;

  /// Runs [body] on a started member scheduler, the first call discarded.
  void run(void Function(FakeAsync async, _Harness h) body) {
    fakeAsync((async) {
      final h = _Harness();
      h.scheduler.start();
      async.flushMicrotasks();
      h.calls.clear();
      body(async, h);
      h.scheduler.dispose();
      async.flushMicrotasks();
      expect(async.pendingTimers, isEmpty);
    });
  }

  test('start checks the file once', () {
    fakeAsync((async) {
      final h = _Harness();
      h.scheduler.start();
      async.flushMicrotasks();
      expect(h.calls, [SyncTrigger.remoteCheck]);
      h.scheduler.dispose();
    });
  });

  test('a burst of local changes is one cycle, after the last of them', () {
    run((async, h) {
      for (var i = 0; i < 10; i++) {
        h.scheduler.localChanged();
        async.elapse(const Duration(seconds: 5));
      }
      expect(h.calls, isEmpty);
      async.elapse(debounce);
      expect(h.calls, [SyncTrigger.localChange]);
    });
  });

  test('checks periodically in the foreground', () {
    run((async, h) {
      async.elapse(interval * 3);
      expect(h.calls, List.filled(3, SyncTrigger.remoteCheck));
    });
  });

  test('verifies once, 60 seconds after an upload', () {
    run((async, h) {
      h.answer = _uploaded;
      h.scheduler.localChanged();
      async.elapse(debounce);
      h.answer = _quiet;
      h.calls.clear();

      async.elapse(verification - const Duration(seconds: 1));
      expect(h.calls, isEmpty);
      async.elapse(const Duration(seconds: 1));
      expect(h.calls, [SyncTrigger.remoteCheck]);
      async.elapse(verification);
      expect(h.calls, hasLength(1));
    });
  });

  test('flushes a pending change on background, then stays silent', () {
    run((async, h) {
      h.answer = _uploaded;
      h.scheduler.localChanged();
      h.scheduler.enterBackground();
      async.flushMicrotasks();
      expect(h.calls, [SyncTrigger.localChange]);

      // No verification, no periodic check, no second run of the debounce.
      async.elapse(const Duration(hours: 1));
      expect(h.calls, hasLength(1));
    });
  });

  test('going to the background with nothing pending does nothing', () {
    run((async, h) {
      h.scheduler.enterBackground();
      async.elapse(const Duration(hours: 1));
      expect(h.calls, isEmpty);
    });
  });

  test('checks on resume, and the periodic check starts again', () {
    run((async, h) {
      h.scheduler.enterBackground();
      h.scheduler.enterForeground();
      async.flushMicrotasks();
      expect(h.calls, [SyncTrigger.remoteCheck]);
      async.elapse(interval);
      expect(h.calls, hasLength(2));
    });
  });

  test('a resume without having left the foreground is ignored', () {
    run((async, h) {
      h.scheduler.enterForeground();
      async.flushMicrotasks();
      expect(h.calls, isEmpty);
    });
  });

  test('not in a pantry: no timer, and local changes are ignored', () {
    fakeAsync((async) {
      final h = _Harness()..answer = null;
      h.scheduler.start();
      async.flushMicrotasks();
      expect(async.pendingTimers, isEmpty);

      h.scheduler.localChanged();
      expect(async.pendingTimers, isEmpty);
      async.elapse(const Duration(days: 2));
      expect(h.calls, hasLength(1));
      h.scheduler.dispose();
    });
  });

  test('joining starts the timers, leaving stops them', () {
    fakeAsync((async) {
      final h = _Harness()..answer = null;
      h.scheduler.start();
      async.flushMicrotasks();

      h.answer = _quiet;
      h.scheduler.membershipChanged(_uploaded);
      async.flushMicrotasks();
      h.calls.clear();
      async.elapse(verification);
      expect(h.calls, [SyncTrigger.remoteCheck]);
      h.scheduler.localChanged();
      async.elapse(debounce);
      expect(h.calls.last, SyncTrigger.localChange);

      h.answer = null;
      h.scheduler.membershipChanged();
      async.flushMicrotasks();
      expect(async.pendingTimers, isEmpty);
      h.scheduler.dispose();
    });
  });

  test('a cycle refused during a restore is retried afterwards', () {
    run((async, h) {
      h.answer = _failed(SyncFailureReason.suspended);
      h.scheduler.localChanged();
      async.elapse(debounce);
      expect(h.calls, [SyncTrigger.localChange]);
      async.elapse(debounce);
      expect(h.calls, hasLength(2));

      h.answer = _quiet;
      async.elapse(debounce);
      expect(h.calls, List.filled(3, SyncTrigger.localChange));
      async.elapse(debounce);
      expect(h.calls, hasLength(3));
    });
  });

  test('a missing authorization stops the automatic cycles; a resume tries '
      'again only after a while; the user always can', () {
    run((async, h) {
      h.answer = _failed(SyncFailureReason.authorizationRequired);
      async.elapse(interval);
      expect(h.calls, hasLength(1));

      h.scheduler.localChanged();
      async.elapse(const Duration(minutes: 1));
      h.scheduler.enterBackground();
      h.scheduler.enterForeground();
      async.flushMicrotasks();
      expect(h.calls, hasLength(1));

      async.elapse(SyncScheduler.defaultAuthorizationRetryDelay);
      expect(h.calls, hasLength(1));
      h.scheduler.enterBackground();
      h.scheduler.enterForeground();
      async.flushMicrotasks();
      expect(h.calls, hasLength(2));

      h.answer = _quiet;
      h.scheduler.syncNow();
      async.flushMicrotasks();
      expect(h.calls.last, SyncTrigger.full);
      async.elapse(interval);
      expect(h.calls.last, SyncTrigger.remoteCheck);
      expect(h.calls, hasLength(4));
    });
  });

  test('other failures do not retry before the next trigger', () {
    run((async, h) {
      h.answer = _failed(SyncFailureReason.network);
      h.scheduler.localChanged();
      async.elapse(debounce);
      async.elapse(interval - const Duration(seconds: 1) - debounce);
      expect(h.calls, hasLength(1));
      async.elapse(const Duration(seconds: 1));
      expect(h.calls, hasLength(2));
    });
  });

  test('a throwing cycle is swallowed', () {
    fakeAsync((async) {
      final scheduler = SyncScheduler(
        onSync: (_) async => throw StateError('boom'),
      );
      scheduler.start();
      async.flushMicrotasks();
      scheduler.dispose();
      expect(async.pendingTimers, isEmpty);
    });
  });
}
