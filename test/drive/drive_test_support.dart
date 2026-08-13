import 'dart:io';

import 'package:drift/native.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:path/path.dart' as p;

/// Creates a unique temporary directory for a test, and removes it afterwards.
///
/// Every Drive test that touches the filesystem works inside one of these:
/// the restore code moves and deletes database files, so a test that used a
/// shared path could destroy another test's fixture — or, worse, a real file.
Directory createTempDir(String prefix) =>
    Directory.systemTemp.createTempSync('ofm-$prefix-');

/// Opens a real, file-backed [AppDatabase] at [path].
///
/// File-backed rather than in-memory on purpose: `VACUUM INTO`, the file swap
/// and the WAL/journal handling are all properties of a database *on disk*,
/// and an in-memory database would make the tests pass without exercising any
/// of it.
AppDatabase openFileDatabase(String path) =>
    AppDatabase.forTesting(NativeDatabase(File(path)));

/// Inserts a product so a database has recognizable content to assert on
/// after a restore.
Future<void> insertMarkerProduct(AppDatabase db, String name) async {
  await db
      .into(db.productItems)
      .insert(
        ProductItemsCompanion.insert(
          id: 'marker-$name',
          name: name,
          categoryId: 'cat_dairy',
          locationId: 'loc_fridge',
          addedAt: DateTime(2026, 8, 13, 12),
          updatedAt: DateTime(2026, 8, 13, 12),
          sourceDeviceId: 'test-device',
        ),
      );
}

/// Returns the names of all products in [db].
Future<List<String>> productNames(AppDatabase db) async {
  final rows = await db.select(db.productItems).get();
  return rows.map((r) => r.name).toList()..sort();
}

/// Builds a valid, fully seeded database file at [path] containing a product
/// named [markerName], and closes it so the file is complete on disk.
Future<void> buildDatabaseFile(String path, String markerName) async {
  final db = openFileDatabase(path);
  // Any query forces `onCreate` (schema + seed) to run.
  await db.appSettingsDao.ensureSettings();
  await insertMarkerProduct(db, markerName);
  await db.close();
}

/// Path of the live database inside [dir], matching what the app uses.
String databasePathIn(Directory dir) =>
    p.join(dir.path, '${AppDatabase.databaseName}.sqlite');
