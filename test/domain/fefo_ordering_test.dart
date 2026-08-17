import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/domain/entities/entities.dart';
import 'package:open_fridge_manager/domain/services/fefo_ordering.dart';

void main() {
  final at = DateTime(2026, 8, 16);

  ProductItem lot(String id, DateTime? expiryDate) => ProductItem(
    id: id,
    name: id,
    categoryId: 'cat_dairy',
    locationId: 'loc_fridge',
    quantity: 1,
    unit: 'pcs',
    expiryDate: expiryDate,
    addedAt: at,
    updatedAt: at,
    syncVersion: 1,
    sourceDeviceId: 'test-device',
  );

  group('sorted', () {
    test('orders by soonest expiry first', () {
      final result = FefoOrdering.sorted([
        lot('far', DateTime(2026, 12, 1)),
        lot('soon', DateTime(2026, 8, 20)),
        lot('expired', DateTime(2026, 7, 1)),
      ]);

      expect(result.map((i) => i.id), ['expired', 'soon', 'far']);
    });

    test('puts undated lots last, never first', () {
      final result = FefoOrdering.sorted([
        lot('undated', null),
        lot('dated', DateTime(2026, 12, 1)),
      ]);

      expect(result.map((i) => i.id), ['dated', 'undated']);
    });

    test('keeps the input order among undated lots', () {
      final result = FefoOrdering.sorted([
        lot('b', null),
        lot('a', null),
        lot('c', null),
      ]);

      expect(result.map((i) => i.id), ['b', 'a', 'c']);
    });

    test('does not mutate the input list', () {
      final input = [lot('far', DateTime(2026, 12, 1)), lot('soon', at)];

      FefoOrdering.sorted(input);

      expect(input.map((i) => i.id), ['far', 'soon']);
    });

    test('distinguishes lots expiring on the same day at different times, '
        'which a whole-days comparison would call equal', () {
      final result = FefoOrdering.sorted([
        lot('evening', DateTime(2026, 8, 20, 20)),
        lot('morning', DateTime(2026, 8, 20, 8)),
      ]);

      expect(result.map((i) => i.id), ['morning', 'evening']);
    });
  });

  group('select', () {
    test('returns null for an empty input', () {
      expect(FefoOrdering.select(const <ProductItem>[]), isNull);
    });

    test('returns the soonest-expiring lot', () {
      final chosen = FefoOrdering.select([
        lot('undated', null),
        lot('far', DateTime(2026, 12, 1)),
        lot('soon', DateTime(2026, 8, 20)),
      ]);

      expect(chosen?.id, 'soon');
    });

    test('agrees with sorted().first, including on ties', () {
      final lots = [lot('a', null), lot('b', null)];

      expect(FefoOrdering.select(lots)?.id, FefoOrdering.sorted(lots).first.id);
    });

    test('falls back to an undated lot only when nothing is dated', () {
      expect(FefoOrdering.select([lot('a', null)])?.id, 'a');
    });
  });

  group('compareDates', () {
    test('two undated dates compare equal', () {
      expect(FefoOrdering.compareDates(null, null), 0);
    });

    test('a null date always sorts after a real one, in both argument '
        'orders', () {
      expect(FefoOrdering.compareDates(null, at), greaterThan(0));
      expect(FefoOrdering.compareDates(at, null), lessThan(0));
    });
  });
}
