import '../entities/entities.dart';
import 'inventory_query_service.dart';

/// FEFO ("first expired, first out") ordering of lots.
///
/// The rule is a single one, stated once here and reused wherever the app has
/// to pick "the lot that should be used up next": **soonest expiry first,
/// undated lots last**. Undated lots sort last rather than first because a
/// missing date carries no urgency at all — treating `null` as "expires at the
/// dawn of time" would make the least-known lot look like the most urgent one,
/// which is the opposite of the truth.
///
/// It lives in the domain rather than in a controller because it is a rule
/// about the inventory, not about a screen: the scan session picks the lot to
/// consume with it, and [InventoryQueryService.filter] applies the very same
/// ordering to the inventory list. Keeping one implementation is what makes
/// "the lot the scan screen consumes" and "the lot the list shows first"
/// provably the same lot.
///
/// Deliberately expressed over [ProductItem] (via [ProductItem.expiryDate])
/// and not over [InventoryEntry]: the ordering needs nothing but the date, so
/// requiring a classified entry would force callers that have plain lots to
/// resolve status rules they do not otherwise need.
abstract final class FefoOrdering {
  /// Compares [a] and [b] by expiry date, soonest first, undated last.
  ///
  /// A total order suitable for [List.sort]: two undated lots compare equal,
  /// leaving their relative order to the (stable) sort, so the caller's input
  /// order decides between otherwise indistinguishable lots.
  static int compare(ProductItem a, ProductItem b) =>
      compareDates(a.expiryDate, b.expiryDate);

  /// Compares two expiry dates, soonest first, `null` last.
  ///
  /// Exposed separately so callers holding something other than a
  /// [ProductItem] (an [InventoryEntry], a projection) can apply the same
  /// rule without unwrapping to a lot first.
  static int compareDates(DateTime? a, DateTime? b) {
    if (a == null && b == null) {
      return 0;
    }
    // A lot with no expiry date has no meaningful "soonest to expire"
    // position, so it always sorts after every dated lot rather than
    // (incorrectly) floating to the top as if it were the most urgent.
    if (a == null) {
      return 1;
    }
    if (b == null) {
      return -1;
    }
    return a.compareTo(b);
  }

  /// Returns [items] sorted by [compare], without mutating the input list.
  static List<ProductItem> sorted(Iterable<ProductItem> items) =>
      items.toList()..sort(compare);

  /// Returns the lot of [items] that should be consumed first, or `null` when
  /// [items] is empty.
  ///
  /// Equivalent to `sorted(items).firstOrNull` but without building the
  /// intermediate list, and — more importantly — without depending on the
  /// sort's stability to break ties: on equal dates the **first** element in
  /// iteration order wins, which is the same lot `sorted` would place first.
  static ProductItem? select(Iterable<ProductItem> items) {
    ProductItem? best;
    for (final item in items) {
      if (best == null || compare(item, best) < 0) {
        best = item;
      }
    }
    return best;
  }
}
