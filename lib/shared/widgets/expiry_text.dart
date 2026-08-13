import '../../l10n/generated/app_localizations.dart';

/// Formats [daysUntilExpiry] as a localized, human-readable string
/// ("Expires in 3 days" / "Expired 2 days ago"), or `null` when the product
/// has no expiry date (`daysUntilExpiry == null`).
///
/// Shared between Home (list subtitle) and Detail, so the two screens never
/// disagree on the wording.
String? expiryText(AppLocalizations l10n, int? daysUntilExpiry) {
  if (daysUntilExpiry == null) {
    return null;
  }
  if (daysUntilExpiry >= 0) {
    return l10n.homeDaysUntilExpiry(daysUntilExpiry);
  }
  return l10n.homeDaysSinceExpiry(-daysUntilExpiry);
}
