import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/shared/date/manual_date_parser.dart';

void main() {
  const parser = ManualDateParser();
  // Pinned so the plausibility window (-2y / +15y => 2024..2041) is
  // deterministic; every "plausible" date below sits inside it.
  final now = DateTime(2026, 8, 16);

  group('the three canonical 8-digit orderings all resolve to 17 Jan 2028', () {
    test('MMDDYYYY (US) 01172028', () {
      final result = parser.parse('01172028', now: now);
      expect(result.date, DateTime(2028, 1, 17));
    });

    test('DDMMYYYY (EU) 17012028', () {
      final result = parser.parse('17012028', now: now);
      expect(result.date, DateTime(2028, 1, 17));
    });

    test('YYYYMMDD (ISO) 20280117', () {
      final result = parser.parse('20280117', now: now);
      expect(result.date, DateTime(2028, 1, 17));
    });

    test('all three agree with each other', () {
      final dates = ['01172028', '17012028', '20280117']
          .map((s) => parser.parse(s, now: now).date)
          .toSet();
      expect(dates, {DateTime(2028, 1, 17)});
    });
  });

  group('layout precedence', () {
    test('genuinely ambiguous input prefers day-first, like ExpiryDateParser', () {
      // 01022030 is valid as DDMMYYYY (1 Feb 2030) and as MMDDYYYY
      // (2 Jan 2030). Day-first wins, matching the OCR parser's convention
      // for 03/04/2026.
      final result = parser.parse('01022030', now: now);
      expect(result.date, DateTime(2030, 2, 1));
    });

    test('falls back to month-first when the day-first reading is invalid', () {
      // 12312030: DDMMYYYY -> month=31, invalid; MMDDYYYY -> 31 Dec 2030.
      final result = parser.parse('12312030', now: now);
      expect(result.date, DateTime(2030, 12, 31));
    });

    test('ISO wins over a trailing-year reading when the leading 4 are a '
        'plausible year', () {
      // 20281231: leading 2028 is plausible -> 31 Dec 2028. Note the
      // trailing-year readings would fail anyway (month 12/31 vs year 1231).
      final result = parser.parse('20281231', now: now);
      expect(result.date, DateTime(2028, 12, 31));
    });

    test('a leading run that is not a plausible year does not select ISO', () {
      // 01020304: ISO would give year 0102 (implausible), so it is skipped;
      // the trailing-year readings give year 0304, also implausible.
      final result = parser.parse('01020304', now: now);
      expect(result.isSuccess, isFalse);
      expect(result.error, ManualDateError.invalidDate);
    });
  });

  group('rejects typos rather than guessing', () {
    test('month 13 in both trailing-year layouts', () {
      // 13132030: day=13/month=13 invalid; month=13/day=13 invalid.
      final result = parser.parse('13132030', now: now);
      expect(result.isSuccess, isFalse);
      expect(result.error, ManualDateError.invalidDate);
    });

    test('day 32', () {
      final result = parser.parse('32012030', now: now);
      expect(result.isSuccess, isFalse);
      expect(result.error, ManualDateError.invalidDate);
    });

    test('31 February is rejected, not rolled over to March', () {
      final result = parser.parse('31022030', now: now);
      expect(result.isSuccess, isFalse);
      expect(result.error, ManualDateError.invalidDate);
    });

    test('29 February in a non-leap year is rejected', () {
      final result = parser.parse('29022030', now: now);
      expect(result.isSuccess, isFalse);
    });

    test('29 February in a leap year is accepted', () {
      final result = parser.parse('29022028', now: now);
      expect(result.date, DateTime(2028, 2, 29));
    });

    test('zero day and zero month are rejected', () {
      expect(parser.parse('00012030', now: now).isSuccess, isFalse);
      expect(parser.parse('01002030', now: now).isSuccess, isFalse);
    });
  });

  group('plausibility window mirrors ExpiryDateParser (-2y / +15y)', () {
    test('a mistyped far-future year is rejected', () {
      final result = parser.parse('17012820', now: now);
      expect(result.isSuccess, isFalse);
      expect(result.error, ManualDateError.invalidDate);
    });

    test('a date just inside the future edge is accepted', () {
      final result = parser.parse('01012041', now: now);
      expect(result.date, DateTime(2041, 1, 1));
    });

    test('a date beyond the future edge is rejected', () {
      final result = parser.parse('01012042', now: now);
      expect(result.isSuccess, isFalse);
    });

    test('a date just inside the past edge is accepted', () {
      final result = parser.parse('01092024', now: now);
      expect(result.date, DateTime(2024, 9, 1));
    });

    test('a date well before the past edge is rejected', () {
      final result = parser.parse('01011999', now: now);
      expect(result.isSuccess, isFalse);
    });
  });

  group('separators are tolerated and stripped', () {
    test('slashes', () {
      expect(parser.parse('17/01/2028', now: now).date, DateTime(2028, 1, 17));
    });

    test('dashes and dots', () {
      expect(parser.parse('17-01-2028', now: now).date, DateTime(2028, 1, 17));
      expect(parser.parse('17.01.2028', now: now).date, DateTime(2028, 1, 17));
    });

    test('ISO with dashes', () {
      expect(parser.parse('2028-01-17', now: now).date, DateTime(2028, 1, 17));
    });

    test('surrounding whitespace', () {
      expect(parser.parse('  17012028 ', now: now).date, DateTime(2028, 1, 17));
    });
  });

  group('input shape errors', () {
    test('empty input', () {
      expect(parser.parse('', now: now).error, ManualDateError.empty);
    });

    test('separators only', () {
      expect(parser.parse('//--', now: now).error, ManualDateError.empty);
    });

    test('letters only', () {
      expect(parser.parse('abc', now: now).error, ManualDateError.empty);
    });

    test('6 digits (2-digit-year form) is deliberately unsupported', () {
      expect(parser.parse('170128', now: now).error,
          ManualDateError.wrongLength);
    });

    test('7 and 9 digits', () {
      expect(parser.parse('1701202', now: now).error,
          ManualDateError.wrongLength);
      expect(parser.parse('170120288', now: now).error,
          ManualDateError.wrongLength);
    });
  });

  group('result invariants', () {
    test('success carries a date and no error', () {
      final result = parser.parse('17012028', now: now);
      expect(result.isSuccess, isTrue);
      expect(result.date, isNotNull);
      expect(result.error, isNull);
    });

    test('failure carries an error and no date', () {
      final result = parser.parse('99999999', now: now);
      expect(result.isSuccess, isFalse);
      expect(result.date, isNull);
      expect(result.error, isNotNull);
    });

    test('never throws on adversarial input', () {
      for (final input in [
        '',
        ' ',
        '00000000',
        '99999999',
        '////////',
        '0000000000',
        '12345678',
      ]) {
        expect(() => parser.parse(input, now: now), returnsNormally,
            reason: 'input: "$input"');
      }
    });

    test('equality and hashCode', () {
      expect(
        parser.parse('17012028', now: now),
        parser.parse('2028-01-17', now: now),
      );
      expect(
        parser.parse('17012028', now: now).hashCode,
        parser.parse('17012028', now: now).hashCode,
      );
    });
  });
}
