import 'builtin_ids.dart';

/// Revision `R` of the built-in definitions below (ADR-11, D5).
///
/// The seed writes every built-in row with `updated_at` = 1970-01-01T00:00:00Z
/// plus `R` seconds and `source_device_id` = [kBuiltInSourceDeviceId]: two
/// untouched seeds are then identical byte for byte, whatever the install
/// date, and any real modification (with a real timestamp) dominates them in
/// the last-writer-wins order.
///
/// **Bump it** when a release changes a built-in definition, together with a
/// migration step that rewrites the rows still carrying the previous revision
/// and the sentinel (the untouched ones) to the new definition: the new
/// definition then wins over the old one on devices not yet updated.
const int kBuiltInRevision = 1;

/// [kBuiltInRevision] as the `DateTime` the seed stores in `updated_at`.
///
/// drift stores `DateTime` as unix seconds, so this is the integer `R` on
/// disk.
DateTime get builtInRevisionTimestamp =>
    DateTime.fromMillisecondsSinceEpoch(kBuiltInRevision * 1000, isUtc: true);

/// Plain description of a built-in storage location.
class BuiltInLocation {
  /// Creates a built-in location descriptor.
  const BuiltInLocation({
    required this.id,
    required this.name,
    required this.colorKey,
    required this.sortOrder,
  });

  /// Deterministic id, see [BuiltInLocationIds].
  final String id;

  /// Default display name (English; the UI localizes built-ins by [colorKey]).
  final String name;

  /// Key matching the corresponding `SemanticColors` field.
  final String colorKey;

  /// Position in list views.
  final int sortOrder;
}

/// Plain description of a built-in status rule.
class BuiltInStatusRule {
  /// Creates a built-in status rule descriptor.
  const BuiltInStatusRule({
    required this.id,
    required this.statusKey,
    required this.name,
    required this.thresholdDays,
    required this.sortOrder,
  });

  /// Deterministic id, see [BuiltInStatusRuleIds].
  final String id;

  /// Machine-readable status key (`fresh`, `expiring`, `expired`).
  final String statusKey;

  /// Default display name.
  final String name;

  /// Days-before-expiry threshold; only meaningful for `expiring`.
  final int thresholdDays;

  /// Position in list views.
  final int sortOrder;
}

/// Plain description of a built-in category.
class BuiltInCategory {
  /// Creates a built-in category descriptor.
  const BuiltInCategory({
    required this.id,
    required this.name,
    required this.offTag,
    required this.sortOrder,
    this.defaultLocationId,
  });

  /// Deterministic id, see [BuiltInCategoryIds].
  final String id;

  /// Default display name.
  final String name;

  /// Canonical Open Food Facts tag, or null for the fallback category.
  final String? offTag;

  /// Position in list views.
  final int sortOrder;

  /// Location suggested by default in the scan Add flow, or null when this
  /// category has no obvious default (e.g. the `other` fallback).
  final String? defaultLocationId;
}

/// The four built-in storage locations.
///
/// [BuiltInLocation.colorKey] values match the `SemanticColors` fields defined
/// in `lib/core/theme/semantic_colors.dart` (`locationFridge`,
/// `locationFreezer`, `locationPantry`, `locationCellar`).
const List<BuiltInLocation> builtInLocations = [
  BuiltInLocation(
    id: BuiltInLocationIds.fridge,
    name: 'Fridge',
    colorKey: 'fridge',
    sortOrder: 0,
  ),
  BuiltInLocation(
    id: BuiltInLocationIds.freezer,
    name: 'Freezer',
    colorKey: 'freezer',
    sortOrder: 1,
  ),
  BuiltInLocation(
    id: BuiltInLocationIds.pantry,
    name: 'Pantry',
    colorKey: 'pantry',
    sortOrder: 2,
  ),
  BuiltInLocation(
    id: BuiltInLocationIds.cellar,
    name: 'Cellar',
    colorKey: 'cellar',
    sortOrder: 3,
  ),
];

/// Default number of days before expiry at which an item becomes "expiring".
const int defaultExpiringThresholdDays = 3;

/// The three built-in status rules.
const List<BuiltInStatusRule> builtInStatusRules = [
  BuiltInStatusRule(
    id: BuiltInStatusRuleIds.fresh,
    statusKey: 'fresh',
    name: 'Fresh',
    thresholdDays: 0,
    sortOrder: 0,
  ),
  BuiltInStatusRule(
    id: BuiltInStatusRuleIds.expiring,
    statusKey: 'expiring',
    name: 'Expiring',
    thresholdDays: defaultExpiringThresholdDays,
    sortOrder: 1,
  ),
  BuiltInStatusRule(
    id: BuiltInStatusRuleIds.expired,
    statusKey: 'expired',
    name: 'Expired',
    thresholdDays: 0,
    sortOrder: 2,
  ),
];

/// The built-in Open Food Facts categories, plus the `other` fallback.
///
/// The `offTag` values are canonical OFF category tags. `other` has none: it is
/// a local fallback bucket, not an OFF concept.
const List<BuiltInCategory> builtInCategories = [
  BuiltInCategory(
    id: BuiltInCategoryIds.dairy,
    name: 'Dairy',
    offTag: 'en:dairies',
    sortOrder: 0,
    defaultLocationId: BuiltInLocationIds.fridge,
  ),
  BuiltInCategory(
    id: BuiltInCategoryIds.meatFish,
    name: 'Meat & fish',
    offTag: 'en:meats-and-their-products',
    sortOrder: 1,
    defaultLocationId: BuiltInLocationIds.fridge,
  ),
  BuiltInCategory(
    id: BuiltInCategoryIds.produce,
    name: 'Produce',
    offTag: 'en:fruits-and-vegetables-based-foods',
    sortOrder: 2,
    defaultLocationId: BuiltInLocationIds.fridge,
  ),
  BuiltInCategory(
    id: BuiltInCategoryIds.baked,
    name: 'Baked goods',
    offTag: 'en:breads',
    sortOrder: 3,
    defaultLocationId: BuiltInLocationIds.pantry,
  ),
  BuiltInCategory(
    id: BuiltInCategoryIds.beverages,
    name: 'Beverages',
    offTag: 'en:beverages',
    sortOrder: 4,
    defaultLocationId: BuiltInLocationIds.fridge,
  ),
  BuiltInCategory(
    id: BuiltInCategoryIds.frozen,
    name: 'Frozen foods',
    offTag: 'en:frozen-foods',
    sortOrder: 5,
    defaultLocationId: BuiltInLocationIds.freezer,
  ),
  BuiltInCategory(
    id: BuiltInCategoryIds.pantryStaples,
    name: 'Pantry staples',
    offTag: 'en:groceries',
    sortOrder: 6,
    defaultLocationId: BuiltInLocationIds.pantry,
  ),
  BuiltInCategory(
    id: BuiltInCategoryIds.snacks,
    name: 'Snacks',
    offTag: 'en:snacks',
    sortOrder: 7,
    defaultLocationId: BuiltInLocationIds.pantry,
  ),
  BuiltInCategory(
    id: BuiltInCategoryIds.condiments,
    name: 'Condiments',
    offTag: 'en:condiments',
    sortOrder: 8,
    defaultLocationId: BuiltInLocationIds.fridge,
  ),
  BuiltInCategory(
    id: BuiltInCategoryIds.other,
    name: 'Other',
    offTag: null,
    sortOrder: 99,
  ),
];
