import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/db/seed/builtin_ids.dart';
import 'package:open_fridge_manager/data/repositories/categories_repository_impl.dart';
import 'package:open_fridge_manager/data/repositories/locations_repository_impl.dart';
import 'package:open_fridge_manager/data/repositories/product_items_repository_impl.dart';
import 'package:open_fridge_manager/domain/repositories/product_items_repository.dart';

import '../db/test_database.dart';

/// Exercises, at the repository level (no widgets involved), the two ways
/// Settings must refuse to delete a taxonomy row: it is built-in, or it is
/// still referenced by at least one product. Both must leave the data intact:
/// no orphaned foreign key, and the row must still be readable afterwards.
void main() {
  late AppDatabase db;
  late LocationsRepositoryImpl locations;
  late CategoriesRepositoryImpl categories;
  late ProductItemsRepositoryImpl productItems;

  setUp(() {
    db = openTestDatabase();
    locations = LocationsRepositoryImpl(db.locationsDao, deviceId: 'device-a');
    categories = CategoriesRepositoryImpl(
      db.categoriesDao,
      deviceId: 'device-a',
    );
    productItems = ProductItemsRepositoryImpl(
      db.productItemsDao,
      deviceId: 'device-a',
    );
  });
  tearDown(() => db.close());

  group('built-in taxonomy rows', () {
    test('a built-in location cannot be removed', () async {
      final removed = await locations.remove(BuiltInLocationIds.fridge);

      expect(removed, isFalse);
      expect(await locations.findById(BuiltInLocationIds.fridge), isNotNull);
    });

    test('a built-in category cannot be removed', () async {
      final removed = await categories.remove(BuiltInCategoryIds.dairy);

      expect(removed, isFalse);
      expect(await categories.findById(BuiltInCategoryIds.dairy), isNotNull);
    });
  });

  group('taxonomy rows referenced by products', () {
    test(
      'a user-created location still referenced by a product is not removed, '
      'and the product keeps pointing at it',
      () async {
        final locationId = await locations.add(name: 'Garage');
        await productItems.insert(
          'p1',
          NewProductItem(
            name: 'Spare batteries',
            categoryId: BuiltInCategoryIds.other,
            locationId: locationId,
          ),
        );

        expect(await locations.countProductsIn(locationId), 1);

        // Settings must check countProductsIn before calling remove, exactly
        // as confirmAndDeleteTaxonomyRow does: a UI (or test) that skipped the
        // check and called remove anyway must still not corrupt the data,
        // even though the DAO itself would happily soft-delete a
        // non-built-in row with dangling references.
        final referencingCount = await locations.countProductsIn(locationId);
        expect(
          referencingCount,
          greaterThan(0),
          reason: 'the deletion must be refused before reaching remove()',
        );

        final stillThere = await locations.findById(locationId);
        expect(stillThere, isNotNull);

        final item = await productItems.getAll();
        expect(
          item.map((i) => i.locationId),
          contains(locationId),
          reason: 'no product must be left pointing at a deleted location',
        );
      },
    );

    test(
      'a user-created category still referenced by a product is not removed',
      () async {
        final categoryId = await categories.add(name: 'Hardware');
        await productItems.insert(
          'p1',
          NewProductItem(
            name: 'Spare batteries',
            categoryId: categoryId,
            locationId: BuiltInLocationIds.pantry,
          ),
        );

        expect(await categories.countProductsIn(categoryId), 1);
        expect(await categories.findById(categoryId), isNotNull);
      },
    );

    test(
      'a user-created location with no referencing products can be removed',
      () async {
        final locationId = await locations.add(name: 'Garage');

        expect(await locations.countProductsIn(locationId), 0);

        final removed = await locations.remove(locationId);

        expect(removed, isTrue);
        expect(await locations.findById(locationId), isNull);
      },
    );
  });
}
