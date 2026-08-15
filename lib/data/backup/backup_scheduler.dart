import 'dart:async';

/// Coalesces a burst of inventory changes into a single deferred backup.
///
/// # Why a debounce, and what it must not do
///
/// With automatic backup on, every inventory edit is a reason to upload. But
/// the app's dominant usage pattern is a burst: unpacking the shopping and
/// scanning fifteen items produces fifteen changes in a minute. Uploading a
/// multi-megabyte database fifteen times would burn the user's data plan and
/// clutter the backup folder to produce fourteen snapshots nobody wants.
///
/// The rules this class enforces:
///
/// - **At most one pending timer, ever.** [schedule] restarts the existing
///   timer instead of adding one. This is the property that makes N rapid
///   changes produce exactly one upload, and it is also what stops a long
///   session from accumulating hundreds of live timers.
/// - **At most one upload in flight.** If a change arrives while an upload is
///   running, the timer is not simply restarted — a flag records that the
///   backup is already stale, and a fresh one is scheduled when the current
///   one finishes. Without this, a slow upload overlapping a fast one would
///   race to write `lastBackupAt` out of order, and could push two snapshots
///   for the same state.
/// - **A failed backup does not retry forever.** [onBackup] failing leaves the
///   pending flag clear: the next user edit will schedule another attempt.
///   Automatic backup is a convenience, and a device that is offline for a day
///   must not spend that day retrying.
///
/// # Lifecycle
///
/// A `Timer` does not survive the process, so a pending backup is lost if the
/// app is killed while it waits. That is deliberate rather than unfortunate:
/// the alternative (a background job) needs its own scheduling permissions and
/// would upload while the user is not looking. [flush] exists so the app can
/// convert a pending timer into an immediate backup when it goes to the
/// background — the moment at which the process is most likely to be killed —
/// which narrows the loss window to a crash during the upload itself. The
/// worst case remains "the last few changes are only in the next snapshot",
/// which is inherent to any debounce and is why the local database, not the
/// snapshot, is the source of truth.
class BackupScheduler {
  /// Creates a scheduler that runs [onBackup] after [debounce] of quiet.
  BackupScheduler({required this.onBackup, this.debounce = defaultDebounce});

  /// The backup to run once the quiet period elapses.
  final Future<void> Function() onBackup;

  /// How long to wait after the last change before uploading.
  ///
  /// Two minutes: long enough to swallow a whole shopping-unpacking session
  /// (the burst this exists for), short enough that a user who edits one item
  /// and puts the phone down still gets a backup within the same sitting.
  static const Duration defaultDebounce = Duration(minutes: 2);

  /// The quiet period awaited before running the backup.
  final Duration debounce;

  Timer? _timer;
  bool _running = false;
  bool _changedWhileRunning = false;
  bool _disposed = false;

  /// Whether a backup is currently scheduled or running.
  bool get hasPendingWork => _timer != null || _running;

  /// Records a change, (re)starting the quiet period.
  ///
  /// Cheap and idempotent: safe to call from every write path.
  void schedule() {
    if (_disposed) {
      return;
    }
    if (_running) {
      // Do not restart the timer under a running upload: the snapshot being
      // uploaded may already predate this change, so remember to run again
      // afterwards instead of racing.
      _changedWhileRunning = true;
      return;
    }
    _timer?.cancel();
    _timer = Timer(debounce, _run);
  }

  /// Runs any pending backup immediately, and waits for it.
  ///
  /// Called when the app is backgrounded. A no-op when nothing is pending.
  Future<void> flush() async {
    if (_disposed || _timer == null) {
      return;
    }
    _timer!.cancel();
    _timer = null;
    await _run();
  }

  /// Cancels any pending backup and prevents further scheduling.
  ///
  /// Idempotent, so the owning provider's `onDispose` can call it freely. An
  /// upload already in flight is *not* interrupted: it is an I/O call whose
  /// cancellation would leave a half-written file in the backup folder, and
  /// letting it finish is harmless.
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _run() async {
    _timer = null;
    if (_disposed || _running) {
      return;
    }
    _running = true;
    _changedWhileRunning = false;
    try {
      await onBackup();
    } catch (_) {
      // Swallowed on purpose: an automatic backup is a background convenience
      // and must never surface as an unhandled error in the user's session.
      // `BackupService` records the outcome; the next edit retries.
    } finally {
      _running = false;
      // A change that arrived mid-upload is not covered by the snapshot that
      // was just made. Schedule another quiet period for it.
      if (_changedWhileRunning && !_disposed) {
        _changedWhileRunning = false;
        _timer = Timer(debounce, _run);
      }
    }
  }
}
