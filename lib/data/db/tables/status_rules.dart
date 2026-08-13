import 'package:drift/drift.dart';

import 'sync_columns.dart';

/// Rules that map a product's expiry date onto a status (fresh / expiring /
/// expired).
///
/// The status itself is **never persisted** on `product_items`: it is derived
/// at query time from `expiryDate` and these rules. Storing it would make every
/// row stale the moment the clock passes midnight, and would force a full-table
/// rewrite whenever the user changes the "expiring" threshold in Settings.
/// See `docs/adr/0002-stato-prodotto-calcolato.md`.
@TableIndex(name: 'idx_status_rules_deleted_at', columns: {#deletedAt})
class StatusRules extends Table with SyncColumns {
  /// Stable identifier. Deterministic for the three built-in rules.
  TextColumn get id => text().withLength(min: 1, max: 64)();

  /// Machine-readable key (`fresh`, `expiring`, `expired`) used to map the rule
  /// onto the [ProductStatus] enum and onto `SemanticColors`.
  ///
  /// Unique, because the status resolution logic looks rules up by key and two
  /// rows claiming the same key would make the outcome order-dependent.
  TextColumn get statusKey => text().withLength(min: 1, max: 40)();

  /// Display name, editable by the user.
  TextColumn get name => text().withLength(min: 1, max: 100)();

  /// Threshold in days before the expiry date at which the rule starts to
  /// apply.
  ///
  /// Only meaningful for the `expiring` rule (default 3): an item is
  /// "expiring" when it expires within this many days. `expired` uses 0 (the
  /// date is in the past) and `fresh` is the fallback when no other rule
  /// matches, so both keep 0 here.
  IntColumn get thresholdDays => integer().withDefault(const Constant(0))();

  /// Whether this row was created by the built-in seed. The three built-in
  /// rules cannot be deleted: the status resolution depends on all of them
  /// being present.
  BoolColumn get isBuiltIn => boolean().withDefault(const Constant(false))();

  /// Manual ordering position for list views.
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {statusKey},
  ];
}
