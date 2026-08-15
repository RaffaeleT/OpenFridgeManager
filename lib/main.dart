import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'data/db/database_startup_recovery.dart';
import 'data/off/off_client.dart';

Future<void> main() async {
  // Must run, and complete, before anything opens `databaseProvider`: it is
  // the only place that repairs a backup restore interrupted by a
  // crash or kill (see `database_startup_recovery.dart`). A failure here is
  // caught internally and never prevents the app from starting.
  WidgetsFlutterBinding.ensureInitialized();
  await runDatabaseStartupRecovery();

  // Must run before any RemoteOffClient request, so the app always
  // identifies itself to Open Food Facts (see off_client.dart).
  RemoteOffClient.configureUserAgent();

  runApp(const ProviderScope(child: OpenFridgeManagerApp()));
}
