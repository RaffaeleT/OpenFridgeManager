import '../db/seed/builtin_ids.dart';
import '../db/seed/builtin_taxonomies.dart';

/// Maps Open Food Facts `categories_tags` onto one of this app's built-in
/// category ids, always producing a result.
///
/// # Why this needs a strategy (see ADR-03)
///
/// `categories_tags` is a **hierarchical, multi-language** list, e.g.
/// `["en:dairies", "en:fermented-foods", "en:yogurts"]`: it usually goes from
/// the most general tag to the most specific one, but OFF does not guarantee
/// ordering or that every tag carries an `en:` prefix (some products only
/// have a `fr:`/`de:`/... tag if nobody added the English translation yet).
/// This app's built-in categories are coarse (9 buckets, see
/// `builtin_taxonomies.dart`) compared to OFF's category taxonomy, which has
/// thousands of entries organised in a graph, not a simple tree.
///
/// Pure and network-free: it only looks at the [builtInCategories] table
/// baked into the app and the `categories_tags` list passed in, so it can be
/// unit-tested without a database or an HTTP client.
class OffProductMapper {
  const OffProductMapper();

  /// Deterministic id of the fallback category used when nothing matches.
  static const String fallbackCategoryId = BuiltInCategoryIds.other;

  /// `offTag -> id` lookup built once from [builtInCategories], skipping the
  /// fallback entry (which carries no `offTag`).
  static final Map<String, String> _offTagToCategoryId = {
    for (final category in builtInCategories)
      if (category.offTag != null) category.offTag!: category.id,
  };

  /// `id -> BuiltInCategory` lookup built once from [builtInCategories].
  static final Map<String, BuiltInCategory> _categoriesById = {
    for (final category in builtInCategories) category.id: category,
  };

  /// Resolves [categoriesTags] to a built-in category id.
  ///
  /// Strategy (see ADR-03 for the full rationale):
  ///
  /// 1. Only `en:`-prefixed tags are considered: they are the closest thing
  ///    OFF has to a canonical identifier, and every [BuiltInCategory.offTag]
  ///    is itself an `en:` tag, so comparing anything else would require a
  ///    translation table this app does not maintain.
  /// 2. Tags are scanned from the **last to the first**: OFF conventionally
  ///    lists `categories_tags` from general to specific, and the most
  ///    specific applicable tag is the best proxy for "what this product
  ///    actually is" (e.g. prefer `en:yogurts` over the broader
  ///    `en:dairies` if both happen to map to the same bucket, and prefer a
  ///    specific match over an accidental generic one when a product carries
  ///    tags for two different buckets).
  /// 3. The first `en:` tag (scanning from the end) that exactly matches a
  ///    [BuiltInCategory.offTag] wins.
  /// 4. If nothing matches (empty list, only non-`en:` tags, or only unknown
  ///    `en:` tags), fall back to [fallbackCategoryId] so a product item
  ///    always has a category.
  String resolveCategoryId(List<String> categoriesTags) =>
      _match(categoriesTags)?.id ?? fallbackCategoryId;

  /// Resolves [categoriesTags] to the matched built-in `offTag`, or `null`
  /// when the mapper falls back to [fallbackCategoryId] (which carries no
  /// OFF tag of its own). Same matching strategy as [resolveCategoryId]; use
  /// this when the caller needs to persist the canonical tag alongside the
  /// resolved category (see `OffLookupService`).
  String? resolveOffTag(List<String> categoriesTags) =>
      _match(categoriesTags)?.offTag;

  BuiltInCategory? _match(List<String> categoriesTags) {
    for (final tag in categoriesTags.reversed) {
      if (!tag.startsWith('en:')) {
        continue;
      }
      final categoryId = _offTagToCategoryId[tag];
      if (categoryId != null) {
        return _categoriesById[categoryId];
      }
    }
    return null;
  }
}
