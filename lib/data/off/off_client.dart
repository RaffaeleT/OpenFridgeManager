import 'dart:async';
import 'dart:io';

import 'package:openfoodfacts/openfoodfacts.dart';

import '../../core/result.dart';
import 'off_failure_reason.dart';
import 'off_product.dart';

/// Looks up a single product on Open Food Facts by barcode.
///
/// Kept as an interface (rather than a concrete class wrapping the
/// `openfoodfacts` package directly) so tests can inject a fake and exercise
/// [OffLookupService] / cache / TTL logic with **no real network call**.
abstract interface class OffClient {
  /// Fetches the product for [barcode] from Open Food Facts.
  ///
  /// Never throws: every failure mode (not found, offline, timeout, server
  /// error, malformed response) is reported through [Result.failure] with an
  /// [OffFailureReason] as the [Failure.cause].
  Future<Result<OffProduct>> getProduct(String barcode);
}

/// [OffClient] backed by the `openfoodfacts` package.
///
/// # User-Agent policy
///
/// Open Food Facts requires API clients to identify themselves (see
/// https://openfoodfacts.github.io/openfoodfacts-server/api/ref-cheatsheet/).
/// [configureUserAgent] sets [OpenFoodAPIConfiguration.userAgent] once at app
/// startup. **Before publishing**, replace the placeholder `url`/`comment`
/// below with the real contact/homepage for this app; OFF may rate-limit or
/// block requests from unidentified or clearly placeholder clients.
class RemoteOffClient implements OffClient {
  /// Creates a client that queries the OFF API, aborting requests after
  /// [timeout].
  const RemoteOffClient({this.timeout = const Duration(seconds: 10)});

  /// Network timeout applied to every request; the `http` package (used
  /// transitively by `openfoodfacts`) has no default timeout, so this must be
  /// applied explicitly.
  final Duration timeout;

  /// App identification required by the Open Food Facts usage policy.
  ///
  /// TODO(release): replace `url` and `comment` with this app's real
  /// homepage/contact before publishing, per OFF's API policy.
  static UserAgent buildUserAgent() => UserAgent(
    name: 'OpenFridgeManager',
    version: '1.0.0',
    system: 'Flutter',
    // TODO(release): point at the real homepage/repo before publishing.
    url: 'https://github.com/openfridgemanager/openfridgemanager',
    // TODO(release): point at a real contact address before publishing.
    comment: 'Contact: replace-with-real-contact@example.com',
  );

  /// Sets [OpenFoodAPIConfiguration.userAgent]. Call once during app startup,
  /// before any [RemoteOffClient] request is made.
  static void configureUserAgent() {
    OpenFoodAPIConfiguration.userAgent = buildUserAgent();
  }

  static const List<ProductField> _fields = [
    ProductField.BARCODE,
    ProductField.NAME,
    ProductField.BRANDS,
    ProductField.CATEGORIES_TAGS,
    ProductField.QUANTITY,
    ProductField.IMAGE_FRONT_URL,
  ];

  /// Builds the query for [barcode].
  ///
  /// Exposed (rather than inlined in [getProduct]) so a test can construct it
  /// with no network: `ProductQueryConfiguration` validates its arguments in
  /// its own constructor and throws `ArgumentError` on an illegal combination
  /// — notably `language` together with `languages`, which made every lookup
  /// fail as a bogus [OffFailureReason.serverError] until it was caught by a
  /// live probe rather than by the suite.
  static ProductQueryConfiguration buildQueryConfiguration(String barcode) =>
      ProductQueryConfiguration(
        barcode,
        version: ProductQueryVersion.v3,
        // `languages` only, never combined with the singular `language`.
        languages: const [
          OpenFoodFactsLanguage.ENGLISH,
          OpenFoodFactsLanguage.ITALIAN,
        ],
        fields: _fields,
      );

  @override
  Future<Result<OffProduct>> getProduct(String barcode) async {
    final ProductResultV3 apiResult;
    try {
      apiResult = await OpenFoodAPIClient.getProductV3(
        buildQueryConfiguration(barcode),
      ).timeout(timeout);
    } on TimeoutException {
      return Result.failure(
        Failure(
          'Open Food Facts request timed out for barcode $barcode.',
          cause: OffFailureReason.timeout,
        ),
      );
    } on SocketException {
      return Result.failure(
        Failure(
          'No network connection while looking up barcode $barcode.',
          cause: OffFailureReason.offline,
        ),
      );
    } catch (error) {
      return Result.failure(
        Failure(
          'Open Food Facts lookup failed for barcode $barcode: $error',
          cause: OffFailureReason.serverError,
        ),
      );
    }

    try {
      if (apiResult.status == ProductResultV3.statusFailure ||
          apiResult.result?.id == ProductResultV3.resultProductNotFound) {
        return Result.failure(
          Failure(
            'Product $barcode was not found on Open Food Facts.',
            cause: OffFailureReason.notFound,
          ),
        );
      }

      final product = apiResult.product;
      if (product == null) {
        return Result.failure(
          Failure(
            'Open Food Facts returned no product data for $barcode.',
            cause: OffFailureReason.parsing,
          ),
        );
      }

      final name = _firstNonEmpty([
        product.productNameInLanguages?[OpenFoodFactsLanguage.ENGLISH],
        product.productNameInLanguages?[OpenFoodFactsLanguage.ITALIAN],
        product.productName,
      ]);
      if (name == null) {
        return Result.failure(
          Failure(
            'Open Food Facts product $barcode has no usable name.',
            cause: OffFailureReason.parsing,
          ),
        );
      }

      return Result.success(
        OffProduct(
          barcode: product.barcode ?? barcode,
          name: name,
          brand: _firstNonEmpty([product.brands]),
          categoriesTags: product.categoriesTags ?? const [],
          quantity: _firstNonEmpty([product.quantity]),
          imageUrl: product.imageFrontUrl,
          rawJson: apiResult.toString(),
        ),
      );
    } catch (error) {
      return Result.failure(
        Failure(
          'Could not parse Open Food Facts response for $barcode: $error',
          cause: OffFailureReason.parsing,
        ),
      );
    }
  }

  static String? _firstNonEmpty(List<String?> candidates) {
    for (final candidate in candidates) {
      if (candidate != null && candidate.trim().isNotEmpty) {
        return candidate;
      }
    }
    return null;
  }
}
