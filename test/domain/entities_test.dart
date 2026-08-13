import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/domain/entities/entities.dart';

void main() {
  final now = DateTime.utc(2026, 8, 13, 12);

  ProductItem buildItem() => ProductItem(
    id: 'p1',
    name: 'Milk',
    categoryId: 'cat_dairy',
    locationId: 'loc_fridge',
    quantity: 1,
    unit: 'pcs',
    addedAt: now,
    updatedAt: now,
    syncVersion: 1,
    sourceDeviceId: 'device-a',
    expiryDate: now.add(const Duration(days: 5)),
  );

  group('ProductStatus', () {
    test('resolves a status from its key', () {
      expect(ProductStatus.fromKey('fresh'), ProductStatus.fresh);
      expect(ProductStatus.fromKey('expiring'), ProductStatus.expiring);
      expect(ProductStatus.fromKey('expired'), ProductStatus.expired);
    });

    test('returns null for an unknown key instead of throwing', () {
      expect(ProductStatus.fromKey('nonsense'), isNull);
    });
  });

  group('ProductItem', () {
    test('values with the same fields are equal', () {
      expect(buildItem(), buildItem());
      expect(buildItem().hashCode, buildItem().hashCode);
    });

    test('copyWith replaces only the given fields', () {
      final updated = buildItem().copyWith(name: 'Whole milk');

      expect(updated.name, 'Whole milk');
      expect(updated.id, 'p1');
      expect(updated.expiryDate, buildItem().expiryDate);
    });

    test('copyWith can clear a nullable field', () {
      final cleared = buildItem().copyWith(expiryDate: null);

      expect(cleared.expiryDate, isNull);
      expect(
        buildItem().copyWith().expiryDate,
        isNotNull,
        reason: 'omitting the argument must leave the field untouched',
      );
    });

    test('isDeleted reflects the tombstone', () {
      expect(buildItem().isDeleted, isFalse);
      expect(buildItem().copyWith(deletedAt: now).isDeleted, isTrue);
    });
  });

  group('StatusRule', () {
    test('exposes the matching ProductStatus', () {
      final rule = StatusRule(
        id: 'status_expiring',
        statusKey: 'expiring',
        name: 'Expiring',
        thresholdDays: 3,
        isBuiltIn: true,
        sortOrder: 1,
        updatedAt: now,
        syncVersion: 1,
        sourceDeviceId: 'device-a',
      );

      expect(rule.status, ProductStatus.expiring);
      expect(rule.copyWith(thresholdDays: 7).thresholdDays, 7);
    });
  });

  group('StorageLocation and ProductCategory', () {
    test('support equality and copyWith', () {
      final location = StorageLocation(
        id: 'loc_fridge',
        name: 'Fridge',
        colorKey: 'fridge',
        isBuiltIn: true,
        sortOrder: 0,
        updatedAt: now,
        syncVersion: 1,
        sourceDeviceId: 'device-a',
      );
      expect(location.copyWith(name: 'Fridge'), location);
      expect(location.copyWith(name: 'Garage').name, 'Garage');

      final category = ProductCategory(
        id: 'cat_dairy',
        name: 'Dairy',
        offTag: 'en:dairies',
        isBuiltIn: true,
        sortOrder: 0,
        updatedAt: now,
        syncVersion: 1,
        sourceDeviceId: 'device-a',
      );
      expect(category.copyWith(offTag: null).offTag, isNull);
      expect(category.copyWith().offTag, 'en:dairies');
    });
  });
}
