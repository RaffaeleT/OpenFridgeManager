import 'package:drift/drift.dart';

/// Local cache of products resolved through Open Food Facts, keyed by barcode.
///
/// Deliberately **separate** from `product_items`:
///
/// * `product_items` is user-owned inventory state (what I have, where, until
///   when); this table is a rebuildable cache of an external catalog.
/// * It has a different lifecycle: entries expire via [fetchedAt] + TTL and can
///   be evicted at any time, whereas losing a product item is data loss.
/// * It must survive the item: after the last yogurt is consumed and its row is
///   gone, scanning the same barcode again should still resolve instantly.
/// * The future shopping list needs to reference *catalog* products that are
///   not in the fridge, which a `product_items` row cannot represent.
///
/// It carries no sync columns: it is never synced, each device rebuilds it from
/// the OFF API on demand.
@TableIndex(name: 'idx_off_cache_fetched_at', columns: {#fetchedAt})
class OffProductCache extends Table {
  /// EAN/UPC barcode, the natural key of the OFF catalog.
  TextColumn get barcode => text().withLength(min: 1, max: 64)();

  /// Product name as reported by OFF.
  TextColumn get name => text().withLength(min: 1, max: 200)();

  /// Brand as reported by OFF.
  TextColumn get brand => text().withLength(max: 200).nullable()();

  /// Canonical OFF category tag, e.g. `en:dairies`.
  TextColumn get offCategoryTag => text().withLength(max: 120).nullable()();

  /// Quantity string as reported by OFF (e.g. `500 g`).
  TextColumn get quantity => text().withLength(max: 100).nullable()();

  /// Remote URL of the product image.
  TextColumn get imageUrl => text().withLength(max: 500).nullable()();

  /// Raw JSON payload, kept so that new fields can be read later without
  /// re-fetching every cached product.
  TextColumn get rawJson => text().nullable()();

  /// When this entry was fetched. Combined with the TTL to decide staleness.
  DateTimeColumn get fetchedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {barcode};
}
