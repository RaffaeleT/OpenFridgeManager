import 'dart:async';

import '../../core/result.dart';
import 'sync_engine.dart';

/// Decides *when* the shared pantry is synced (ADR-11, D3); *what* a cycle
/// does is the business of [SyncEngine].
///
/// # Triggers
///
/// - a local change, after [debounce] of quiet ([localChanged]);
/// - app start and resume ([start], [enterForeground]);
/// - every [interval] while the app is in the foreground;
/// - [verificationDelay] after a cycle that uploaded, to catch a concurrent
///   writer that overwrote it;
/// - on background, a pending debounce is run at once ([enterBackground]).
///
/// No background job: timers die with the process, like `BackupScheduler`.
///
/// # A device that is not in a pantry
///
/// [onSync] answers `null`, and from then on there is **no timer at all** and
/// local changes are ignored, until [membershipChanged].
///
/// # Failures
///
/// Nothing retries on its own schedule: the next trigger does. Two exceptions:
///
/// - refused by the `SyncGate` (a restore is running): the same trigger is
///   re-armed after [debounce];
/// - `authorizationRequired`: asking for a silent token again and again is
///   pointless and, on Android, restoring the session may surface a sheet of
///   the platform. Automatic cycles stop; only a resume tries again, at most
///   once every [authorizationRetryDelay], until the user acts ([syncNow],
///   [membershipChanged]).
///
/// The scheduler does not serialize cycles: the engine already runs one at a
/// time.
class SyncScheduler {
  /// Creates a scheduler over [onSync].
  SyncScheduler({
    required this.onSync,
    this.debounce = defaultDebounce,
    this.interval = defaultInterval,
    this.verificationDelay = defaultVerificationDelay,
    this.authorizationRetryDelay = defaultAuthorizationRetryDelay,
  });

  /// Quiet period after a local change. Much shorter than the backup's: the
  /// others are waiting to see the change, and it still folds a scanning
  /// session into few uploads.
  static const Duration defaultDebounce = Duration(seconds: 15);

  /// Period of the foreground check; one metadata call when nothing changed.
  static const Duration defaultInterval = Duration(minutes: 5);

  /// The verification after an upload (ADR-11, D3 step 6).
  static const Duration defaultVerificationDelay = Duration(seconds: 60);

  /// Minimum time before a resume retries a missing authorization.
  static const Duration defaultAuthorizationRetryDelay = Duration(minutes: 15);

  /// Runs a cycle, or returns `null` without touching Google when this device
  /// is not in a pantry (or Google is not configured).
  final Future<Result<SyncReport>?> Function(SyncTrigger trigger) onSync;

  /// See [defaultDebounce].
  final Duration debounce;

  /// See [defaultInterval].
  final Duration interval;

  /// See [defaultVerificationDelay].
  final Duration verificationDelay;

  /// See [defaultAuthorizationRetryDelay].
  final Duration authorizationRetryDelay;

  Timer? _debounce;
  Timer? _periodic;
  Timer? _verification;
  Timer? _retry;
  Timer? _authorizationCooldown;
  bool _authorizationBlocked = false;
  bool _foreground = true;
  bool _disposed = false;

  /// `null` until a cycle has answered.
  bool? _member;

  /// Bumped by [membershipChanged], so the outcome of a cycle started under
  /// the previous membership is ignored.
  int _generation = 0;

  /// The first cycle, when the app starts.
  Future<void> start() async {
    await _run(SyncTrigger.remoteCheck);
  }

  /// Records a local change, (re)starting the quiet period.
  void localChanged() {
    if (_disposed || _member == false || _authorizationBlocked) {
      return;
    }
    _debounce?.cancel();
    _debounce = Timer(debounce, () {
      _debounce = null;
      unawaited(_run(SyncTrigger.localChange));
    });
  }

  /// The app came back to the foreground. Ignored if it never left it (an
  /// `inactive` blip, such as the notification shade).
  Future<void> enterForeground() async {
    if (_disposed || _foreground) {
      return;
    }
    _foreground = true;
    if (_authorizationBlocked && (_authorizationCooldown?.isActive ?? false)) {
      return;
    }
    await _run(SyncTrigger.remoteCheck);
  }

  /// The app went to the background: stops the foreground timers and flushes
  /// a pending local change.
  Future<void> enterBackground() async {
    if (_disposed) {
      return;
    }
    _foreground = false;
    _periodic?.cancel();
    _periodic = null;
    _verification?.cancel();
    _verification = null;
    final pending = _debounce;
    if (pending != null) {
      pending.cancel();
      _debounce = null;
      await _run(SyncTrigger.localChange);
    }
  }

  /// A complete cycle asked for by the user. `null` when not in a pantry.
  Future<Result<SyncReport>?> syncNow() {
    _clearAuthorizationBlock();
    return _run(SyncTrigger.full);
  }

  /// The device created, joined or left a pantry. [result] is the outcome of
  /// that operation, so an upload it made is verified like any other.
  Future<void> membershipChanged([Result<SyncReport>? result]) async {
    if (_disposed) {
      return;
    }
    _generation++;
    _member = null;
    _cancelTimers();
    _clearAuthorizationBlock();
    if (result?.valueOrNull?.uploaded ?? false) {
      _armVerification();
    }
    await _run(SyncTrigger.remoteCheck);
  }

  /// Cancels every timer and stops scheduling.
  void dispose() {
    _disposed = true;
    _cancelTimers();
    _clearAuthorizationBlock();
  }

  Future<Result<SyncReport>?> _run(SyncTrigger trigger) async {
    if (_disposed) {
      return null;
    }
    final generation = _generation;
    final Result<SyncReport>? result;
    try {
      result = await onSync(trigger);
    } on Object {
      // A background convenience: never an unhandled error. The next trigger
      // tries again.
      return null;
    }
    if (!_disposed && generation == _generation) {
      _handle(trigger, result);
    }
    return result;
  }

  void _handle(SyncTrigger trigger, Result<SyncReport>? result) {
    final reason = result?.failureOrNull?.cause;
    if (result == null || reason == SyncFailureReason.notMember) {
      _member = false;
      _cancelTimers();
      return;
    }
    if (reason == SyncFailureReason.suspended) {
      _retry?.cancel();
      _retry = Timer(debounce, () {
        _retry = null;
        unawaited(_run(trigger));
      });
      return;
    }
    _member = true;
    if (reason == SyncFailureReason.authorizationRequired) {
      _cancelTimers();
      _authorizationBlocked = true;
      _authorizationCooldown?.cancel();
      _authorizationCooldown = Timer(authorizationRetryDelay, () {});
      return;
    }
    if (result.isSuccess) {
      _clearAuthorizationBlock();
    }
    if (!_foreground) {
      return;
    }
    if (result.valueOrNull?.uploaded ?? false) {
      _armVerification();
    }
    _periodic ??= Timer(interval, () {
      _periodic = null;
      unawaited(_run(SyncTrigger.remoteCheck));
    });
  }

  void _armVerification() {
    _verification?.cancel();
    _verification = Timer(verificationDelay, () {
      _verification = null;
      unawaited(_run(SyncTrigger.remoteCheck));
    });
  }

  void _clearAuthorizationBlock() {
    _authorizationBlocked = false;
    _authorizationCooldown?.cancel();
    _authorizationCooldown = null;
  }

  void _cancelTimers() {
    _debounce?.cancel();
    _debounce = null;
    _periodic?.cancel();
    _periodic = null;
    _verification?.cancel();
    _verification = null;
    _retry?.cancel();
    _retry = null;
  }
}
