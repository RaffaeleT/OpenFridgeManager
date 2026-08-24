import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/ocr/expiry_date_parser.dart';
import 'package:open_fridge_manager/data/ocr/expiry_image_preprocessor.dart';
import 'package:open_fridge_manager/data/ocr/expiry_variant_reconciler.dart';

void main() {
  const reconciler = ExpiryVariantReconciler();

  ExpiryDateMatch dayMatch(DateTime date) =>
      ExpiryDateMatch(date: date, granularity: ExpiryDateGranularity.day);

  group('no candidates', () {
    test('empty map yields none', () {
      final result = reconciler.reconcile({});

      expect(result.outcome, ExpiryReconciliationOutcome.none);
      expect(result.date, isNull);
      expect(result.candidates, isEmpty);
    });

    test('all-null results yield none', () {
      final result = reconciler.reconcile({
        ExpiryImagePreprocessVariant.v0Original: null,
        ExpiryImagePreprocessVariant.v1GrayscaleUpscaleContrast: null,
      });

      expect(result.outcome, ExpiryReconciliationOutcome.none);
      expect(result.date, isNull);
      expect(result.candidates, isEmpty);
    });
  });

  group('unanimous agreement', () {
    test('a single variant with a match yields agreed', () {
      final match = dayMatch(DateTime(2027, 3, 18));

      final result = reconciler.reconcile({
        ExpiryImagePreprocessVariant.v0Original: match,
      });

      expect(result.outcome, ExpiryReconciliationOutcome.agreed);
      expect(result.date, match);
      expect(result.candidates, [match]);
    });

    test(
      'several variants agreeing on the same date/granularity yield agreed',
      () {
        final match = dayMatch(DateTime(2027, 3, 18));

        final result = reconciler.reconcile({
          ExpiryImagePreprocessVariant.v0Original: match,
          ExpiryImagePreprocessVariant.v1GrayscaleUpscaleContrast: match,
          ExpiryImagePreprocessVariant.v2Binarized: null,
          ExpiryImagePreprocessVariant.v3Inverted: dayMatch(
            DateTime(2027, 3, 18),
          ),
        });

        expect(result.outcome, ExpiryReconciliationOutcome.agreed);
        expect(result.date, match);
        expect(result.candidates, [match]);
      },
    );

    test(
      'the same date but different granularity is NOT agreement (day vs '
      'month are different matches)',
      () {
        final dayReading = dayMatch(DateTime(2026, 5, 31));
        final monthReading = ExpiryDateMatch(
          date: DateTime(2026, 5, 31),
          granularity: ExpiryDateGranularity.month,
        );

        final result = reconciler.reconcile({
          ExpiryImagePreprocessVariant.v0Original: dayReading,
          ExpiryImagePreprocessVariant.v1GrayscaleUpscaleContrast: monthReading,
        });

        expect(result.outcome, ExpiryReconciliationOutcome.conflicting);
        expect(result.date, isNull);
        expect(result.candidates, unorderedEquals([dayReading, monthReading]));
      },
    );
  });

  group('conflicting variants', () {
    test('two variants disagreeing on the date yield conflicting, not a guess', () {
      final matchA = dayMatch(DateTime(2027, 3, 18));
      final matchB = dayMatch(DateTime(2027, 3, 19));

      final result = reconciler.reconcile({
        ExpiryImagePreprocessVariant.v0Original: matchA,
        ExpiryImagePreprocessVariant.v2Binarized: matchB,
      });

      expect(result.outcome, ExpiryReconciliationOutcome.conflicting);
      expect(
        result.date,
        isNull,
        reason:
            'per the "never invent a date" contract, disagreement must never '
            'be silently resolved by picking one variant over another',
      );
      expect(result.candidates, unorderedEquals([matchA, matchB]));
    });

    test(
      'three distinct dates across variants are all reported as candidates, '
      'de-duplicated',
      () {
        final matchA = dayMatch(DateTime(2027, 3, 18));
        final matchB = dayMatch(DateTime(2027, 3, 19));
        final matchC = dayMatch(DateTime(2027, 4, 1));

        final result = reconciler.reconcile({
          ExpiryImagePreprocessVariant.v0Original: matchA,
          ExpiryImagePreprocessVariant.v1GrayscaleUpscaleContrast: matchA,
          ExpiryImagePreprocessVariant.v2Binarized: matchB,
          ExpiryImagePreprocessVariant.v3Inverted: matchC,
        });

        expect(result.outcome, ExpiryReconciliationOutcome.conflicting);
        expect(result.date, isNull);
        expect(
          result.candidates,
          unorderedEquals([matchA, matchB, matchC]),
        );
      },
    );

    test('a null result from one variant does not count as disagreement', () {
      final match = dayMatch(DateTime(2027, 3, 18));

      final result = reconciler.reconcile({
        ExpiryImagePreprocessVariant.v0Original: match,
        ExpiryImagePreprocessVariant.v1GrayscaleUpscaleContrast: null,
        ExpiryImagePreprocessVariant.v2Binarized: match,
      });

      expect(result.outcome, ExpiryReconciliationOutcome.agreed);
      expect(result.date, match);
    });
  });
}
