import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';

/// Opens an [AppDatabase] backed by a fresh in-memory SQLite database.
///
/// `NativeDatabase.memory()` gives each test its own isolated database, so
/// tests cannot leak state into one another.
AppDatabase openTestDatabase() =>
    AppDatabase.forTesting(NativeDatabase.memory());

/// A fixed clock value, so assertions on timestamps are deterministic.
///
/// Deliberately a **local** `DateTime`, not a UTC one: dates are stored as unix
/// second timestamps (drift's default `DateTime` mapping) and are read back as
/// local-zone values. A UTC literal would therefore never compare equal to the
/// value round-tripped through the database, even though it denotes the same
/// instant. Storing whole seconds also means sub-second precision is lost, so
/// the fixture uses none.
final DateTime testNow = DateTime(2026, 8, 13, 12);

/// Builds a valid product companion referencing the seeded taxonomies.
ProductItemsCompanion productFixture({
  required String id,
  String name = 'Yogurt',
  String categoryId = 'cat_dairy',
  String locationId = 'loc_fridge',
  DateTime? expiryDate,
}) {
  return ProductItemsCompanion.insert(
    id: id,
    name: name,
    categoryId: categoryId,
    locationId: locationId,
    expiryDate: Value(expiryDate),
    addedAt: testNow,
    updatedAt: testNow,
    sourceDeviceId: 'test-device',
  );
}
