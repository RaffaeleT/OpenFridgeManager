/// Stable, deterministic identifiers for the built-in taxonomy rows.
///
/// # Why these are not uuids
///
/// Every device creates its own local database and runs the same seed. If the
/// seed generated a random uuid per row, "Fridge" would have id `a1b2…` on the
/// phone and `f9e8…` on the tablet. As soon as the two databases are merged
/// through Drive sync, the merge has no way to tell that those two rows are the
/// same concept: the user would end up with eight locations instead of four,
/// and every product would point at whichever duplicate its own device created.
///
/// Using a constant string as the primary key makes the two devices converge on
/// the same key *by construction*, with no merge heuristic and no mapping
/// table. It also makes the seed naturally idempotent: re-running it can only
/// hit the same primary keys.
///
/// # Stability contract
///
/// These constants are part of the persisted data format. **Never change or
/// reuse an existing value**: doing so would orphan the foreign keys of every
/// product already stored on every installed device. Adding new ones is safe.
library;

/// `source_device_id` of a built-in row that nobody has modified (ADR-11, D5).
///
/// Part of the persisted and shared data format, like the ids below: never
/// change it. Not a uuid, so it cannot collide with a real device id; and the
/// sync capture triggers compare `source_device_id` with this device's id, so
/// a seed write is never counted as a local change.
const String kBuiltInSourceDeviceId = 'builtin';

/// Deterministic ids of the built-in storage locations.
abstract final class BuiltInLocationIds {
  /// The fridge.
  static const String fridge = 'loc_fridge';

  /// The freezer.
  static const String freezer = 'loc_freezer';

  /// The pantry.
  static const String pantry = 'loc_pantry';

  /// The cellar.
  static const String cellar = 'loc_cellar';
}

/// Deterministic ids of the built-in status rules.
abstract final class BuiltInStatusRuleIds {
  /// Well within date.
  static const String fresh = 'status_fresh';

  /// Approaching the expiry date.
  static const String expiring = 'status_expiring';

  /// Past the expiry date.
  static const String expired = 'status_expired';
}

/// Deterministic ids of the built-in Open Food Facts categories.
abstract final class BuiltInCategoryIds {
  /// Milk, cheese, yogurt.
  static const String dairy = 'cat_dairy';

  /// Meat, poultry, fish and seafood.
  static const String meatFish = 'cat_meat_fish';

  /// Fresh fruit and vegetables.
  static const String produce = 'cat_produce';

  /// Bread and other baked goods.
  static const String baked = 'cat_baked';

  /// Drinks.
  static const String beverages = 'cat_beverages';

  /// Frozen products.
  static const String frozen = 'cat_frozen';

  /// Shelf-stable groceries (pasta, rice, canned goods).
  static const String pantryStaples = 'cat_pantry_staples';

  /// Snacks and confectionery.
  static const String snacks = 'cat_snacks';

  /// Condiments and sauces.
  static const String condiments = 'cat_condiments';

  /// Fallback category for anything that cannot be classified.
  ///
  /// Used as the default when an Open Food Facts product carries no category we
  /// recognize, so that `product_items.category_id` is never null.
  static const String other = 'cat_other';
}
