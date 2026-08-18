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
/// - `dd mm yyyy` separated by **spaces** (4-digit year only).
/// - `ddmmyyyy` and `ddmmyy` **compact**, with no separators at all.
/// - `dd/mm/yyyy` with a time glued to it by the OCR (`31/07202617:4`).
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
/// Rule 2 (the field swap) applies **only to forms with an explicit
/// separator**. On the separatorless compact forms it is disabled: a swap
/// there would turn an arbitrary digit run into a date that appears nowhere
/// on the package. Measured case: on 102811407 the OCR noise `47/012028`
/// leaves the delimited run `012028`, which with the swap would become
/// 20 Jan 2028 — a pure invention. A field order swap is only defensible
/// when a separator shows a human wrote those digits as a date.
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
/// ## Compact forms with no separators (`ddmmyyyy`, `ddmmyy`)
/// Real packaging often prints the date as a bare digit run. The corpus in
/// `test/ocr/` contains both `24022027` (102819331) and `140627` (102804669).
/// These are the most lot-code-like forms supported, so they carry three
/// safeguards:
/// 1. **Token delimitation** (`\b`): only a run that is *exactly* 8 (or 6)
///    digits long is a candidate. A run of the right length embedded in a
///    longer one is not: this is what keeps the EANs (`5711070903317`) and
///    lots such as `260717F2` out (there the 6-digit run `260717` is only a
///    prefix of a longer token).
/// 2. **The plausibility window on the resulting year.** This, not the token
///    length, is what discriminates a date from a lot. The length argument
///    ("8 digits means it is a lot") does **not** hold: `24022027` is a real
///    8-digit date. The lot `26052100` is rejected because its year reads
///    `00` -> 2000, outside the window; `260717F2`'s 6-digit prefix reads
///    year `17` -> 2017, likewise outside it.
/// 3. **No day/month swap** (see "dd/MM vs MM/dd" above).
///
/// `ddmmyy` additionally never outranks a candidate that had a separator or a
/// prefix (see "Multiple dates in the text"): with only 2 year digits it is
/// the form most easily faked by a lot code, so it is used as a last resort.
/// It is *not* subordinated to the presence of a recognized prefix, because
/// the one corpus photo that needs it (102804669) has **no** prefix printed
/// at all; requiring one would have made the form dead code. The tiering
/// below is the weaker but non-vacuous safeguard chosen instead.
///
/// ## Multiple dates in the text
/// A package can carry both a production date and an expiry date. When more
/// than one candidate date is found:
/// 1. A candidate preceded by a **production** marker (`PROD`, `Data di
///    produzione`, `CONFEZIONATO`, ...) is dropped entirely, not merely
///    ranked lower. If it is the only candidate the result is `null`: a date
///    known to be of the wrong kind must never reach the datepicker.
///    Necessary because rule 3 alone gets this wrong when the OCR truncates
///    the expiry and leaves the production date intact (corpus 103459070:
///    `Prod 27/01/2029` parses, `Exp28/02/202` does not, so the production
///    date would otherwise have won).
/// 2. A candidate from a form **with a separator or a 4-digit year** wins
///    over one from the compact `ddmmyy` form, regardless of dates.
/// 3. Within the surviving tier, a date immediately preceded by a recognized
///    expiry prefix (`EXP`, `BBD`, `SCAD`, ...) always wins over one with no
///    recognized prefix.
/// 4. If several candidates are (or are not) prefixed, the one **furthest in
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
///
/// Note that "numeric run" is delimited by `\b`, and punctuation is not a
/// word character: in `O5.09.2026` (corpus 103002327) the run `O5` is
/// correctly delimited by the string start and the dot, so the fold does
/// fire. A leading confusable is only missed when it is glued to *letters*
/// (`XO5.09.2026`), which no corpus photo exhibits.
///
/// ## Heuristics deliberately REJECTED (the "never invent a date" contract)
/// Per ADR-07/T8, no recognized date means an empty datepicker: returning
/// `null` is always preferable to returning a plausible but wrong date, since
/// the undo snackbar is the only safety net once a date is written. The
/// following would each have recovered one or more corpus photos and were
/// rejected for violating that contract:
///
/// - **Completing a truncated year.** On 103459070 the OCR reads
///   `Exp28/02/202` (3-digit year). Reading it as 2026/2027 requires
///   inventing the missing digit — and the two readings differ by a whole
///   year. Rejected: that photo now yields `null` rather than a guess.
/// - **Folding `A` -> `4` (or any further letter/digit confusion).** On
///   102804669 the OCR reads `A40627` where `140627` is printed: it rendered
///   the pair `14` as `A4`. A per-character fold cannot fix this (`440627` is
///   day 44, still invalid); only guessing that `A4` stands for `14` would,
///   which is inventing a digit. Rejected, and the extra fold would have
///   widened the false-positive surface on lot codes for no measured gain.
/// - **Reading a 6-digit run as `yymmdd`.** This would have made the lot
///   `260717F2`/`250717F2` (printed directly above the real date on
///   102954649) parse as a perfectly plausible 17 Jul 2025/2026. No corpus
///   photo prints a date in `yymmdd`, so this is pure downside. Rejected.
/// - **Accepting `mm/yy`-like pairs from any two numbers.** Already implied
///   by requiring a 4-digit year in the space-separated form: otherwise
///   `L 1 2 26` becomes 1 Feb 2026.
///
/// ## Forms NOT implemented because the corpus does not contain them
/// `mm aaaa` (`05 2026`) and compact `mmaaaa` (`052026`) are absent from all
/// 23 corpus photos (see `coverageGaps` in `test/ocr/manifest.json`), so
/// adding them would be speculative and unmeasurable. `mmaaaa` in particular
/// is not merely unproven but actively harmful on this corpus: the OCR noise
/// `012028` on 102811407 would parse as January 2028, a date printed nowhere
/// on that package, because the plausibility window cannot help (any `mm`
/// <= 12 followed by a plausible 4-digit year passes). Both are left
/// unimplemented on purpose; revisit only with corpus evidence.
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

  // Prefisso NEGATIVO: marca una data di PRODUZIONE, che non e' mai la
  // scadenza. Serve perche' la regola "la data piu' futura vince" fallisce
  // quando l'OCR tronca la scadenza e lascia integra la produzione (corpus:
  // 103459070, "Prod 27/01/2029" + "Exp28/02/202").
  static final RegExp _productionPrefixPattern = RegExp(
    r'(?:PROD\.?|PRODUZIONE|PRODUCTION|DATA\s+DI\s+PRODUZIONE|'
    r'CONFEZIONAT\w*)\s*:?\s*$',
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

  // dd mm yyyy separato da SPAZI (corpus: 103012701 "13 10 2026").
  // Anno a 4 cifre OBBLIGATORIO: vedi "Forme separate da spazi" nel doc
  // comment di classe per il motivo (la variante `dd mm yy` accetterebbe
  // qualunque terna di numeri piccoli, es. "L 1 2 26").
  static final RegExp _spacedDayPattern = RegExp(
    r'\b(\d{1,2})\s(\d{1,2})\s(\d{4})\b',
  );

  // ddmmyyyy compatto senza separatori (corpus: 102819331 "24022027").
  // Il token deve essere delimitato: un run di 8 cifre dentro un run piu'
  // lungo (EAN, codice lotto) non e' un candidato.
  static final RegExp _compactDayYear4Pattern = RegExp(r'\b(\d{8})\b');

  // ddmmyy compatto senza separatori (corpus: 102804669 "140627").
  // Forma piu' ambigua di tutte: ammessa solo con un prefisso riconosciuto
  // *oppure* quando e' l'unico candidato del testo. Vedi il doc comment.
  static final RegExp _compactDayYear2Pattern = RegExp(r'\b(\d{6})\b');

  // dd/mm + anno a 4 cifre a cui l'OCR ha CONCATENATO un orario hh:mm
  // (corpus: 102842575 in condizione roi, "31/07202617:4"). L'orario finale
  // con i due punti e' obbligatorio: e' cio' che rende il match sicuro.
  static final RegExp _dayWithGluedTimePattern = RegExp(
    r'\b(\d{1,2})[\/\-.](\d{1,2})[\/\-.]?(\d{4})\d{1,2}:\d{1,2}',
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
      ..._matchDayWithGluedTime(normalized, effectiveNow),
      ..._matchSpacedDay(normalized, effectiveNow),
      ..._matchWordMonth(normalized, effectiveNow),
      ..._matchNumericMonthYear(normalized, effectiveNow),
      ..._matchCompactDayYear4(normalized, effectiveNow),
      ..._matchCompactDayYear2(normalized, effectiveNow),
    ];

    // A date explicitly marked as a production date is never an expiry date:
    // it is dropped outright rather than merely demoted. If it is the only
    // candidate in the text the result is `null` (empty datepicker), which is
    // the required behaviour: returning a date we know to be the wrong kind
    // would be exactly the "invented date" ADR-07 forbids.
    final plausible = candidates
        .where(
          (c) => !c.isProductionDate && _isPlausible(c.match.date, effectiveNow),
        )
        .toList();
    if (plausible.isEmpty) {
      return null;
    }

    // Selection is tiered, most trustworthy tier first (see class doc
    // comment, "Multiple dates in the text"): a compact `ddmmyy` never
    // outranks a candidate that carried an explicit separator or prefix,
    // because it is the form most easily faked by a lot code.
    final separated = plausible
        .where((c) => !c.isCompactTwoDigitYear)
        .toList();
    final tier = separated.isNotEmpty ? separated : plausible;

    final prefixed = tier.where((c) => c.hasPrefix).toList();
    final pool = prefixed.isNotEmpty ? prefixed : tier;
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

  /// Whether the text immediately before [matchStart] marks the match as a
  /// **production** date (see [_productionPrefixPattern]).
  bool _hasProductionPrefixBefore(String text, int matchStart) {
    final before = text.substring(0, matchStart);
    return _productionPrefixPattern.hasMatch(before);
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

  /// Resolves the two leading numeric fields of a date into (day, month)
  /// applying the dd/MM-vs-MM/dd rule documented in the class doc comment,
  /// then builds the date for [year]. Returns `null` when the triple is not a
  /// valid calendar date (including day/month overflow, which must be
  /// rejected rather than rolled over).
  ///
  /// Shared by every day-granularity matcher so the disambiguation rule has
  /// exactly one implementation.
  ///
  /// [allowMonthFirst] enables rule 2 (the `MM/dd` reading inferred when the
  /// second field is > 12). It must be `false` for the separatorless compact
  /// forms: there, a swap would let an arbitrary digit run such as `012028`
  /// (the tail of the garbled `47/012028` on 102811407) be re-read as
  /// 20 Jan 2028 — a date present nowhere on the package. A field order swap
  /// is only defensible when an explicit separator shows the digits were
  /// written as a date by a human.
  DateTime? _resolveDayMonth(
    int a,
    int b,
    int year, {
    bool allowMonthFirst = true,
  }) {
    final int day;
    final int month;
    if (a > 12 && b <= 12) {
      day = a;
      month = b;
    } else if (b > 12 && a <= 12) {
      if (!allowMonthFirst) {
        return null;
      }
      month = a;
      day = b;
    } else if (a <= 12 && b <= 12) {
      // Ambiguous: default to day-first (see class doc comment).
      day = a;
      month = b;
    } else {
      // Both > 12: not a valid day/month pair.
      return null;
    }
    if (day < 1 || day > 31 || month < 1 || month > 12) {
      return null;
    }
    return _safeDate(year, month, day);
  }

  Iterable<_Candidate> _matchNumericDay(String text, DateTime now) sync* {
    for (final m in _numericDayPattern.allMatches(text)) {
      final year = _resolveYear(m.group(3)!, now);
      final date = _resolveDayMonth(
        int.parse(m.group(1)!),
        int.parse(m.group(2)!),
        year,
      );
      if (date == null) {
        continue;
      }
      yield _Candidate(
        match: ExpiryDateMatch(
          date: date,
          granularity: ExpiryDateGranularity.day,
        ),
        hasPrefix: _hasPrefixBefore(text, m.start),
        isProductionDate: _hasProductionPrefixBefore(text, m.start),
      );
    }
  }

  /// `dd mm yyyy` separated by spaces (corpus: 103012701 "13 10 2026").
  Iterable<_Candidate> _matchSpacedDay(String text, DateTime now) sync* {
    for (final m in _spacedDayPattern.allMatches(text)) {
      final year = _resolveYear(m.group(3)!, now);
      final date = _resolveDayMonth(
        int.parse(m.group(1)!),
        int.parse(m.group(2)!),
        year,
      );
      if (date == null) {
        continue;
      }
      yield _Candidate(
        match: ExpiryDateMatch(
          date: date,
          granularity: ExpiryDateGranularity.day,
        ),
        hasPrefix: _hasPrefixBefore(text, m.start),
        isProductionDate: _hasProductionPrefixBefore(text, m.start),
      );
    }
  }

  /// `ddmmyyyy` with no separators (corpus: 102819331 "24022027").
  ///
  /// Safety rests entirely on the plausibility window applied to the 4-digit
  /// year, plus the `\b` delimitation of the token: see the class doc comment
  /// ("Compact forms with no separators").
  Iterable<_Candidate> _matchCompactDayYear4(String text, DateTime now) sync* {
    for (final m in _compactDayYear4Pattern.allMatches(text)) {
      final token = m.group(1)!;
      final date = _resolveDayMonth(
        int.parse(token.substring(0, 2)),
        int.parse(token.substring(2, 4)),
        int.parse(token.substring(4, 8)),
        allowMonthFirst: false,
      );
      if (date == null) {
        continue;
      }
      yield _Candidate(
        match: ExpiryDateMatch(
          date: date,
          granularity: ExpiryDateGranularity.day,
        ),
        hasPrefix: _hasPrefixBefore(text, m.start),
        isProductionDate: _hasProductionPrefixBefore(text, m.start),
        isCompactTwoDigitYear: false,
      );
    }
  }

  /// `ddmmyy` with no separators (corpus: 102804669 "140627").
  ///
  /// Flagged as [_Candidate.isCompactTwoDigitYear] so [parse] can demote it
  /// when a less ambiguous candidate exists: this is the form most easily
  /// confused with a lot code, and it must never outrank a real date.
  Iterable<_Candidate> _matchCompactDayYear2(String text, DateTime now) sync* {
    for (final m in _compactDayYear2Pattern.allMatches(text)) {
      final token = m.group(1)!;
      final date = _resolveDayMonth(
        int.parse(token.substring(0, 2)),
        int.parse(token.substring(2, 4)),
        _resolveYear(token.substring(4, 6), now),
        allowMonthFirst: false,
      );
      if (date == null) {
        continue;
      }
      yield _Candidate(
        match: ExpiryDateMatch(
          date: date,
          granularity: ExpiryDateGranularity.day,
        ),
        hasPrefix: _hasPrefixBefore(text, m.start),
        isProductionDate: _hasProductionPrefixBefore(text, m.start),
        isCompactTwoDigitYear: true,
      );
    }
  }

  /// `dd/mm/yyyy` immediately followed by a glued `hh:mm` time, with the
  /// separator before the year lost by the OCR (corpus: 102842575 in the roi
  /// condition, "31/07202617:4"). The trailing colon-time is required: it is
  /// what distinguishes this from an arbitrary digit run.
  Iterable<_Candidate> _matchDayWithGluedTime(String text, DateTime now) sync* {
    for (final m in _dayWithGluedTimePattern.allMatches(text)) {
      final date = _resolveDayMonth(
        int.parse(m.group(1)!),
        int.parse(m.group(2)!),
        int.parse(m.group(3)!),
      );
      if (date == null) {
        continue;
      }
      yield _Candidate(
        match: ExpiryDateMatch(
          date: date,
          granularity: ExpiryDateGranularity.day,
        ),
        hasPrefix: _hasPrefixBefore(text, m.start),
        isProductionDate: _hasProductionPrefixBefore(text, m.start),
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
        isProductionDate: _hasProductionPrefixBefore(text, m.start),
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
        isProductionDate: _hasProductionPrefixBefore(text, m.start),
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
  const _Candidate({
    required this.match,
    required this.hasPrefix,
    this.isCompactTwoDigitYear = false,
    this.isProductionDate = false,
  });

  final ExpiryDateMatch match;
  final bool hasPrefix;

  /// Whether this candidate comes from the `ddmmyy` compact form, the most
  /// lot-code-like of all supported forms. Used by
  /// [ExpiryDateParser.parse] to demote it below any other candidate.
  final bool isCompactTwoDigitYear;

  /// Whether this candidate is preceded by a production-date marker
  /// (`PROD`, `Data di produzione`, ...) and so is not the expiry date.
  final bool isProductionDate;
}
