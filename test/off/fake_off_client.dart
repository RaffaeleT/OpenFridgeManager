import 'package:open_fridge_manager/core/result.dart';
import 'package:open_fridge_manager/data/off/off_client.dart';
import 'package:open_fridge_manager/data/off/off_failure_reason.dart';
import 'package:open_fridge_manager/data/off/off_product.dart';

/// In-memory, network-free [OffClient] used by tests.
///
/// Behaviour is entirely controlled by the fields below rather than by
/// mocking a request/response cycle, since [OffLookupService] only depends
/// on [OffClient.getProduct]'s [Result].
class FakeOffClient implements OffClient {
  /// Product to return on the next [getProduct] call, when [failureToReturn]
  /// is null.
  OffProduct? productToReturn;

  /// Failure to return on the next [getProduct] call, taking precedence over
  /// [productToReturn].
  Failure? failureToReturn;

  /// How many times [getProduct] was called, so tests can assert the cache
  /// avoided (or required) a network round-trip.
  int callCount = 0;

  @override
  Future<Result<OffProduct>> getProduct(String barcode) async {
    callCount++;
    final failure = failureToReturn;
    if (failure != null) {
      return Result.failure(failure);
    }
    final product = productToReturn;
    if (product == null) {
      return Result.failure(
        Failure(
          'FakeOffClient has no product configured for $barcode.',
          cause: OffFailureReason.notFound,
        ),
      );
    }
    return Result.success(product);
  }
}
