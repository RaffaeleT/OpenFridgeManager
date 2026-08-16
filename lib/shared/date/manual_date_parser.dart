/// Why a manually-typed date string was rejected.
///
/// The UI maps these to a localized message under the text field; they are
/// deliberately coarse (the user does not need to know *which* of the three
/// layouts was tried), but distinguishing "wrong shape" from "shape is right
/// but the date does not exist / is not plausible" is what makes the error
/// text actionable.
enum ManualDateError {
  /// The input contained no digits at all (or only separators).
  empty,

  /// The digit count is not one this parser understands (only 8 digits, i.e.
  /// day + month + 4-digit year, are supported — see [ManualDateParser]).
  wrongLength,

  /// The digits form no valid calendar date under any supported layout
  /// (e.g. month 13, day 32, 31 February), or the only readings that would be
  /// valid fall outside the plausibility window.
  invalidDate,
}

/// The outcome of parsing a manually-typed date: either a [date] or an
/// [error], never both and never neither.
class ManualDateResult {
  /// A successful parse.
  const ManualDateResult.success(DateTime this.date) : error = null;

  /// A failed parse, carrying the reason.
  const ManualDateResult.failure(ManualDateError this.error) : date = null;

  /// The parsed date, or `null` when parsing failed.
  final DateTime? date;

  /// Why parsing failed, or `null` when it succeeded.
  final ManualDateError? error;

  /// Whether a date was resolved.
  bool get isSuccess => date != null;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ManualDateResult && other.date == date && other.error == error);

  @override
  int get hashCode => Object.hash(date, error);

  @override
  String toString() =>
      isSuccess ? 'ManualDateResult.success($date)' : 'ManualDateResult.failure($error)';
}

/// Parses a date the user typed by hand, primarily as a bare run of 8 digits
/// with no separators (e.g. `17012028`).
///
/// A pure function with no dependency on Flutter, locale data or persistence:
/// it takes a [String] and returns a [ManualDateResult]. It never throws.
///
/// # Why this is not part of `ExpiryDateParser`
/// [ExpiryDateParser] scans **free-form OCR text** for date-shaped substrings
/// among arbitrary noise, and can afford to be liberal: a wrong guess merely
/// prefills a field the user then reviews. This parser reads a **structured
/// field the user typed on purpose**: the whole input is the date, there is no
/// surrounding text to search, and silently accepting a misread of a typo is
/// worse than rejecting it. The two therefore have opposite failure modes and
/// are kept as separate types; the conventions they *do* share (day-first
/// preference, plausibility window) are mirrored here deliberately and
/// documented below, not inherited.
///
/// # Accepted input
/// - **8 digits, no separators** — the ask. Three layouts are recognized:
///   `MMDDYYYY` (US), `DDMMYYYY` (EU, day-first) and `YYYYMMDD` (ISO).
/// - The same 8 digits **with** separators (`/`, `-`, `.`, spaces) are also
///   accepted and treated identically: separators are stripped before
///   parsing. Digits-only is the explicit requirement, but a user typing
///   `17/01/2028` out of habit must not be punished for it, and stripping is
///   strictly simpler than maintaining a second separated-format path.
/// - Any other digit count is rejected ([ManualDateError.wrongLength]).
///   Notably, **6-digit forms are not supported**: neither `ddMMyy`
///   (2-digit-year, which would need century resolution *and* would collide
///   with `yyMMdd`) nor an unseparated `MMyyyy` month-only form. Requiring a
///   full 4-digit year is what keeps the layout detection below decidable, so
///   this is a deliberate exclusion, not an oversight.
///
/// # Layout disambiguation
/// Applied in order; the first layout that yields a valid, plausible calendar
/// date wins:
/// 1. **ISO `YYYYMMDD`**, but only when the leading 4 digits are a plausible
///    year (within the window below). This is checked first because it is the
///    only layout whose year is *not* in the trailing position: without the
///    leading-year plausibility guard, `20280117` would also be read by
///    layout 3 as month=20 (invalid) and by layout 2 as day=20/month=28
///    (invalid), so ISO would win anyway — the guard exists to make the
///    precedence explicit rather than accidental, and to stop a nonsense
///    string like `01020304` from being read as year 0102.
/// 2. **EU `DDMMYYYY`** (day-first), matching [ExpiryDateParser]'s documented
///    convention for this app's predominantly European packaging.
/// 3. **US `MMDDYYYY`**, reached only when the day-first reading is invalid.
///
/// ## Is validity alone enough?
/// For the three canonical examples it is, and each resolves to 17 Jan 2028:
/// - `01172028`: DDMMYYYY -> month=17, invalid; MMDDYYYY -> 17 Jan 2028. Only
///   one valid reading.
/// - `17012028`: DDMMYYYY -> 17 Jan 2028. First valid reading.
/// - `20280117`: leading `2028` is a plausible year -> ISO -> 17 Jan 2028.
///
/// But validity alone is **not** enough in general: `01022030` is valid as
/// both DDMMYYYY (1 Feb 2030) and MMDDYYYY (2 Jan 2030). Whenever both the
/// day and the month field are <= 12 the string is genuinely ambiguous and no
/// amount of validation resolves it — hence the fixed precedence above, with
/// day-first winning, exactly as [ExpiryDateParser] resolves `03/04/2026`.
///
/// # Plausibility window
/// A resolved date must fall within [-_maxPastYears, +_maxFutureYears] of
/// [now], the same window (-2y / +15y) [ExpiryDateParser] uses to discard
/// implausible OCR misreads. Here it serves two purposes: it is what makes
/// the ISO leading-year test meaningful, and it catches a mistyped year
/// (`17012820`) that would otherwise produce a structurally valid but absurd
/// date. A date rejected by the window reports
/// [ManualDateError.invalidDate], since from the user's point of view "the
/// year 2820 is not a date I meant" and "31 February is not a date" are the
/// same class of mistake.
///
/// Note this window is **narrower than the range some callers' calendar
/// pickers allow** (the detail page's `showDatePicker` spans -5y/+20y). That
/// asymmetry is intentional: picking 2046 on a calendar is a deliberate act,
/// typing `17012846` is far more likely a slip. Callers that need the wider
/// range still have the calendar path.
class ManualDateParser {
  /// Creates a parser. Stateless; `const`-constructible so callers can hold a
  /// shared instance without ceremony.
  const ManualDateParser();

  static const int _maxFutureYears = 15;
  static const int _maxPastYears = 2;

  static final RegExp _nonDigits = RegExp(r'[^0-9]');

  /// Parses [input] into a date, or reports why it could not.
  ///
  /// [now] defaults to [DateTime.now] and exists so tests can pin the
  /// plausibility window deterministically. Never throws.
  ManualDateResult parse(String input, {DateTime? now}) {
    final effectiveNow = now ?? DateTime.now();
    final digits = input.replaceAll(_nonDigits, '');

    if (digits.isEmpty) {
      return const ManualDateResult.failure(ManualDateError.empty);
    }
    if (digits.length != 8) {
      return const ManualDateResult.failure(ManualDateError.wrongLength);
    }

    final first2 = int.parse(digits.substring(0, 2));
    final second2 = int.parse(digits.substring(2, 4));
    final first4 = int.parse(digits.substring(0, 4));
    final last4 = int.parse(digits.substring(4, 8));

    // 1. ISO YYYYMMDD, guarded by a plausible leading year (see doc comment).
    if (_isPlausibleYear(first4, effectiveNow)) {
      final iso = _build(
        year: first4,
        month: int.parse(digits.substring(4, 6)),
        day: int.parse(digits.substring(6, 8)),
        now: effectiveNow,
      );
      if (iso != null) {
        return ManualDateResult.success(iso);
      }
    }

    // 2. EU DDMMYYYY (day-first preferred), then 3. US MMDDYYYY.
    final eu = _build(
      year: last4,
      month: second2,
      day: first2,
      now: effectiveNow,
    );
    if (eu != null) {
      return ManualDateResult.success(eu);
    }

    final us = _build(
      year: last4,
      month: first2,
      day: second2,
      now: effectiveNow,
    );
    if (us != null) {
      return ManualDateResult.success(us);
    }

    return const ManualDateResult.failure(ManualDateError.invalidDate);
  }

  /// Whether [year] could be the year of an expiry date typed today.
  ///
  /// Deliberately the same window as [_isPlausible] but applied to the year
  /// alone, so the ISO branch can be selected before a day/month is known.
  bool _isPlausibleYear(int year, DateTime now) =>
      year >= now.year - _maxPastYears && year <= now.year + _maxFutureYears;

  /// Builds a date from the three fields, or `null` if they do not form a
  /// real, plausible calendar date.
  DateTime? _build({
    required int year,
    required int month,
    required int day,
    required DateTime now,
  }) {
    if (month < 1 || month > 12 || day < 1 || day > 31) {
      return null;
    }
    final date = DateTime(year, month, day);
    // DateTime silently rolls over impossible days (31 Feb -> 2/3 Mar);
    // reject instead of accepting a date the user never typed.
    if (date.year != year || date.month != month || date.day != day) {
      return null;
    }
    if (!_isPlausible(date, now)) {
      return null;
    }
    return date;
  }

  bool _isPlausible(DateTime date, DateTime now) {
    final earliest = DateTime(now.year - _maxPastYears, now.month, now.day);
    final latest = DateTime(now.year + _maxFutureYears, now.month, now.day);
    return !date.isBefore(earliest) && !date.isAfter(latest);
  }
}
