import '../../domain/entities/product_item.dart';
import '../db/seed/builtin_taxonomies.dart';
import 'off_contribution_payload.dart';
import 'off_contribution_queue.dart';

/// Entry point T12 exposes for "a product was added/updated, contribute it
/// to Open Food Facts if the user opted in".
///
/// # Where this must be called from
///
/// This service does not hook itself into the save flow: wiring it into
/// `InventoryActions.add`/`update` (in `lib/domain/`) is outside this task's
/// perimeter. The intended call site is right after a successful
/// `InventoryActions.add` (new product) or `InventoryActions.update` (a
/// product whose barcode-bearing fields changed), passing the resulting
/// [ProductItem] and the current [AppSettings.contributeToOff] flag, e.g.:
///
/// ```dart
/// final added = await inventoryActions.add(data);
/// if (added case Success(:final value)) {
///   if (settings.contributeToOff) {
///     unawaited(contributionService.enqueueForProduct(value));
///   }
/// }
/// ```
///
/// See the T12 report for the exact escalation note on this wiring.
class OffContributionService {
  /// Creates a service backed by [_queue].
  const OffContributionService(this._queue);

  final OffContributionQueue _queue;

  /// `categoryId -> offTag` lookup built once from [builtInCategories]. The
  /// mirror image of `OffProductMapper`'s `offTag -> categoryId` map (T6):
  /// that mapper only goes from OFF tags to the local category, and this
  /// service needs the reverse direction to publish a contribution, so the
  /// lookup is built locally rather than by changing `OffProductMapper`'s
  /// public surface.
  static final Map<String, String> _categoryIdToOffTag = {
    for (final category in builtInCategories)
      if (category.offTag != null) category.id: category.offTag!,
  };

  /// Enqueues [item] for contribution to Open Food Facts.
  ///
  /// Callers are expected to only call this when
  /// `AppSettings.contributeToOff` is `true`; this method does not read the
  /// opt-in flag itself (it has no access to [AppSettings] and is not the
  /// right layer to own that check — the call site does), but it does not
  /// perform any I/O itself either: [OffContributionQueue] silently drops
  /// the attempt if credentials are missing, so an accidental call with the
  /// opt-in off would still not leak anything, it would just queue an
  /// attempt that never finds a barcode-less product a home (see below) or
  /// that stalls forever waiting for credentials that are never provided.
  /// The opt-in gate is enforced by the caller for that reason: it is the
  /// only guarantee an already-off queue never contributes anything.
  ///
  /// A product without a [ProductItem.barcode] cannot be matched to an OFF
  /// entry and is silently discarded: no error, no queue entry.
  ///
  /// # Privacy: fields sent vs. excluded
  ///
  /// Only catalog-level fields are sent: [ProductItem.barcode],
  /// [ProductItem.name], [ProductItem.brand], [ProductItem.quantity]/`unit`
  /// (as a single "quantity unit" string) and the OFF category tag resolved
  /// from [ProductItem.categoryId]. [ProductItem.notes],
  /// [ProductItem.expiryDate], [ProductItem.locationId] and
  /// [ProductItem.imagePath] describe *this user's pantry*, not the
  /// product, and are never included in the payload.
  Future<void> enqueueForProduct(ProductItem item) async {
    final barcode = item.barcode;
    if (barcode == null || barcode.trim().isEmpty) {
      return;
    }

    await _queue.enqueue(
      OffContributionPayload(
        barcode: barcode,
        name: item.name,
        brand: item.brand,
        quantity: '${_formatQuantity(item.quantity)} ${item.unit}'.trim(),
        offCategoryTag: _categoryIdToOffTag[item.categoryId],
      ),
    );
  }

  static String _formatQuantity(double quantity) {
    // Avoid "2.0 kg": show an integer without a trailing ".0" when the
    // value is whole, otherwise keep one decimal.
    if (quantity == quantity.roundToDouble()) {
      return quantity.toInt().toString();
    }
    return quantity.toString();
  }
}
