import 'package:open_fridge_manager/data/sync/pantry_payload.dart';
import 'package:open_fridge_manager/data/sync/sync_schema.dart';

// Builders of raw file rows (exactly the payload columns), for tests that
// write the shared file by hand.

/// A full `product_items` row.
SyncRow productRow(
  String id, {
  String name = 'Product',
  String categoryId = 'cat_dairy',
  String locationId = 'loc_fridge',
  int updatedAt = 1765000000,
  int? deletedAt,
  int syncVersion = 1,
  String source = 'dev-remote',
}) => {
  'id': id,
  'name': name,
  'brand': null,
  'barcode': null,
  'category_id': categoryId,
  'location_id': locationId,
  'quantity': 1.0,
  'unit': 'pcs',
  'expiry_date': null,
  'added_at': 1764000000,
  'image_path': null,
  'notes': null,
  'updated_at': updatedAt,
  'deleted_at': deletedAt,
  'sync_version': syncVersion,
  'source_device_id': source,
};

/// A full `categories` row.
SyncRow categoryRow(
  String id, {
  String name = 'Category',
  String? defaultLocationId,
  bool builtIn = false,
  int updatedAt = 1765000000,
  int? deletedAt,
  int syncVersion = 1,
  String source = 'dev-remote',
}) => {
  'id': id,
  'name': name,
  'off_tag': null,
  'is_built_in': builtIn ? 1 : 0,
  'sort_order': 50,
  'default_location_id': defaultLocationId,
  'updated_at': updatedAt,
  'deleted_at': deletedAt,
  'sync_version': syncVersion,
  'source_device_id': source,
};

/// A full `locations` row.
SyncRow locationRow(
  String id, {
  String name = 'Location',
  bool builtIn = false,
  int updatedAt = 1765000000,
  int? deletedAt,
  int syncVersion = 1,
  String source = 'dev-remote',
}) => {
  'id': id,
  'name': name,
  'color_key': null,
  'is_built_in': builtIn ? 1 : 0,
  'sort_order': 50,
  'updated_at': updatedAt,
  'deleted_at': deletedAt,
  'sync_version': syncVersion,
  'source_device_id': source,
};

/// A file holding [rows] (missing tables empty), validated the way a
/// downloaded one is.
PantryPayload payloadOf(
  Map<String, List<SyncRow>> rows, {
  String pantryId = 'pantry-1',
}) {
  final payload = PantryPayload(
    pantryId: pantryId,
    writtenBy: 'dev-remote',
    writtenAt: 1765000000,
    rows: {
      for (final spec in syncTables) spec.name: rows[spec.name] ?? const [],
    },
  );
  return PantryPayloadCodec.decode(PantryPayloadCodec.encode(payload));
}
