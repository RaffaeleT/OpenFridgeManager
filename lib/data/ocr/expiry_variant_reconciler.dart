import 'expiry_date_parser.dart';
import 'expiry_image_preprocessor.dart';

/// How [ExpiryVariantReconciler.reconcile] resolved a set of per-variant OCR
/// results into a single decision.
enum ExpiryReconciliationOutcome {
  /// No variant produced a plausible date.
  none,

  /// Every variant that produced a date produced the *same* one (same date
  /// and granularity). [ExpiryReconciliation.date] holds it.
  agreed,

  /// At least two variants produced *different* dates. Per the "never invent
  /// a date" contract (see [ExpiryDateParser]'s class doc comment), picking
  /// one disagreeing OCR read over another is not this layer's call to make:
  /// [ExpiryReconciliation.date] is `null` and [ExpiryReconciliation.candidates]
  /// lists every distinct date found, for a caller to surface to the user.
  conflicting,
}

/// The result of reconciling OCR+parse results from multiple
/// [ExpiryImagePreprocessVariant]s of the same photo into a single decision.
class ExpiryReconciliation {
  const ExpiryReconciliation({
    required this.outcome,
    required this.date,
    required this.candidates,
  });

  /// How [date] (or its absence) was arrived at.
  final ExpiryReconciliationOutcome outcome;

  /// The resolved date, present only when [outcome] is
  /// [ExpiryReconciliationOutcome.agreed]. `null` for [none] (nothing found)
  /// and for [conflicting] (found, but not safe to pick automatically).
  final ExpiryDateMatch? date;

  /// Every distinct date found across variants, unioned and de-duplicated by
  /// [ExpiryDateMatch] equality (date + granularity), regardless of
  /// [outcome]. Empty for [ExpiryReconciliationOutcome.none], a single entry
  /// for [ExpiryReconciliationOutcome.agreed] (the same value as [date]), two
  /// or more for [ExpiryReconciliationOutcome.conflicting].
  final List<ExpiryDateMatch> candidates;
}

/// Decides, from the OCR+parse result of each [ExpiryImagePreprocessVariant]
/// run on the same photo, whether there is a single expiry date the pipeline
/// can trust.
///
/// This is the "policy over candidate dates" that both
/// [ExpiryImagePreprocessor] and `integration_test/expiry_ocr_preprocess_test.dart`
/// deliberately leave unimplemented, describing it as belonging "above this
/// layer": it depends on [ExpiryDateMatch] (the parser's output) but not on
/// pixels, OCR, or any platform channel, so it lives here as a third, equally
/// pure sibling to [ExpiryDateParser] and [ExpiryImagePreprocessor] rather
/// than inside either of them.
///
/// # Policy: union, then require unanimity
///
/// Every variant's parsed result (including variants that found nothing) is
/// unioned into a set of distinct candidate dates. If that union has exactly
/// one member, every variant that read a date agrees on it, and that date is
/// returned as [ExpiryReconciliationOutcome.agreed]. If the union has more
/// than one member, the variants disagree and no date is returned
/// automatically ([ExpiryReconciliationOutcome.conflicting]) — see below for
/// why.
///
/// # Why disagreement is never arbitrated automatically
///
/// [ExpiryDateParser]'s own contract (its class doc comment, "Heuristics
/// deliberately REJECTED") is that returning `null` is always preferable to
/// returning a plausible but wrong date, because the undo snackbar is the
/// only safety net once a date is written. Choosing one disagreeing variant's
/// reading over another's (e.g. "prefer v2Binarized", "prefer the majority
/// vote") would apply exactly that kind of invented trust: nothing measured
/// so far (see `integration_test/expiry_ocr_preprocess_test.dart`'s T2
/// report) establishes that any one variant is more reliable than another
/// across the corpus as a whole, only per-photo. A caller that wants to
/// resolve a conflict has [ExpiryReconciliation.candidates] to show the user,
/// which is a decision a human can make safely and this layer cannot.
///
/// # No image or OCR dependency
///
/// This class never touches pixels or calls [TextRecognitionService]: it
/// takes already-parsed [ExpiryDateMatch]s, keyed by the variant that
/// produced them. Wiring it to actually run OCR on every variant (and paying
/// the cost documented on [ExpiryImagePreprocessor]) is a decision for the
/// scan flow, not for this class.
class ExpiryVariantReconciler {
  const ExpiryVariantReconciler();

  /// Reconciles [resultsByVariant] — the parsed [ExpiryDateMatch] (or `null`
  /// if none was found) for each variant that was run — into a single
  /// [ExpiryReconciliation].
  ///
  /// [resultsByVariant] need not cover every [ExpiryImagePreprocessVariant]:
  /// a caller that only ran a subset (e.g. skipping the more expensive
  /// variants) passes only those. An empty map yields
  /// [ExpiryReconciliationOutcome.none], same as a map whose values are all
  /// `null`.
  ExpiryReconciliation reconcile(
    Map<ExpiryImagePreprocessVariant, ExpiryDateMatch?> resultsByVariant,
  ) {
    final candidates = <ExpiryDateMatch>[];
    for (final match in resultsByVariant.values) {
      if (match != null && !candidates.contains(match)) {
        candidates.add(match);
      }
    }

    if (candidates.isEmpty) {
      return const ExpiryReconciliation(
        outcome: ExpiryReconciliationOutcome.none,
        date: null,
        candidates: [],
      );
    }

    if (candidates.length == 1) {
      return ExpiryReconciliation(
        outcome: ExpiryReconciliationOutcome.agreed,
        date: candidates.single,
        candidates: candidates,
      );
    }

    return ExpiryReconciliation(
      outcome: ExpiryReconciliationOutcome.conflicting,
      date: null,
      candidates: candidates,
    );
  }
}
