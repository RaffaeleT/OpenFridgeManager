/// The freshness status of a product.
///
/// This is a **derived** value: it is never stored in the database, but
/// computed from the product's expiry date and the active [StatusRule]s by the
/// `ExpiryStatusService`. See `docs/adr/0002-stato-prodotto-calcolato.md`.
enum ProductStatus {
  /// Well within date, or no expiry date at all.
  fresh('fresh'),

  /// Expiring within the configured threshold.
  expiring('expiring'),

  /// Past its expiry date.
  expired('expired');

  const ProductStatus(this.key);

  /// Machine-readable key, matching `status_rules.status_key` and the
  /// `SemanticColors` status fields.
  final String key;

  /// Resolves a [ProductStatus] from its persisted [key].
  ///
  /// Returns `null` for an unknown key rather than throwing: the key comes from
  /// a user-editable table, and an unrecognized row must not crash the app.
  static ProductStatus? fromKey(String key) {
    for (final status in ProductStatus.values) {
      if (status.key == key) {
        return status;
      }
    }
    return null;
  }
}
