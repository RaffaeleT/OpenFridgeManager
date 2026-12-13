/// How long a snackbar carrying an Undo action stays on screen before
/// auto-dismissing.
///
/// Every `SnackBar` that has an `action:` must be built with
/// `persist: false` together with `duration: kUndoSnackBarDuration`.
/// In current Flutter, `SnackBar.persist` defaults to `action != null`, and a
/// persisting snackbar ignores `duration` entirely: it stays on screen until
/// the user dismisses it or another snackbar replaces it. That left the
/// "added, UNDO" snackbar covering the bottom of the scan screen forever.
/// Passing `persist: false` restores the timeout behaviour, and the explicit
/// duration gives the user a comfortable but bounded window to undo.
const Duration kUndoSnackBarDuration = Duration(seconds: 5);
