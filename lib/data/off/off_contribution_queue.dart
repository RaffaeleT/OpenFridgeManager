import 'dart:async';
import 'dart:developer' as developer;

import '../../core/result.dart';
import '../secure/off_credentials_store.dart';
import 'off_contribution_failure_reason.dart';
import 'off_contribution_payload.dart';
import 'off_write_client.dart';

/// A queued contribution attempt, with its own retry bookkeeping.
class _QueuedContribution {
  _QueuedContribution(this.payload);

  final OffContributionPayload payload;
  int attempts = 0;
}

/// Snapshot of [OffContributionQueue] state, for observability (e.g. a
/// debug/settings screen), never for gating user-facing flows.
///
/// Deliberately carries no credentials and no payload contents: contribution
/// failures are silent to the end user by design (see
/// [OffContributionQueue]), this is only meant for developer-facing counters.
class OffContributionQueueStatus {
  /// Creates a queue status snapshot.
  const OffContributionQueueStatus({
    required this.pending,
    required this.succeeded,
    required this.abandoned,
  });

  /// Number of contributions currently waiting for a (re)try.
  final int pending;

  /// Total number of contributions that have been sent successfully so far.
  final int succeeded;

  /// Total number of contributions abandoned after a permanent failure or
  /// after exhausting [OffContributionQueue.maxAttempts].
  final int abandoned;
}

/// In-memory queue of Open Food Facts contribution attempts, with retry and
/// backoff for transient failures.
///
/// # Why in-memory, not persisted
///
/// A Drift-backed queue would survive an app restart, but adding a table
/// requires a schema migration, which is outside this service's remit (see
/// `lib/data/db/`). A contribution is a "nice to have" side effect of adding
/// a product — the product itself is always safely stored in the local
/// inventory regardless of whether the OFF write ever completes — so losing
/// queued-but-not-yet-sent contributions on process death (app killed,
/// device rebooted) is an accepted limitation, not a data-loss bug. If this
/// trade-off changes (e.g. contributions become numerous enough that losing
/// them at every restart is a real problem), persisting the queue needs a
/// migration and should go through the architect.
///
/// # Silent failure
///
/// [enqueue] and [enqueueForProduct] never throw and never surface a
/// failure to the caller: the plan requires the user to never wait on the
/// network nor see a blocking error for a contribution. [status] exposes a
/// developer-facing counter instead (never the payload or the credentials).
///
/// # Retry policy
///
/// - Transient failures (offline, timeout, server error — see
///   [OffContributionFailureReason.isTransient]) are retried up to
///   [maxAttempts] times, with exponential backoff ([initialBackoff],
///   doubling each time, capped at [maxBackoff]).
/// - Permanent failures (wrong credentials, payload rejected) are never
///   retried: the entry is dropped immediately, since retrying the same
///   input against the same account could never succeed and would only
///   waste battery and the server's quota.
/// - An entry that is still failing after [maxAttempts] transient failures
///   is abandoned rather than retried forever.
class OffContributionQueue {
  /// Creates a queue backed by [_writeClient] and [_credentialsStore].
  OffContributionQueue(
    this._writeClient,
    this._credentialsStore, {
    this.maxAttempts = 5,
    this.initialBackoff = const Duration(seconds: 30),
    this.maxBackoff = const Duration(minutes: 30),
  });

  final OffWriteClient _writeClient;
  final OffCredentialsStore _credentialsStore;

  /// Maximum number of send attempts for a single contribution before it is
  /// abandoned, counting the first attempt. 5 is a small, finite number
  /// chosen so a persistently-unreachable server (or a long offline period)
  /// does not retry forever, while still giving a handful of chances to
  /// transient blips (a flaky connection, a momentary 5xx).
  final int maxAttempts;

  /// Delay before the first retry after a transient failure.
  final Duration initialBackoff;

  /// Upper bound for the exponential backoff between retries.
  final Duration maxBackoff;

  final List<_QueuedContribution> _pending = [];
  int _succeeded = 0;
  int _abandoned = 0;
  bool _draining = false;

  /// Current queue counters, safe to expose to a debug UI or logs.
  OffContributionQueueStatus get status => OffContributionQueueStatus(
    pending: _pending.length,
    succeeded: _succeeded,
    abandoned: _abandoned,
  );

  /// Enqueues [payload] and immediately attempts to drain the queue.
  ///
  /// Fire-and-forget by design: the returned future completes once the
  /// current drain pass ends, but callers are not expected to await it (see
  /// class docs on silent failure). Never throws.
  Future<void> enqueue(OffContributionPayload payload) {
    _pending.add(_QueuedContribution(payload));
    return _drain();
  }

  Future<void> _drain() async {
    if (_draining) {
      // A drain is already running (e.g. triggered by a previous enqueue);
      // it will pick up this entry too, avoid running two drains in
      // parallel against the same queue.
      return;
    }
    _draining = true;
    try {
      while (_pending.isNotEmpty) {
        final credentials = await _credentialsStore.read();
        if (credentials == null) {
          // No account configured: nothing can be sent right now. Leave the
          // queue as-is (the user may add credentials later) but stop
          // draining rather than spin.
          return;
        }

        final entry = _pending.first;
        entry.attempts++;
        final result = await _writeClient.saveProduct(
          credentials,
          entry.payload,
        );

        switch (result) {
          case Success<void>():
            _pending.removeAt(0);
            _succeeded++;
          case FailureResult<void>(:final failure):
            final reason = failure.cause;
            final isTransient =
                reason is OffContributionFailureReason && reason.isTransient;
            _logFailure(entry.payload.barcode, failure, isTransient);
            if (!isTransient || entry.attempts >= maxAttempts) {
              _pending.removeAt(0);
              _abandoned++;
              continue;
            }
            // Transient and retries remain: wait out the backoff for this
            // attempt, then loop back to retry the same (still-first) entry.
            await Future<void>.delayed(_backoffFor(entry.attempts));
        }
      }
    } finally {
      _draining = false;
    }
  }

  Duration _backoffFor(int attempts) {
    final multiplier = 1 << (attempts - 1);
    final scaled = initialBackoff * multiplier;
    return scaled > maxBackoff ? maxBackoff : scaled;
  }

  void _logFailure(String barcode, Failure failure, bool isTransient) {
    // Never log credentials: `failure.message`/`failure.cause` are built by
    // OffWriteClient from the payload and the OFF response only.
    developer.log(
      'OFF contribution ${isTransient ? "will retry" : "abandoned"} for '
      'barcode $barcode: ${failure.message}',
      name: 'OffContributionQueue',
    );
  }
}
