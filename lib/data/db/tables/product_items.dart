import 'package:drift/drift.dart';

import 'categories.dart';
import 'locations.dart';
import 'sync_columns.dart';

/// The inventory: one row per physical product tracked by the user.
///
/// Note the absence of a `status` column — see [StatusRules] and
/// `docs/adr/0002-stato-prodotto-calcolato.md`.
///
/// The partial indexes below deliberately carry a `WHERE deleted_at IS NULL`
/// clause: every user-facing query filters out tombstones, so indexing the
/// deleted rows would only inflate the index without ever serving a lookup.
@TableIndex.sql('''
  CREATE INDEX idx_product_items_expiry
    ON product_items (expiry_date) WHERE deleted_at IS NULL;
''')
@TableIndex.sql('''
  CREATE INDEX idx_product_items_location
    ON product_items (location_id) WHERE deleted_at IS NULL;
''')
@TableIndex.sql('''
  CREATE INDEX idx_product_items_category
    ON product_items (category_id) WHERE deleted_at IS NULL;
''')
@TableIndex(name: 'idx_product_items_barcode', columns: {#barcode})
@TableIndex(name: 'idx_product_items_deleted_at', columns: {#deletedAt})
class ProductItems extends Table with SyncColumns {
  /// Random uuid v4, generated on the device that creates the item.
  TextColumn get id => text().withLength(min: 1, max: 64)();

  /// Product name, either from Open Food Facts or typed by the user.
  TextColumn get name => text().withLength(min: 1, max: 200)();

  /// Brand, when known.
  TextColumn get brand => text().withLength(max: 200).nullable()();

  /// EAN/UPC barcode. Not unique: the user can legitimately own several
  /// identical items (two of the same yogurt with different expiry dates).
  TextColumn get barcode => text().withLength(max: 64).nullable()();

  /// Category this item belongs to.
  ///
  /// `onDelete: restrict` — a category that is still referenced cannot be hard
  /// deleted. Settings performs a *soft* delete on taxonomy rows, so this
  /// constraint only fires on programming errors, which is exactly when we want
  /// it to fail loudly rather than cascade product loss.
  TextColumn get categoryId => text()
      .withLength(min: 1, max: 64)
      .references(Categories, #id, onDelete: KeyAction.restrict)();

  /// Storage location of this item.
  TextColumn get locationId => text()
      .withLength(min: 1, max: 64)
      .references(Locations, #id, onDelete: KeyAction.restrict)();

  /// How many units of this product are stored.
  RealColumn get quantity => real().withDefault(const Constant(1))();

  /// Unit of [quantity] (`pcs`, `g`, `ml`, ...).
  TextColumn get unit =>
      text().withLength(min: 1, max: 20).withDefault(const Constant('pcs'))();

  /// Expiry date. Nullable: not every product carries one, and an item without
  /// an expiry date is always considered fresh.
  DateTimeColumn get expiryDate => dateTime().nullable()();

  /// When the item was added to the inventory.
  DateTimeColumn get addedAt => dateTime()();

  /// Local filesystem path of the product photo, if any.
  ///
  /// Stored as a path rather than a blob to keep the database small and the
  /// Drive sync payload manageable; the image itself is not synced in v1.
  TextColumn get imagePath => text().withLength(max: 500).nullable()();

  /// Free-form user notes.
  TextColumn get notes => text().withLength(max: 2000).nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
