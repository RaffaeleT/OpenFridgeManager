import 'dart:developer' as developer;
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../drive/database_file_swapper.dart';
import 'app_database.dart';

/// Repairs an interrupted Google Drive restore before the database is opened.
///
/// # Why this has to run here, and why it must never throw
///
/// [DatabaseFileSwapper.swapIn] leaves the live database file in a state that
/// is always openable, but only after [DatabaseFileSwapper.recoverIfInterrupted]
/// has had a chance to run: if the process died mid-swap, the file the app
/// would otherwise open is the *empty slot* left by step 1, with the user's
/// actual data sitting in the untouched `.pre-restore` safety copy (see
/// `database_file_swapper.dart` for the full sequence). Nothing but this
/// function looks for that safety copy, so it must run before anything opens
/// `databaseProvider` — which is why [runDatabaseStartupRecovery] is called
/// from `main()`, ahead of `runApp`, rather than from inside a provider that
/// only runs once something reads it.
///
/// A failure here (a locked file, a permissions error, disk trouble) must not
/// prevent the app from starting: a user who cannot even open the app to see
/// their inventory is worse off than one who opens it and finds the recovery
/// silently did not happen. Any [FileSystemException] is therefore caught and
/// logged rather than rethrown. This is deliberately not fully silent: the
/// failure is written to the developer log (visible via `flutter logs` /
/// `adb logcat`) so a corrupted-looking database is traceable back to a
/// recovery that could not complete, rather than looking like a fresh, unrelated
/// bug.
///
/// Returns `true` if an interrupted restore was found and repaired, `false`
/// otherwise (including when recovery failed and was logged).
Future<bool> runDatabaseStartupRecovery() async {
  final String databasePath;
  try {
    final directory = await getApplicationDocumentsDirectory();
    databasePath = p.join(directory.path, '${AppDatabase.databaseName}.sqlite');
  } on Object catch (e, stackTrace) {
    // Resolving the documents directory failing is not expected on a real
    // device, but guessing a path would risk operating on the wrong file.
    developer.log(
      'Could not resolve the database path for startup recovery; skipping.',
      name: 'ofm.startup.recovery',
      error: e,
      stackTrace: stackTrace,
    );
    return false;
  }

  final swapper = DatabaseFileSwapper(databasePath: databasePath);
  try {
    return await swapper.recoverIfInterrupted();
  } on FileSystemException catch (e, stackTrace) {
    developer.log(
      'Startup recovery of an interrupted Drive restore failed; the app will '
      'still start. If the database looks wrong, this is why.',
      name: 'ofm.startup.recovery',
      error: e,
      stackTrace: stackTrace,
    );
    return false;
  }
}
