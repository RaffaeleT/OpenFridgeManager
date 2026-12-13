/// Barrel file exporting the domain entities.
///
/// These types are intentionally free of any Drift (or other infrastructure)
/// dependency, so that the domain and presentation layers never import the
/// generated database code.
library;

export 'app_settings.dart';
export 'backup_destination.dart';
export 'off_cached_product.dart';
export 'product_category.dart';
export 'product_item.dart';
export 'product_status.dart';
export 'status_rule.dart';
export 'storage_location.dart';
