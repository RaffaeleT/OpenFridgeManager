import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/db/seed/builtin_ids.dart';
import 'package:open_fridge_manager/data/off/off_product_mapper.dart';

void main() {
  const mapper = OffProductMapper();

  group('resolveCategoryId', () {
    test('falls back to "other" for an empty list', () {
      expect(mapper.resolveCategoryId(const []), BuiltInCategoryIds.other);
    });

    test('falls back to "other" when only unknown en: tags are present', () {
      expect(
        mapper.resolveCategoryId(const ['en:something-we-do-not-know']),
        BuiltInCategoryIds.other,
      );
    });

    test('falls back to "other" when only non-English tags are present', () {
      expect(
        mapper.resolveCategoryId(const [
          'fr:produits-laitiers',
          'it:latticini',
        ]),
        BuiltInCategoryIds.other,
      );
    });

    test('matches a single known en: tag', () {
      expect(
        mapper.resolveCategoryId(const ['en:beverages']),
        BuiltInCategoryIds.beverages,
      );
    });

    test('prefers the most specific (last) matching tag over an earlier, more '
        'general one, mirroring general-to-specific ordering', () {
      // "en:dairies" (general) then "en:beverages" (specific/last) -> the
      // last one wins.
      expect(
        mapper.resolveCategoryId(const ['en:dairies', 'en:beverages']),
        BuiltInCategoryIds.beverages,
      );
    });

    test('a real-world hierarchical, multi-language list resolves to the '
        'deepest known en: tag', () {
      // Realistic OFF categories_tags for a fruit yogurt: general dairy
      // tag, then increasingly specific ones, mixed with a French tag.
      expect(
        mapper.resolveCategoryId(const [
          'en:dairies',
          'en:fermented-foods',
          'en:fermented-milk-products',
          'fr:yaourts-aux-fruits',
          'en:yogurts',
        ]),
        // "en:yogurts" itself is not one of our built-in tags, so the
        // scan continues past it and lands on the last *known* en: tag:
        // "en:dairies".
        BuiltInCategoryIds.dairy,
      );
    });

    test(
      'multiple tags mapping to different known buckets: the last one wins',
      () {
        expect(
          mapper.resolveCategoryId(const [
            'en:groceries',
            'en:snacks',
            'en:condiments',
          ]),
          BuiltInCategoryIds.condiments,
        );
      },
    );

    test(
      'a deep hierarchy where only the first tag is known resolves to it',
      () {
        expect(
          mapper.resolveCategoryId(const [
            'en:frozen-foods',
            'en:frozen-desserts',
            'en:ice-creams-and-sorbets',
            'en:ice-creams',
          ]),
          BuiltInCategoryIds.frozen,
        );
      },
    );

    test('ignores case-sensitive mismatches (OFF tags are lowercase)', () {
      // "EN:Dairies" would never come from OFF (tags are lowercase), so it is
      // correctly treated as unknown, exercising the "no match" path.
      expect(
        mapper.resolveCategoryId(const ['EN:Dairies']),
        BuiltInCategoryIds.other,
      );
    });

    test('every built-in category tag round-trips to its own id', () {
      const tags = {
        'en:dairies': BuiltInCategoryIds.dairy,
        'en:meats-and-their-products': BuiltInCategoryIds.meatFish,
        'en:fruits-and-vegetables-based-foods': BuiltInCategoryIds.produce,
        'en:breads': BuiltInCategoryIds.baked,
        'en:beverages': BuiltInCategoryIds.beverages,
        'en:frozen-foods': BuiltInCategoryIds.frozen,
        'en:groceries': BuiltInCategoryIds.pantryStaples,
        'en:snacks': BuiltInCategoryIds.snacks,
        'en:condiments': BuiltInCategoryIds.condiments,
      };
      for (final entry in tags.entries) {
        expect(mapper.resolveCategoryId([entry.key]), entry.value);
      }
    });
  });

  group('resolveOffTag', () {
    test('returns null for an empty list', () {
      expect(mapper.resolveOffTag(const []), isNull);
    });

    test('returns null when nothing matches', () {
      expect(mapper.resolveOffTag(const ['en:unknown-thing']), isNull);
    });

    test('returns the canonical matched tag, not the input tag verbatim', () {
      expect(
        mapper.resolveOffTag(const ['en:dairies', 'en:fermented-foods']),
        'en:dairies',
      );
    });

    test('agrees with resolveCategoryId on the same input', () {
      const tags = ['en:snacks', 'en:condiments'];
      final categoryId = mapper.resolveCategoryId(tags);
      final offTag = mapper.resolveOffTag(tags);
      expect(categoryId, BuiltInCategoryIds.condiments);
      expect(offTag, 'en:condiments');
    });
  });
}
