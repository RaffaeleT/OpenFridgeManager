import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/backup/backup_scheduler.dart';

/// Tests for the automatic-backup debounce.
///
/// All of these run inside [fakeAsync] rather than with real delays: the
/// debounce is two minutes long, and the properties worth asserting are about
/// *timer bookkeeping* (how many fire, and when), which real time would make
/// both slow and flaky.
void main() {
  const debounce = Duration(minutes: 2);

  test('coalesces a burst of changes into a single backup', () {
    fakeAsync((async) {
      var backups = 0;
      final scheduler = BackupScheduler(
        onBackup: () async => backups++,
        debounce: debounce,
      );

      // Unpacking the shopping: fifteen scans in well under the quiet period.
      for (var i = 0; i < 15; i++) {
        scheduler.schedule();
        async.elapse(const Duration(seconds: 2));
      }
      expect(backups, 0, reason: 'nothing fires while changes keep arriving');

      async.elapse(debounce);

      expect(
        backups,
        1,
        reason: '15 rapid changes must cost the user exactly one upload',
      );
      scheduler.dispose();
    });
  });

  test('does not accumulate timers across a long session', () {
    fakeAsync((async) {
      var backups = 0;
      final scheduler = BackupScheduler(
        onBackup: () async => backups++,
        debounce: debounce,
      );

      for (var i = 0; i < 50; i++) {
        scheduler.schedule();
        async.elapse(const Duration(seconds: 1));
        // The invariant that makes the debounce safe: rescheduling replaces
        // the pending timer, it never adds one. Without this a long editing
        // session would leave hundreds of live timers, each due to fire its
        // own upload.
        expect(async.pendingTimers, hasLength(1));
      }

      async.elapse(debounce);
      expect(backups, 1);
      expect(async.pendingTimers, isEmpty);
      scheduler.dispose();
    });
  });

  test('a later, separate change gets its own backup', () {
    fakeAsync((async) {
      var backups = 0;
      final scheduler = BackupScheduler(
        onBackup: () async => backups++,
        debounce: debounce,
      );

      scheduler.schedule();
      async.elapse(debounce);
      expect(backups, 1);

      // A genuinely new edit, long after the first upload settled, is not the
      // same burst and must be backed up too.
      scheduler.schedule();
      async.elapse(debounce);
      expect(backups, 2);
      scheduler.dispose();
    });
  });

  test('a change during an upload schedules exactly one more backup', () {
    fakeAsync((async) {
      var started = 0;
      late BackupScheduler scheduler;
      scheduler = BackupScheduler(
        onBackup: () async {
          started++;
          // A slow upload, during which the user keeps editing. Only the first
          // run injects a change, otherwise this would recurse forever.
          if (started == 1) {
            await Future<void>.delayed(const Duration(seconds: 30));
            scheduler.schedule();
          }
        },
        debounce: debounce,
      );

      scheduler.schedule();
      async.elapse(debounce);
      // The upload is in flight; the change that arrived mid-upload must not
      // start a second concurrent one.
      async.elapse(const Duration(seconds: 30));
      expect(started, 1, reason: 'at most one upload in flight');

      async.elapse(debounce);
      expect(
        started,
        2,
        reason:
            'the change made during the upload is not in that snapshot, '
            'so it must trigger a follow-up',
      );
      scheduler.dispose();
    });
  });

  test('a failed backup does not retry on its own', () {
    fakeAsync((async) {
      var attempts = 0;
      final scheduler = BackupScheduler(
        onBackup: () async {
          attempts++;
          throw StateError('offline');
        },
        debounce: debounce,
      );

      scheduler.schedule();
      async.elapse(debounce);
      expect(attempts, 1);

      // A device offline for a day must not spend it retrying: the failure is
      // swallowed and nothing is rescheduled until the user edits again.
      async.elapse(const Duration(hours: 6));
      expect(attempts, 1);
      expect(async.pendingTimers, isEmpty);
      scheduler.dispose();
    });
  });

  test('flush turns a pending backup into an immediate one', () {
    fakeAsync((async) {
      var backups = 0;
      final scheduler = BackupScheduler(
        onBackup: () async => backups++,
        debounce: debounce,
      );

      scheduler.schedule();
      // The app is being backgrounded, the moment it is most likely to be
      // killed with a timer still pending.
      scheduler.flush();
      async.flushMicrotasks();

      expect(backups, 1);
      expect(async.pendingTimers, isEmpty);

      // And the flushed timer must not fire a second time later.
      async.elapse(debounce);
      expect(backups, 1);
      scheduler.dispose();
    });
  });

  test('flush does nothing when no backup is pending', () {
    fakeAsync((async) {
      var backups = 0;
      final scheduler = BackupScheduler(
        onBackup: () async => backups++,
        debounce: debounce,
      );

      scheduler.flush();
      async.flushMicrotasks();

      expect(backups, 0);
      scheduler.dispose();
    });
  });

  test('dispose cancels a pending backup and blocks further scheduling', () {
    fakeAsync((async) {
      var backups = 0;
      final scheduler = BackupScheduler(
        onBackup: () async => backups++,
        debounce: debounce,
      );

      scheduler.schedule();
      scheduler.dispose();
      async.elapse(debounce);
      expect(backups, 0, reason: 'a disposed scheduler must not fire');
      expect(async.pendingTimers, isEmpty);

      // Idempotent, and a late `schedule()` from a stream that has not been
      // torn down yet must be inert rather than resurrect the timer.
      scheduler.dispose();
      scheduler.schedule();
      async.elapse(debounce);
      expect(backups, 0);
      expect(async.pendingTimers, isEmpty);
    });
  });

  test('hasPendingWork reflects the scheduled state', () {
    fakeAsync((async) {
      final scheduler = BackupScheduler(
        onBackup: () async {},
        debounce: debounce,
      );

      expect(scheduler.hasPendingWork, isFalse);
      scheduler.schedule();
      expect(scheduler.hasPendingWork, isTrue);
      async.elapse(debounce);
      async.flushMicrotasks();
      expect(scheduler.hasPendingWork, isFalse);
      scheduler.dispose();
    });
  });
}
