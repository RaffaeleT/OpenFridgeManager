import '../entities/entities.dart';

/// Derives the [ProductStatus] of a product from its expiry date and the
/// active [StatusRule]s.
///
/// See `docs/adr/0002-stato-prodotto-calcolato.md`: the status is never
/// persisted, so this service is the single source of truth for the
/// classification. Every place that needs to know "is this expired?" — the UI,
/// `InventoryQueryService`'s counts and filters — goes through here rather
/// than re-implementing the threshold comparison.
///
/// # Calendar-day comparison
///
/// Dates are compared by **calendar day**, not by instant. `expiryDate` and
/// `today` are both normalized to midnight (in whichever timezone the caller
/// passed them in — the app only ever deals in local `DateTime`s, per
/// `docs/adr/0001-schema-dati-e-predisposizione-sync.md`) before the
/// difference in days is computed. Without this, a product expiring "today"
/// would compare as expired at 00:01 simply because `expiryDate` is stored at
/// midnight while `now()` carries the current time of day; conversely, a
/// product added at 23:00 would look one day fresher than one added at 01:00
/// for the exact same calendar expiry date. Normalizing both sides to
/// midnight before subtracting removes the time-of-day component entirely, so
/// the only thing that matters is which calendar day the clock has reached.
///
/// # Injectable "today"
///
/// `now` is always a parameter, never read from `DateTime.now()` internally,
/// so tests can pin the notion of "today" and assert deterministically on day
/// boundaries.
class ExpiryStatusService {
  /// Creates the service. Stateless: all inputs are passed per call.
  const ExpiryStatusService();

  /// Resolves the [ProductStatus] of a product expiring on [expiryDate].
  ///
  /// [rules] should be the active status rules (as returned by
  /// `StatusRulesRepository.getAll`/`watchAll`); only the `expiring` rule's
  /// [StatusRule.thresholdDays] is consulted. [now] defaults to
  /// `DateTime.now()` when omitted, but callers that need determinism (tests,
  /// snapshotting) should always pass it explicitly.
  ///
  /// A `null` [expiryDate] is always [ProductStatus.fresh]: a product with no
  /// known expiry date cannot be classified as expiring or expired.
  ProductStatus resolve({
    required DateTime? expiryDate,
    required List<StatusRule> rules,
    DateTime? now,
  }) {
    if (expiryDate == null) {
      return ProductStatus.fresh;
    }

    final today = _atMidnight(now ?? DateTime.now());
    final expiryDay = _atMidnight(expiryDate);
    final daysUntilExpiry = expiryDay.difference(today).inDays;

    if (daysUntilExpiry < 0) {
      return ProductStatus.expired;
    }

    final thresholdDays = _expiringThresholdDays(rules);
    if (daysUntilExpiry <= thresholdDays) {
      return ProductStatus.expiring;
    }

    return ProductStatus.fresh;
  }

  /// Returns how many calendar days remain until [expiryDate], or `null` when
  /// there is no expiry date.
  ///
  /// A negative value means the product already expired that many days ago.
  /// Uses the same midnight-normalized comparison as [resolve].
  int? daysUntilExpiry({required DateTime? expiryDate, DateTime? now}) {
    if (expiryDate == null) {
      return null;
    }
    final today = _atMidnight(now ?? DateTime.now());
    final expiryDay = _atMidnight(expiryDate);
    return expiryDay.difference(today).inDays;
  }

  int _expiringThresholdDays(List<StatusRule> rules) {
    for (final rule in rules) {
      if (rule.statusKey == ProductStatus.expiring.key) {
        return rule.thresholdDays;
      }
    }
    // No active `expiring` rule (e.g. the user deleted it, or it hasn't been
    // seeded yet): fall back to never classifying anything as expiring rather
    // than guessing a threshold, which would be worse than simply not
    // applying one.
    return -1;
  }

  DateTime _atMidnight(DateTime value) =>
      DateTime(value.year, value.month, value.day);
}
