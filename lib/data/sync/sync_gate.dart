import 'dart:async';

/// Serializes every sync operation and lets a restore stop them (ADR-11, D3
/// "un solo ciclo per volta", D7.1).
///
/// # Why a separate object, outside the database's lifetime
///
/// The sync engine is bound to one `AppDatabase` instance, and a restore
/// closes that instance and opens another on a different file. What must
/// span the swap is the guarantee that **no** sync operation runs from the
/// moment the restore reads this device's state until it has written it back
/// on the new database: a cycle on the old connection would write into a
/// file about to be replaced, and one on the new connection before the
/// device state is reinstated would run under the snapshot's device id and
/// cursors. So the gate is owned by a provider that does not depend on the
/// database (`syncGateProvider`), and both the engine and the restore use it.
///
/// # Semantics
///
/// * [run] executes one operation at a time, in call order. While the gate
///   is suspended it returns `null` without running anything — including
///   operations that were already waiting when [suspend] was called.
/// * [suspend] returns once the operation in flight (if any) has finished.
///   Suspensions nest; [resume] undoes one.
class SyncGate {
  Future<void>? _busy;
  int _suspensions = 0;

  /// Whether operations are currently refused.
  bool get isSuspended => _suspensions > 0;

  /// Whether an operation is running.
  bool get isBusy => _busy != null;

  /// Runs [operation] when no other operation is running, or returns `null`
  /// without running it if the gate is (or becomes) suspended first.
  Future<T?> run<T>(Future<T> Function() operation) async {
    while (_busy != null) {
      await _busy;
    }
    if (isSuspended) {
      return null;
    }
    // No `await` between the check above and this assignment: nothing else
    // can start in between.
    final done = Completer<void>();
    _busy = done.future;
    try {
      return await operation();
    } finally {
      _busy = null;
      done.complete();
    }
  }

  /// Refuses new operations and waits for the running one to finish.
  ///
  /// The refusal starts synchronously, before the first `await`, so an
  /// operation queued behind the running one is refused too.
  Future<void> suspend() async {
    _suspensions++;
    while (_busy != null) {
      await _busy;
    }
  }

  /// Undoes one [suspend].
  void resume() {
    if (_suspensions > 0) {
      _suspensions--;
    }
  }
}
