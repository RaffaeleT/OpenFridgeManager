import 'package:drift/drift.dart';

import 'sync_columns.dart';

/// Product categories, aligned with the Open Food Facts taxonomy.
///
/// [offTag] keeps the canonical OFF tag (e.g. `en:dairies`) so that a product
/// recognized through OFF can be mapped onto a local category without relying
/// on the (localized, user-editable) [name].
@TableIndex(name: 'idx_categories_off_tag', columns: {#offTag})
@TableIndex(name: 'idx_categories_deleted_at', columns: {#deletedAt})
class Categories extends Table with SyncColumns {
  /// Stable identifier. Deterministic for built-in rows, uuid for user rows.
  TextColumn get id => text().withLength(min: 1, max: 64)();

  /// Display name, editable by the user.
  TextColumn get name => text().withLength(min: 1, max: 100)();

  /// Canonical Open Food Facts category tag, e.g. `en:dairies`.
  ///
  /// Nullable because a user-created category has no OFF counterpart. Not
  /// declared unique: two local categories mapping to the same OFF tag is a
  /// user-resolvable annoyance, whereas a UNIQUE violation during a sync merge
  /// would abort the whole transaction.
  TextColumn get offTag => text().withLength(min: 1, max: 120).nullable()();

  /// Whether this row was created by the built-in seed.
  BoolColumn get isBuiltIn => boolean().withDefault(const Constant(false))();

  /// Manual ordering position for list views.
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
