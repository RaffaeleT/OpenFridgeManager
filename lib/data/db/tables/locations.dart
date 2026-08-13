import 'package:drift/drift.dart';

import 'sync_columns.dart';

/// Storage locations (fridge, freezer, pantry, cellar, plus anything the user
/// adds from Settings).
///
/// Built-in rows are seeded with *deterministic* ids (see
/// `lib/data/db/seed/builtin_ids.dart`) so that two devices independently
/// creating their local database converge on the same primary keys. A random
/// uuid would make the future sync merge treat "Fridge on phone" and
/// "Fridge on tablet" as two distinct locations.
@TableIndex(name: 'idx_locations_deleted_at', columns: {#deletedAt})
class Locations extends Table with SyncColumns {
  /// Stable identifier. Deterministic for built-in rows, uuid for user rows.
  TextColumn get id => text().withLength(min: 1, max: 64)();

  /// Display name. Editable by the user, even for built-in rows.
  TextColumn get name => text().withLength(min: 1, max: 100)();

  /// Machine-readable key for built-in rows (`fridge`, `freezer`, `pantry`,
  /// `cellar`), used to map a row onto its `SemanticColors` entry. Null for
  /// user-created locations, which fall back to a neutral color.
  TextColumn get colorKey => text().withLength(min: 1, max: 40).nullable()();

  /// Whether this row was created by the built-in seed. Built-in rows can be
  /// renamed but not deleted, so that product foreign keys never dangle.
  BoolColumn get isBuiltIn => boolean().withDefault(const Constant(false))();

  /// Manual ordering position for list views.
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
