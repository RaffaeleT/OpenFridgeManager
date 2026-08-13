import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/db/seed/builtin_ids.dart';
import 'package:open_fridge_manager/data/repositories/categories_repository_impl.dart';
import 'package:open_fridge_manager/data/repositories/locations_repository_impl.dart';
import 'package:open_fridge_manager/data/repositories/product_items_repository_impl.dart';
import 'package:open_fridge_manager/data/repositories/status_rules_repository_impl.dart';
import 'package:open_fridge_manager/domain/entities/entities.dart';
import 'package:open_fridge_manager/domain/repositories/product_items_repository.dart';
import 'package:open_fridge_manager/domain/services/inventory_query_service.dart';

import '../db/test_database.dart';

void main() {
  late AppDatabase db;
  late InventoryQueryService service;
  late ProductItemsRepositoryImpl productItems;

  setUp(() {
    db = openTestDatabase();
    productItems = ProductItemsRepositoryImpl(
      db.productItemsDao,
      deviceId: 'device-a',
    );
    service = InventoryQueryService(
      productItems: productItems,
      locations: LocationsRepositoryImpl(db.locationsDao, deviceId: 'device-a'),
      categories: CategoriesRepositoryImpl(
        db.categoriesDao,
        deviceId: 'device-a',
      ),
      statusRules: StatusRulesRepositoryImpl(
        db.statusRulesDao,
        deviceId: 'device-a',
      ),
    );
  });
  tearDown(() => db.close());

  Future<void> addProduct({
    required String id,
    String name = 'Product',
    String categoryId = BuiltInCategoryIds.dairy,
    String locationId = BuiltInLocationIds.fridge,
    DateTime? expiryDate,
    String? brand,
  }) async {
    await productItems.insert(
      id,
      NewProductItem(
        name: name,
        categoryId: categoryId,
        locationId: locationId,
        expiryDate: expiryDate,
        brand: brand,
      ),
      now: testNow,
    );
  }

  group('countsByLocation', () {
    test('every active location is present, defaulting to 0', () async {
      final counts = await service.countsByLocation();

      expect(
        counts.keys,
        containsAll(<String>[
          BuiltInLocationIds.fridge,
          BuiltInLocationIds.freezer,
          BuiltInLocationIds.pantry,
          BuiltInLocationIds.cellar,
        ]),
      );
      expect(counts[BuiltInLocationIds.fridge], 0);
    });

    test('counts non-deleted products per location', () async {
      await addProduct(id: 'p1', locationId: BuiltInLocationIds.fridge);
      await addProduct(id: 'p2', locationId: BuiltInLocationIds.fridge);
      await addProduct(id: 'p3', locationId: BuiltInLocationIds.freezer);
      await db.productItemsDao.softDelete(
        'p3',
        deviceId: 'device-a',
        now: testNow,
      );

      final counts = await service.countsByLocation();

      expect(counts[BuiltInLocationIds.fridge], 2);
      expect(counts[BuiltInLocationIds.freezer], 0);
    });
  });

  group('countsByStatus', () {
    test('every ProductStatus is present, defaulting to 0', () async {
      final counts = await service.countsByStatus(now: testNow);
      expect(counts.keys, containsAll(ProductStatus.values));
    });

    test('classifies products consistently with ExpiryStatusService', () async {
      await addProduct(
        id: 'fresh',
        expiryDate: testNow.add(const Duration(days: 30)),
      );
      await addProduct(
        id: 'expiring',
        expiryDate: testNow.add(const Duration(days: 1)),
      );
      await addProduct(
        id: 'expired',
        expiryDate: testNow.subtract(const Duration(days: 1)),
      );
      await addProduct(id: 'no-date');

      final counts = await service.countsByStatus(now: testNow);

      expect(counts[ProductStatus.fresh], 2);
      expect(counts[ProductStatus.expiring], 1);
      expect(counts[ProductStatus.expired], 1);
    });
  });

  group('filter', () {
    setUp(() async {
      await addProduct(
        id: 'p1',
        name: 'Fridge dairy fresh',
        locationId: BuiltInLocationIds.fridge,
        categoryId: BuiltInCategoryIds.dairy,
        expiryDate: testNow.add(const Duration(days: 30)),
      );
      await addProduct(
        id: 'p2',
        name: 'Fridge dairy expiring',
        locationId: BuiltInLocationIds.fridge,
        categoryId: BuiltInCategoryIds.dairy,
        expiryDate: testNow.add(const Duration(days: 1)),
      );
      await addProduct(
        id: 'p3',
        name: 'Freezer meat fresh',
        locationId: BuiltInLocationIds.freezer,
        categoryId: BuiltInCategoryIds.meatFish,
        expiryDate: testNow.add(const Duration(days: 60)),
      );
    });

    test('filters by location alone', () async {
      final result = await service.filter(
        locationId: BuiltInLocationIds.fridge,
        now: testNow,
      );
      expect(result.map((e) => e.item.id), unorderedEquals(['p1', 'p2']));
    });

    test('filters by category alone', () async {
      final result = await service.filter(
        categoryId: BuiltInCategoryIds.meatFish,
        now: testNow,
      );
      expect(result.map((e) => e.item.id), ['p3']);
    });

    test('filters by status alone', () async {
      final result = await service.filter(
        status: ProductStatus.expiring,
        now: testNow,
      );
      expect(result.map((e) => e.item.id), ['p2']);
    });

    test('combines location, category and status filters', () async {
      final result = await service.filter(
        locationId: BuiltInLocationIds.fridge,
        categoryId: BuiltInCategoryIds.dairy,
        status: ProductStatus.fresh,
        now: testNow,
      );
      expect(result.map((e) => e.item.id), ['p1']);
    });

    test(
      'with no filters, returns everything sorted by nearest expiry',
      () async {
        final result = await service.filter(now: testNow);
        expect(result.map((e) => e.item.id), ['p2', 'p1', 'p3']);
      },
    );
  });

  group('expiringSoon', () {
    test('excludes fresh products and sorts by nearest expiry', () async {
      await addProduct(
        id: 'fresh',
        expiryDate: testNow.add(const Duration(days: 30)),
      );
      await addProduct(
        id: 'expired',
        expiryDate: testNow.subtract(const Duration(days: 2)),
      );
      await addProduct(id: 'expiring-soon', expiryDate: testNow);
      await addProduct(
        id: 'expiring-later',
        expiryDate: testNow.add(const Duration(days: 2)),
      );

      final result = await service.expiringSoon(now: testNow);

      expect(result.map((e) => e.item.id), [
        'expired',
        'expiring-soon',
        'expiring-later',
      ]);
    });

    test('respects the limit', () async {
      await addProduct(id: 'p1', expiryDate: testNow);
      await addProduct(
        id: 'p2',
        expiryDate: testNow.add(const Duration(days: 1)),
      );
      await addProduct(
        id: 'p3',
        expiryDate: testNow.add(const Duration(days: 2)),
      );

      final result = await service.expiringSoon(limit: 2, now: testNow);
      expect(result, hasLength(2));
    });
  });

  group('pantrySnapshotJson', () {
    test('produces a JSON array with the expected fields', () async {
      await addProduct(
        id: 'p1',
        name: 'Yogurt',
        brand: 'Danone',
        categoryId: BuiltInCategoryIds.dairy,
        expiryDate: testNow.add(const Duration(days: 5)),
      );

      final json = await service.pantrySnapshotJson(now: testNow);
      final decoded = jsonDecode(json) as List<dynamic>;

      expect(decoded, hasLength(1));
      final entry = decoded.single as Map<String, dynamic>;
      expect(entry['name'], 'Yogurt');
      expect(entry['brand'], 'Danone');
      expect(entry['category'], isNotNull);
      expect(entry['daysUntilExpiry'], 5);
      expect(entry['status'], ProductStatus.fresh.key);
    });

    test('produces valid JSON for an empty inventory', () async {
      final json = await service.pantrySnapshotJson(now: testNow);
      expect(jsonDecode(json), isEmpty);
    });
  });
}
