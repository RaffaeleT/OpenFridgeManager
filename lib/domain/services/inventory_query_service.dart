import 'dart:convert';

import '../entities/entities.dart';
import '../repositories/categories_repository.dart';
import '../repositories/locations_repository.dart';
import '../repositories/product_items_repository.dart';
import '../repositories/status_rules_repository.dart';
import 'expiry_status_service.dart';

/// A product enriched with its derived [status] and [daysUntilExpiry].
///
/// The UI consumes this instead of re-deriving the status itself, so that
/// [ExpiryStatusService] stays the single source of truth for the threshold
/// logic (see its doc comment: not duplicated in SQL and in Dart).
class InventoryEntry {
  /// Creates an inventory entry.
  const InventoryEntry({
    required this.item,
    required this.status,
    required this.daysUntilExpiry,
  });

  /// The underlying product.
  final ProductItem item;

  /// The product's derived status.
  final ProductStatus status;

  /// Calendar days remaining until expiry, or `null` when the product has no
  /// expiry date. Negative when already expired.
  final int? daysUntilExpiry;
}

/// Number of non-deleted products per [StorageLocation.id].
typedef LocationCounts = Map<String, int>;

/// Number of non-deleted products per [ProductStatus].
typedef StatusCounts = Map<ProductStatus, int>;

/// Aggregate queries over the inventory for the Home, Overview and Inventory
/// screens.
///
/// The database has no persisted `status` column (see
/// `docs/adr/0002-stato-prodotto-calcolato.md`), so every count and filter
/// here is computed by loading the non-deleted products and classifying them
/// through [ExpiryStatusService] — the *same* service instance the rest of
/// the app uses, so a count reported by Overview can never disagree with the
/// badge shown in Inventory or Home.
class InventoryQueryService {
  /// Creates the service.
  const InventoryQueryService({
    required this.productItems,
    required this.locations,
    required this.categories,
    required this.statusRules,
    this.expiryStatusService = const ExpiryStatusService(),
  });

  /// The repository this service reads the inventory from.
  final ProductItemsRepository productItems;

  /// The repository this service reads locations from.
  final LocationsRepository locations;

  /// The repository this service reads categories from.
  final CategoriesRepository categories;

  /// The repository this service reads status rules from.
  final StatusRulesRepository statusRules;

  /// The service used to classify products by status.
  final ExpiryStatusService expiryStatusService;

  Future<List<InventoryEntry>> _classifiedInventory({DateTime? now}) async {
    final items = await productItems.getAll();
    final rules = await statusRules.getAll();
    return _classify(items, rules, now: now);
  }

  List<InventoryEntry> _classify(
    List<ProductItem> items,
    List<StatusRule> rules, {
    DateTime? now,
  }) {
    return [
      for (final item in items)
        InventoryEntry(
          item: item,
          status: expiryStatusService.resolve(
            expiryDate: item.expiryDate,
            rules: rules,
            now: now,
          ),
          daysUntilExpiry: expiryStatusService.daysUntilExpiry(
            expiryDate: item.expiryDate,
            now: now,
          ),
        ),
    ];
  }

  /// Products expiring soonest, for the Home screen.
  ///
  /// Includes every non-fresh product (`expiring` and `expired`), sorted by
  /// nearest expiry date first (already-expired products sort before
  /// not-yet-expired ones, oldest expiry first). Products without an expiry
  /// date are always `fresh` and therefore never included.
  ///
  /// [limit] caps the result size; `null` returns every matching product.
  Future<List<InventoryEntry>> expiringSoon({int? limit, DateTime? now}) async {
    final entries = await _classifiedInventory(now: now);
    final soon = entries.where((e) => e.status != ProductStatus.fresh).toList()
      ..sort((a, b) => a.daysUntilExpiry!.compareTo(b.daysUntilExpiry!));
    if (limit != null && soon.length > limit) {
      return soon.sublist(0, limit);
    }
    return soon;
  }

  /// Counts non-deleted products per storage location, for the Overview
  /// tiles.
  ///
  /// Every active [StorageLocation] is present in the result, defaulting to
  /// `0`, so the UI does not need to special-case a location with nothing in
  /// it.
  Future<LocationCounts> countsByLocation() async {
    final allLocations = await locations.getAll();
    final items = await productItems.getAll();
    final counts = <String, int>{for (final l in allLocations) l.id: 0};
    for (final item in items) {
      counts.update(item.locationId, (value) => value + 1, ifAbsent: () => 1);
    }
    return counts;
  }

  /// Counts non-deleted products per derived [ProductStatus], for the
  /// Overview tiles.
  ///
  /// Every [ProductStatus] value is present in the result, defaulting to `0`.
  Future<StatusCounts> countsByStatus({DateTime? now}) async {
    final entries = await _classifiedInventory(now: now);
    final counts = <ProductStatus, int>{
      for (final status in ProductStatus.values) status: 0,
    };
    for (final entry in entries) {
      counts.update(entry.status, (value) => value + 1, ifAbsent: () => 1);
    }
    return counts;
  }

  /// Returns the inventory filtered by any combination of [locationId],
  /// [categoryId] and [status], sorted by nearest expiry date first.
  ///
  /// A `null` filter parameter means "no constraint on that dimension".
  /// Products without an expiry date sort last, since they have no
  /// meaningful expiry ordering.
  Future<List<InventoryEntry>> filter({
    String? locationId,
    String? categoryId,
    ProductStatus? status,
    DateTime? now,
  }) async {
    final entries = await _classifiedInventory(now: now);
    final filtered = entries.where((e) {
      if (locationId != null && e.item.locationId != locationId) {
        return false;
      }
      if (categoryId != null && e.item.categoryId != categoryId) {
        return false;
      }
      if (status != null && e.status != status) {
        return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      final aDays = a.daysUntilExpiry;
      final bDays = b.daysUntilExpiry;
      if (aDays == null && bDays == null) {
        return 0;
      }
      if (aDays == null) {
        return 1;
      }
      if (bDays == null) {
        return -1;
      }
      return aDays.compareTo(bDays);
    });
    return filtered;
  }

  /// Builds a JSON-serializable snapshot of the pantry: name, brand, OFF
  /// category and days-to-expiry per product.
  ///
  /// This is a predisposition for future recipe suggestion / RAG / LLM
  /// features (see the plan's "Future development" section): it captures
  /// exactly the fields such a consumer would need, without exposing
  /// internal ids, sync metadata or notes.
  Future<String> pantrySnapshotJson({DateTime? now}) async {
    final entries = await _classifiedInventory(now: now);
    final categoriesById = {for (final c in await categories.getAll()) c.id: c};

    final snapshot = [
      for (final entry in entries)
        {
          'name': entry.item.name,
          'brand': entry.item.brand,
          'category': categoriesById[entry.item.categoryId]?.name,
          'offCategoryTag': categoriesById[entry.item.categoryId]?.offTag,
          'quantity': entry.item.quantity,
          'unit': entry.item.unit,
          'daysUntilExpiry': entry.daysUntilExpiry,
          'status': entry.status.key,
        },
    ];
    return jsonEncode(snapshot);
  }
}
