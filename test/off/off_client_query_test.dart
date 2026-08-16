import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/off/off_client.dart';
import 'package:openfoodfacts/openfoodfacts.dart';

/// Guards the shape of the OFF query itself, with no network involved.
///
/// `ProductQueryConfiguration` validates its arguments in its own constructor,
/// so an illegal combination throws before any request is sent — and
/// [RemoteOffClient.getProduct] catches everything as
/// `OffFailureReason.serverError`, which disguises a build-time programming
/// error as a transient server problem. That is exactly how passing both
/// `language` and `languages` went unnoticed while every single lookup failed.
void main() {
  group('RemoteOffClient.buildQueryConfiguration', () {
    test('is a legal configuration (does not throw)', () {
      expect(
        () => RemoteOffClient.buildQueryConfiguration('3017620422003'),
        returnsNormally,
      );
    });

    test('queries v3 for the requested barcode', () {
      final config = RemoteOffClient.buildQueryConfiguration('3017620422003');

      expect(config.barcode, '3017620422003');
      expect(config.version, ProductQueryVersion.v3);
      expect(config.fields, contains(ProductField.NAME));
      expect(config.fields, contains(ProductField.CATEGORIES_TAGS));
    });

    test('asks for the app languages without setting the singular language',
        () {
      final config = RemoteOffClient.buildQueryConfiguration('3017620422003');

      expect(config.languages, [
        OpenFoodFactsLanguage.ENGLISH,
        OpenFoodFactsLanguage.ITALIAN,
      ]);
      expect(config.language, isNull);
    });
  });
}
