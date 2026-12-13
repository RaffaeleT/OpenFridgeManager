import '../domain/entities/entities.dart';
import '../l10n/generated/app_localizations.dart';

/// The name shown for [location]: its name, marked when it was deleted.
///
/// A deleted location is shown only because a live product still sits in it,
/// which happens after a sync ("A deletes Garage, B adds a product in
/// Garage", ADR-11 D3): the product stays visible under the location's last
/// name instead of disappearing.
String locationLabel(AppLocalizations l10n, StorageLocation location) =>
    location.isDeleted
    ? l10n.taxonomyDeletedName(location.name)
    : location.name;

/// The name shown for [category]: see [locationLabel].
String categoryLabel(AppLocalizations l10n, ProductCategory category) =>
    category.isDeleted
    ? l10n.taxonomyDeletedName(category.name)
    : category.name;
