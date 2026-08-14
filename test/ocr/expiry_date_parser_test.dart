import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/ocr/expiry_date_parser.dart';

void main() {
  const parser = ExpiryDateParser();
  final now = DateTime(2026, 8, 13);

  group('numeric dd/MM/yyyy and variants', () {
    test('dd/MM/yyyy resolves to the exact day', () {
      final result = parser.parse('25/03/2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
      expect(result?.granularity, ExpiryDateGranularity.day);
    });

    test('dd-MM-yy with dash separators and 2-digit year', () {
      final result = parser.parse('25-03-26', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
      expect(result?.granularity, ExpiryDateGranularity.day);
    });

    test('dd.MM.yyyy with dot separators', () {
      final result = parser.parse('25.03.2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });

    test('unambiguous day-first when first field > 12', () {
      final result = parser.parse('25/03/2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });

    test('MM/dd inferred when second field > 12 and first <= 12', () {
      // 03/25/2026: 25 cannot be a month, so it must be the day even though
      // it appears second.
      final result = parser.parse('03/25/2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });

    test('genuinely ambiguous dd/MM defaults to day-first', () {
      // Both fields <= 12: 03/04/2026 is read as 3 April, not 4 March.
      final result = parser.parse('03/04/2026', now: now);
      expect(result?.date, DateTime(2026, 4, 3));
    });

    test('invalid day/month combination (both > 12) is not a candidate', () {
      final result = parser.parse('13/13/2026', now: now);
      expect(result, isNull);
    });

    test('overflowing day for the month is rejected, not rolled over', () {
      // 31/02 is not a valid date; DateTime would silently roll it to March.
      final result = parser.parse('31/02/2026', now: now);
      expect(result, isNull);
    });
  });

  group('MM/yyyy (no day)', () {
    test('MM/yyyy resolves to the last day of the month', () {
      final result = parser.parse('05/2026', now: now);
      expect(result?.date, DateTime(2026, 5, 31));
      expect(result?.granularity, ExpiryDateGranularity.month);
    });

    test('MM-yy with 2-digit year', () {
      final result = parser.parse('05-26', now: now);
      expect(result?.date, DateTime(2026, 5, 31));
    });

    test('MM.yyyy with dot separator', () {
      final result = parser.parse('02.2027', now: now);
      // February 2027 is not a leap year -> last day is 28.
      expect(result?.date, DateTime(2027, 2, 28));
    });

    test('does not double-count the tail of a dd/MM/yyyy match', () {
      final result = parser.parse('25/03/2026', now: now);
      expect(result?.granularity, ExpiryDateGranularity.day);
    });
  });

  group('month spelled out in words', () {
    test('English abbreviated month with day', () {
      final result = parser.parse('25 MAR 2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
      expect(result?.granularity, ExpiryDateGranularity.day);
    });

    test('English full month with day', () {
      final result = parser.parse('25 March 2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });

    test('Italian abbreviated month with day', () {
      final result = parser.parse('25 GEN 2026', now: now);
      expect(result?.date, DateTime(2026, 1, 25));
    });

    test('Italian full month with day', () {
      final result = parser.parse('25 gennaio 2026', now: now);
      expect(result?.date, DateTime(2026, 1, 25));
    });

    test('English MAY vs Italian MAG both resolve to May', () {
      expect(
        parser.parse('10 MAY 2026', now: now)?.date,
        DateTime(2026, 5, 10),
      );
      expect(
        parser.parse('10 MAG 2026', now: now)?.date,
        DateTime(2026, 5, 10),
      );
    });

    test('English OCT vs Italian OTT both resolve to October', () {
      expect(
        parser.parse('10 OCT 2026', now: now)?.date,
        DateTime(2026, 10, 10),
      );
      expect(
        parser.parse('10 OTT 2026', now: now)?.date,
        DateTime(2026, 10, 10),
      );
    });

    test('English DEC vs Italian DIC both resolve to December', () {
      expect(
        parser.parse('10 DEC 2026', now: now)?.date,
        DateTime(2026, 12, 10),
      );
      expect(
        parser.parse('10 DIC 2026', now: now)?.date,
        DateTime(2026, 12, 10),
      );
    });

    test('month name is case-insensitive', () {
      expect(
        parser.parse('10 dec 2026', now: now)?.date,
        DateTime(2026, 12, 10),
      );
      expect(
        parser.parse('10 DeC 2026', now: now)?.date,
        DateTime(2026, 12, 10),
      );
    });

    test('word month without a day resolves to end of month', () {
      final result = parser.parse('MAR 2026', now: now);
      expect(result?.date, DateTime(2026, 3, 31));
      expect(result?.granularity, ExpiryDateGranularity.month);
    });

    test('word month with 2-digit year', () {
      final result = parser.parse('25 MAR 26', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });

    test('unrecognized word is not treated as a month', () {
      final result = parser.parse('BATCH 2026', now: now);
      expect(result, isNull);
    });
  });

  group('prefixes', () {
    test('EXP prefix', () {
      final result = parser.parse('EXP 25/03/2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });

    test('EXP. with dot', () {
      final result = parser.parse('EXP.: 25/03/2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });

    test('Scad. (Italian) prefix', () {
      final result = parser.parse('Scad.: 25/03/2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });

    test('BBD prefix', () {
      final result = parser.parse('BBD 25/03/2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });

    test('Best before prefix', () {
      final result = parser.parse('Best before 25/03/2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });

    test('TMC prefix', () {
      final result = parser.parse('TMC 25/03/2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });

    test('Da consumarsi preferibilmente entro (Italian) prefix', () {
      final result = parser.parse(
        'Da consumarsi preferibilmente entro 25/03/2026',
        now: now,
      );
      expect(result?.date, DateTime(2026, 3, 25));
    });

    test('prefix separated from the date by a line break still matches', () {
      final result = parser.parse('EXP\n25/03/2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });
  });

  group('two-digit year century resolution', () {
    test('yy resolves to 20yy for a near-future year', () {
      final result = parser.parse('01/01/26', now: now);
      expect(result?.date.year, 2026);
    });

    test('yy resolves to 20yy at the boundary of the future window', () {
      // now = 2026-08-13, max future window is 15 years -> 2041. yy=41 is
      // exactly at the edge and should resolve to 2041, not 1941.
      final result = parser.parse('01/01/41', now: now);
      expect(result?.date.year, 2041);
    });

    test('a year already in the past few years still resolves within the '
        'current century', () {
      // now = 2026-08-13; 01/09/24 (1 Sep 2024) is within the plausibility
      // window (-2 years) so it is not discarded, unlike a January date that
      // would fall outside it.
      final result = parser.parse('01/09/24', now: now);
      expect(result?.date.year, 2024);
    });
  });

  group('lot numbers are not read as dates', () {
    test('a lot number line yields no date candidate', () {
      final result = parser.parse('L2450123456', now: now);
      expect(result, isNull);
    });

    test('a lot number alongside a real date only yields the real date', () {
      final result = parser.parse('L2450123456 EXP 25/03/2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });
  });

  group('multiple dates', () {
    test('a prefixed expiry date wins over an unprefixed production date', () {
      final result = parser.parse('01/01/2026\nEXP 25/03/2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });

    test('when several candidates share prefix status, the furthest in the '
        'future wins', () {
      final result = parser.parse('01/01/2026 25/03/2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });

    test('production date before an EXP-prefixed date is not chosen even '
        'though the EXP date happens to come first in the text', () {
      final result = parser.parse('EXP 25/03/2026 PROD 01/01/2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });
  });

  group('implausible dates are discarded', () {
    test('a date far in the past (OCR misread) is discarded', () {
      final result = parser.parse('25/03/1990', now: now);
      expect(result, isNull);
    });

    test('a date far in the future is discarded', () {
      final result = parser.parse('25/03/2099', now: now);
      expect(result, isNull);
    });

    test('an implausible candidate does not suppress a plausible one found '
        'alongside it', () {
      final result = parser.parse('25/03/1990 EXP 25/03/2026', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });
  });

  group('noisy OCR text', () {
    test('O/Q are folded to 0 within a numeric run', () {
      // "O5/2O26" ~ "05/2026" after an OCR misread of 0 as O.
      final result = parser.parse('O5/2O26', now: now);
      expect(result?.date, DateTime(2026, 5, 31));
    });

    test('I/l are folded to 1 within a numeric run', () {
      final result = parser.parse('25/03/2O26', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });

    test('spelled-out month names are not corrupted by the OCR-confusion '
        'fold', () {
      final result = parser.parse('25 OTT 2026', now: now);
      expect(result?.date, DateTime(2026, 10, 25));
    });

    test('multiple lines and extra whitespace do not break matching', () {
      final result = parser.parse('\n\n  EXP   25/03/2026  \n\n', now: now);
      expect(result?.date, DateTime(2026, 3, 25));
    });
  });

  group('no date found', () {
    test('empty text yields null', () {
      expect(parser.parse('', now: now), isNull);
    });

    test('text with no date-like content yields null', () {
      expect(
        parser.parse('Ingredients: milk, sugar, cocoa.', now: now),
        isNull,
      );
    });

    test('never throws on garbage input', () {
      expect(() => parser.parse('////....----', now: now), returnsNormally);
      expect(parser.parse('////....----', now: now), isNull);
    });
  });
}
