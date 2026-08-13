/// The purpose of a scan session, selected by which FAB started it.
enum ScanMode {
  /// Scan to add a new product to the inventory.
  add,

  /// Scan to recognize a product's expiry date.
  expiry,

  /// Scan to remove a product from the inventory.
  remove;

  /// The value used in the `mode` query parameter of the `/scan` route.
  String get queryValue => name;

  /// The default mode used when the `mode` query parameter is missing or not
  /// a recognized value, so a malformed deep link never crashes the app.
  static const ScanMode fallback = ScanMode.add;

  /// Parses [value] into a [ScanMode], falling back to [fallback] when
  /// [value] is `null` or does not match any known mode.
  static ScanMode parse(String? value) {
    if (value == null) {
      return fallback;
    }
    for (final mode in ScanMode.values) {
      if (mode.name == value) {
        return mode;
      }
    }
    return fallback;
  }
}
