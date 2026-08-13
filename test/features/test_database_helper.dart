import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';

/// Opens an in-memory [AppDatabase] that closes its drift query streams
/// synchronously.
///
/// Widget tests that watch a live `watch()` stream (Home/Overview/Inventory/
/// Detail all do) must use this instead of a plain `NativeDatabase.memory()`:
/// by default drift delays tearing a query stream down by one event-loop turn
/// after its last listener detaches (`Timer.run`, see
/// `StreamQueryStore.markAsClosed`), which trips `flutter_test`'s "a timer is
/// still pending" leak check at the end of the test. See
/// `test/settings/settings_page_test.dart` for the same pattern.
AppDatabase openTestDatabase() => AppDatabase.forTesting(
  DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
);
