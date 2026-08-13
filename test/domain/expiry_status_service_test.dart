import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/domain/entities/entities.dart';
import 'package:open_fridge_manager/domain/services/expiry_status_service.dart';

void main() {
  const service = ExpiryStatusService();

  StatusRule expiringRule(int thresholdDays) => StatusRule(
    id: 'status_expiring',
    statusKey: 'expiring',
    name: 'Expiring',
    thresholdDays: thresholdDays,
    isBuiltIn: true,
    sortOrder: 1,
    updatedAt: DateTime(2026, 8, 13),
    syncVersion: 1,
    sourceDeviceId: 'device-a',
  );

  final defaultRules = [expiringRule(3)];

  group('resolve', () {
    test('a null expiry date is always fresh', () {
      final status = service.resolve(
        expiryDate: null,
        rules: defaultRules,
        now: DateTime(2026, 8, 13),
      );
      expect(status, ProductStatus.fresh);
    });

    test('expiring today is expiring, not expired', () {
      final status = service.resolve(
        expiryDate: DateTime(2026, 8, 13),
        rules: defaultRules,
        now: DateTime(2026, 8, 13),
      );
      expect(status, ProductStatus.expiring);
    });

    test('expiring today at a late hour is still not expired', () {
      // The bug this guards against: comparing `now` (with a time-of-day
      // component) directly against a midnight `expiryDate` would make an
      // item expiring "today" look expired the moment the clock passes
      // 00:00. Both sides must be normalized to the same calendar day.
      final status = service.resolve(
        expiryDate: DateTime(2026, 8, 13),
        rules: defaultRules,
        now: DateTime(2026, 8, 13, 23, 59),
      );
      expect(status, ProductStatus.expiring);
    });

    test('expiring tomorrow, within threshold, is expiring', () {
      final status = service.resolve(
        expiryDate: DateTime(2026, 8, 14),
        rules: defaultRules,
        now: DateTime(2026, 8, 13),
      );
      expect(status, ProductStatus.expiring);
    });

    test('expired yesterday is expired', () {
      final status = service.resolve(
        expiryDate: DateTime(2026, 8, 12),
        rules: defaultRules,
        now: DateTime(2026, 8, 13),
      );
      expect(status, ProductStatus.expired);
    });

    test('well beyond the threshold is fresh', () {
      final status = service.resolve(
        expiryDate: DateTime(2026, 8, 30),
        rules: defaultRules,
        now: DateTime(2026, 8, 13),
      );
      expect(status, ProductStatus.fresh);
    });

    test('exactly at the threshold boundary is expiring', () {
      // threshold = 3: an item expiring in exactly 3 days is still expiring.
      final status = service.resolve(
        expiryDate: DateTime(2026, 8, 16),
        rules: defaultRules,
        now: DateTime(2026, 8, 13),
      );
      expect(status, ProductStatus.expiring);
    });

    test('one day beyond the threshold boundary is fresh', () {
      final status = service.resolve(
        expiryDate: DateTime(2026, 8, 17),
        rules: defaultRules,
        now: DateTime(2026, 8, 13),
      );
      expect(status, ProductStatus.fresh);
    });

    test('a threshold of 0 only flags items expiring today', () {
      final rules = [expiringRule(0)];
      expect(
        service.resolve(
          expiryDate: DateTime(2026, 8, 13),
          rules: rules,
          now: DateTime(2026, 8, 13),
        ),
        ProductStatus.expiring,
      );
      expect(
        service.resolve(
          expiryDate: DateTime(2026, 8, 14),
          rules: rules,
          now: DateTime(2026, 8, 13),
        ),
        ProductStatus.fresh,
      );
    });

    test('a modified threshold changes the classification immediately', () {
      final expiryDate = DateTime(2026, 8, 20);
      final now = DateTime(2026, 8, 13);

      expect(
        service.resolve(
          expiryDate: expiryDate,
          rules: [expiringRule(3)],
          now: now,
        ),
        ProductStatus.fresh,
      );
      expect(
        service.resolve(
          expiryDate: expiryDate,
          rules: [expiringRule(7)],
          now: now,
        ),
        ProductStatus.expiring,
      );
    });

    test('crossing midnight changes the classification without editing the product', () {
      final expiryDate = DateTime(2026, 8, 13);

      expect(
        service.resolve(
          expiryDate: expiryDate,
          rules: defaultRules,
          now: DateTime(2026, 8, 13, 23),
        ),
        ProductStatus.expiring,
      );
      expect(
        service.resolve(
          expiryDate: expiryDate,
          rules: defaultRules,
          now: DateTime(2026, 8, 14, 0, 1),
        ),
        ProductStatus.expired,
      );
    });

    test(
      'with no active expiring rule, nothing is ever classified as expiring',
      () {
        final status = service.resolve(
          expiryDate: DateTime(2026, 8, 14),
          rules: const [],
          now: DateTime(2026, 8, 13),
        );
        expect(status, ProductStatus.fresh);
      },
    );
  });

  group('daysUntilExpiry', () {
    test('returns null for a product without an expiry date', () {
      expect(
        service.daysUntilExpiry(expiryDate: null, now: DateTime(2026, 8, 13)),
        isNull,
      );
    });

    test('returns 0 for a product expiring today', () {
      expect(
        service.daysUntilExpiry(
          expiryDate: DateTime(2026, 8, 13),
          now: DateTime(2026, 8, 13, 18),
        ),
        0,
      );
    });

    test('returns a negative count for an already-expired product', () {
      expect(
        service.daysUntilExpiry(
          expiryDate: DateTime(2026, 8, 10),
          now: DateTime(2026, 8, 13),
        ),
        -3,
      );
    });
  });
}
