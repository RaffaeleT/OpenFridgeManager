/// How precisely an [ExpiryDateMatch] pins down a date.
///
/// OCR text on packaging sometimes carries a full day (`dd/MM/yyyy`) and
/// sometimes only a month (`MM/yyyy`); callers (the expiry-date scan flow)
/// use this to decide whether to show the resolved date as-is or hint that it
/// was rounded to the end of the month.
enum ExpiryDateGranularity {
  /// The day, month and year were all found in the text.
  day,

  /// Only a month and year were found; [ExpiryDateMatch.date] is the last day
  /// of that month (see [ExpiryDateParser] doc comment for the rationale).
  month,
}

/// A date recognized in OCR text, together with how it was derived.
class ExpiryDateMatch {
  /// Creates a match.
  const ExpiryDateMatch({required this.date, required this.granularity});

  /// The resolved calendar date.
  final DateTime date;

  /// Whether [date] came from an exact day or was inferred from a
  /// month/year-only mention.
  final ExpiryDateGranularity granularity;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ExpiryDateMatch &&
          other.date == date &&
          other.granularity == granularity);

  @override
  int get hashCode => Object.hash(date, granularity);

  @override
  String toString() => 'ExpiryDateMatch($date, $granularity)';
}

/// Extracts an expiry date from free-form OCR text.
///
/// A pure function with no dependency on OCR, camera or persistence: it takes
/// a [String] (as produced by [TextRecognitionService.recognizeText]) and
/// returns the best candidate expiry date, or `null` if none is found. It
/// never throws: malformed/unrecognizable input simply yields `null`.
///
/// # Supported formats
/// - `dd/MM/yyyy`, `dd-MM-yyyy`, `dd.MM.yyyy` (and the 2-digit-year variants
///   `dd/MM/yy` etc.)
/// - `MM/yyyy`, `MM-yyyy`, `MM.yyyy` (and `MM/yy`) — no day, see below.
/// - `d MMM yyyy` / `d MMMM yyyy` with the month spelled out in English or
///   Italian, abbreviated (`JAN`, `GEN`, `MAR`, `MAG`/`MAY`, `OTT`/`OCT`,
///   `DIC`/`DEC`, ...) or in full (`JANUARY`, `GENNAIO`, ...), case
///   insensitive.
/// - Any of the above preceded by a recognized prefix (`EXP`, `EXP.`,
///   `BEST BEFORE`, `BBD`, `TMC`, `SCAD`, `SCAD.`,
///   `DA CONSUMARSI PREFERIBILMENTE ENTRO`); prefixed dates are preferred
///   over unprefixed ones when multiple candidates are found (see below).
///
/// # Design decisions (documented here since they are otherwise invisible)
///
/// ## dd/MM vs MM/dd
/// This app targets EN/IT users buying predominantly European-labelled
/// packaging, where day-first (`dd/MM`) is the near-universal convention
/// (unlike `MM/dd`, common in the US). Rule applied, in order:
/// 1. If the first numeric field is > 12, it cannot be a month: it is the
///    day, and the second field is the month (this resolves unambiguous
///    cases like `25/03/2026` regardless of convention).
/// 2. If the second field is > 12 (and the first is <= 12), the first field
///    is the month and the second the day (i.e. this catches `MM/dd` from a
///    non-European source, e.g. `03/25/2026`).
/// 3. If both fields are <= 12 (genuinely ambiguous, e.g. `03/04/2026`), this
///    parser assumes **day-first** (`dd/MM`), consistent with the European
///    packaging this app is primarily aimed at.
///
/// ## Two-digit year (century resolution)
/// A 2-digit year `yy` is resolled against the current year using a sliding
/// window: `yy` becomes `20yy` if that year is no more than
/// [_maxFutureYears] years in the future of [now], otherwise `19yy`. In
/// practice, since expiry dates are never decades in the future, this always
/// resolves `yy` to the 2000s for any date this parser is ever likely to see
/// (e.g. today in 2026, `25` -> 2025, `99` -> 2099 [within the +40y window],
/// but such a distant date would in any case be discarded as implausible; see
/// below). The window is centered on `now` (defaults to [DateTime.now]) so
/// tests can pin it deterministically.
///
/// ## `MM/yyyy` (no day)
/// A month/year with no day resolves to the **last day of that month**: a
/// product marked "05/2026" is treated as if it expires on 31 May 2026. This
/// is the conservative choice (this is the last day it should still be
/// considered within date, matching how "best before end of" labels are
/// meant to be read) and is reported explicitly via
/// [ExpiryDateMatch.granularity] so a caller can show "end of May 2026"
/// instead of a specific day if it wants to.
///
/// ## Lot numbers are not dates
/// A line starting with a lone `L` followed by a long digit/letter run (a lot
/// number, e.g. `L2450123456`) is not treated as a date candidate: lot codes
/// have no separators recognized by the date patterns above, so they are
/// naturally excluded rather than requiring special-case skipping. The `L`
/// prefix itself is not in the recognized prefix list for this reason.
///
/// ## Multiple dates in the text
/// A package can carry both a production date and an expiry date. When more
/// than one candidate date is found:
/// 1. A date immediately preceded by a recognized expiry prefix (`EXP`,
///    `BBD`, `SCAD`, ...) always wins over one with no recognized prefix.
/// 2. If several candidates are (or are not) prefixed, the one **furthest in
///    the future** wins, since a production date is always earlier than the
///    corresponding expiry date.
///
/// ## Implausible dates are discarded
/// A candidate date is discarded (not returned, and not counted as a
/// candidate for the "multiple dates" rule above) if it falls outside
/// [-_maxPastYears, +_maxFutureYears] years of [now]: this filters out OCR
/// misreads (e.g. a smudged `2026` read as `2006`) without hard-coding a
/// single "reasonable" date.
///
/// ## Noisy OCR text
/// Recognized text is normalized before matching: `O`/`o` and `Q` are folded
/// to `0` and `I`/`l` to `1` **only when they appear inside an otherwise
/// numeric run** (so words like "OTT" or "MAGGIO" are untouched), multiple
/// whitespace/newlines are collapsed, and matching is case-insensitive.
class ExpiryDateParser {
  const ExpiryDateParser();

  static const int _maxFutureYears = 15;
  static const int _maxPastYears = 2;

  static final Map<String, int> _months = {
    // English, abbreviated.
    'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6,
    'jul': 7, 'aug': 8, 'sep': 9, 'sept': 9, 'oct': 10, 'nov': 11, 'dec': 12,
    // English, full.
    'january': 1, 'february': 2, 'march': 3, 'april': 4, 'june': 6,
    'july': 7, 'august': 8, 'september': 9, 'october': 10,
    'november': 11, 'december': 12,
    // Italian, abbreviated.
    'gen': 1, 'mag': 5, 'giu': 6, 'lug': 7, 'ago': 8, 'set': 9,
    'ott': 10, 'dic': 12,
    // Italian, full ('marzo'/'aprile' share prefixes already covered above,
    // but the full forms differ from the English ones so are listed too).
    'gennaio': 1, 'febbraio': 2, 'marzo': 3, 'aprile': 4, 'maggio': 5,
    'giugno': 6, 'luglio': 7, 'agosto': 8, 'settembre': 9, 'ottobre': 10,
    'novembre': 11, 'dicembre': 12,
  };

  static final RegExp _prefixPattern = RegExp(
    r'(?:EXP\.?|BEST\s+BEFORE|BBD|TMC|SCAD\.?|'
    r'DA\s+CONSUMARSI\s+PREFERIBILMENTE\s+ENTRO)\s*:?\s*$',
    caseSensitive: false,
  );

  // dd/MM/yyyy or dd/MM/yy, separators '/', '-', '.'.
  static final RegExp _numericDayPattern = RegExp(
    r'\b(\d{1,2})[\/\-.](\d{1,2})[\/\-.](\d{2}|\d{4})\b',
  );

  // MM/yyyy or MM/yy (no day), same separators.
  static final RegExp _numericMonthYearPattern = RegExp(
    r'\b(\d{1,2})[\/\-.](\d{2}|\d{4})\b',
  );

  // d Month yyyy (month spelled out), optionally no day ("Month yyyy").
  static final RegExp _wordMonthPattern = RegExp(
    r'\b(?:(\d{1,2})\s+)?([A-Za-z]{3,})\.?\s+(\d{2}|\d{4})\b',
  );

  /// Attempts to find the expiry date in [text]. Returns `null` if no
  /// plausible date is found. Never throws.
  ///
  /// [now] defaults to [DateTime.now] and is only exposed for deterministic
  /// testing of the century-resolution and plausibility-window rules.
  ExpiryDateMatch? parse(String text, {DateTime? now}) {
    final effectiveNow = now ?? DateTime.now();
    final normalized = _normalize(text);

    final candidates = <_Candidate>[
      ..._matchNumericDay(normalized, effectiveNow),
      ..._matchWordMonth(normalized, effectiveNow),
      ..._matchNumericMonthYear(normalized, effectiveNow),
    ];

    final plausible = candidates
        .where((c) => _isPlausible(c.match.date, effectiveNow))
        .toList();
    if (plausible.isEmpty) {
      return null;
    }

    final prefixed = plausible.where((c) => c.hasPrefix).toList();
    final pool = prefixed.isNotEmpty ? prefixed : plausible;
    pool.sort((a, b) => b.match.date.compareTo(a.match.date));
    return pool.first.match;
  }

  String _normalize(String text) {
    // Collapse whitespace/newlines so prefixes separated from the date by a
    // line break (a common OCR artifact) still match.
    var result = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    // Fold common OCR confusions, but only within runs that are otherwise
    // digits, so we do not corrupt spelled-out month names (e.g. "OTT",
    // "MAGGIO"). We look for tokens made of digits and confusable letters
    // together, and only then replace letters with digits inside them.
    result = result.replaceAllMapped(
      RegExp(r'\b[0-9OoQIl]{2,}\b'),
      (m) => m
          .group(0)!
          .replaceAll(RegExp('[OoQ]'), '0')
          .replaceAll(RegExp('[Il]'), '1'),
    );
    return result;
  }

  bool _isPlausible(DateTime date, DateTime now) {
    final earliest = DateTime(now.year - _maxPastYears, now.month, now.day);
    final latest = DateTime(now.year + _maxFutureYears, now.month, now.day);
    return !date.isBefore(earliest) && !date.isAfter(latest);
  }

  bool _hasPrefixBefore(String text, int matchStart) {
    final before = text.substring(0, matchStart);
    return _prefixPattern.hasMatch(before);
  }

  int _resolveYear(String yearToken, DateTime now) {
    if (yearToken.length == 4) {
      return int.parse(yearToken);
    }
    final twoDigit = int.parse(yearToken);
    final currentCentury = (now.year ~/ 100) * 100;
    final candidateThisCentury = currentCentury + twoDigit;
    final candidateNextCentury = currentCentury + 100 + twoDigit;
    // Prefer the interpretation closer to `now`, capped by how far into the
    // future an expiry date can plausibly be (see class doc comment): if the
    // "this century" reading is further in the past than makes sense while
    // the "next century" one lands within the future window, use the latter.
    // In every realistic case (this app's lifetime) `candidateThisCentury`
    // wins.
    if (candidateThisCentury < now.year - _maxPastYears &&
        candidateNextCentury <= now.year + _maxFutureYears) {
      return candidateNextCentury;
    }
    return candidateThisCentury;
  }

  DateTime _lastDayOfMonth(int year, int month) => DateTime(year, month + 1, 0);

  Iterable<_Candidate> _matchNumericDay(String text, DateTime now) sync* {
    for (final m in _numericDayPattern.allMatches(text)) {
      final a = int.parse(m.group(1)!);
      final b = int.parse(m.group(2)!);
      final yearToken = m.group(3)!;

      int day;
      int month;
      if (a > 12 && b <= 12) {
        day = a;
        month = b;
      } else if (b > 12 && a <= 12) {
        month = a;
        day = b;
      } else if (a <= 12 && b <= 12) {
        // Ambiguous: default to day-first (see class doc comment).
        day = a;
        month = b;
      } else {
        // Both > 12: not a valid day/month pair, skip.
        continue;
      }
      if (day < 1 || day > 31 || month < 1 || month > 12) {
        continue;
      }
      final year = _resolveYear(yearToken, now);
      final date = _safeDate(year, month, day);
      if (date == null) {
        continue;
      }
      yield _Candidate(
        match: ExpiryDateMatch(
          date: date,
          granularity: ExpiryDateGranularity.day,
        ),
        hasPrefix: _hasPrefixBefore(text, m.start),
      );
    }
  }

  Iterable<_Candidate> _matchNumericMonthYear(String text, DateTime now) sync* {
    for (final m in _numericMonthYearPattern.allMatches(text)) {
      // Skip matches that are really the tail of a dd/MM/yyyy match (already
      // handled above): if the two chars right before this match's first
      // group are a separator preceded by a digit run, it is a day/month.
      final start = m.start;
      final precedingChar = start > 0 ? text[start - 1] : '';
      if (precedingChar == '/' ||
          precedingChar == '-' ||
          precedingChar == '.') {
        continue;
      }
      final month = int.parse(m.group(1)!);
      if (month < 1 || month > 12) {
        continue;
      }
      final yearToken = m.group(2)!;
      final year = _resolveYear(yearToken, now);
      final date = _lastDayOfMonth(year, month);
      yield _Candidate(
        match: ExpiryDateMatch(
          date: date,
          granularity: ExpiryDateGranularity.month,
        ),
        hasPrefix: _hasPrefixBefore(text, m.start),
      );
    }
  }

  Iterable<_Candidate> _matchWordMonth(String text, DateTime now) sync* {
    for (final m in _wordMonthPattern.allMatches(text)) {
      final monthToken = m.group(2)!.toLowerCase();
      final month = _months[monthToken];
      if (month == null) {
        continue;
      }
      final yearToken = m.group(3)!;
      final year = _resolveYear(yearToken, now);
      final dayToken = m.group(1);
      final DateTime date;
      final ExpiryDateGranularity granularity;
      if (dayToken != null) {
        final day = int.parse(dayToken);
        if (day < 1 || day > 31) {
          continue;
        }
        final safe = _safeDate(year, month, day);
        if (safe == null) {
          continue;
        }
        date = safe;
        granularity = ExpiryDateGranularity.day;
      } else {
        date = _lastDayOfMonth(year, month);
        granularity = ExpiryDateGranularity.month;
      }
      yield _Candidate(
        match: ExpiryDateMatch(date: date, granularity: granularity),
        hasPrefix: _hasPrefixBefore(text, m.start),
      );
    }
  }

  DateTime? _safeDate(int year, int month, int day) {
    final date = DateTime(year, month, day);
    // DateTime normalizes overflowing days (e.g. 31 Feb -> 2/3 Mar); reject
    // rather than silently accept a rolled-over date.
    if (date.year != year || date.month != month || date.day != day) {
      return null;
    }
    return date;
  }
}

class _Candidate {
  const _Candidate({required this.match, required this.hasPrefix});

  final ExpiryDateMatch match;
  final bool hasPrefix;
}
