import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:openfoodfacts/openfoodfacts.dart';

import '../../core/result.dart';
import '../secure/off_credentials_store.dart';
import 'off_contribution_failure_reason.dart';
import 'off_contribution_payload.dart';

/// Publishes a single product to Open Food Facts on behalf of an
/// authenticated user.
///
/// Kept as an interface (like [OffClient] for T6) so [OffContributionQueue]
/// can be tested with a fake and **never performs a real write against the
/// public OFF database** from a test.
abstract interface class OffWriteClient {
  /// Sends [payload] to Open Food Facts, authenticating as [credentials].
  ///
  /// Never throws: every failure mode is reported through [Result.failure]
  /// with an [OffContributionFailureReason] as the [Failure.cause].
  Future<Result<void>> saveProduct(
    OffCredentials credentials,
    OffContributionPayload payload,
  );
}

/// [OffWriteClient] backed by the `openfoodfacts` package.
///
/// # User-Agent policy
///
/// Shares the same identification requirement as [RemoteOffClient]; call
/// [RemoteOffClient.configureUserAgent] once at app startup, before any
/// [RemoteOffWriteClient] request is made (this class does not configure the
/// user agent itself, to avoid two independent call sites racing to set the
/// same global).
class RemoteOffWriteClient implements OffWriteClient {
  /// Creates a client that writes to the OFF API, aborting requests after
  /// [timeout].
  ///
  /// By default, [useTestEnvironment] mirrors [kDebugMode]: debug builds
  /// write to the OFF staging environment (`net.openfoodfacts.org`) instead
  /// of production, per `docs/dev-environment.md`, so running/debugging the
  /// app locally never burns writes against the real database (and, in the
  /// hybrid credentials model, never burns the shared fallback account).
  /// Overridable so tests can pin the behaviour regardless of the mode the
  /// test runner happens to build in.
  const RemoteOffWriteClient({
    this.timeout = const Duration(seconds: 10),
    this.useTestEnvironment = kDebugMode,
  });

  /// Network timeout applied to every request.
  final Duration timeout;

  /// Whether writes are sent to the OFF staging environment
  /// (`net.openfoodfacts.org`) rather than production.
  final bool useTestEnvironment;

  @override
  Future<Result<void>> saveProduct(
    OffCredentials credentials,
    OffContributionPayload payload,
  ) async {
    final user = User(
      userId: credentials.username,
      password: credentials.password,
    );
    final product = Product(
      barcode: payload.barcode,
      productName: payload.name,
      brands: payload.brand,
      quantity: payload.quantity,
      categories: payload.offCategoryTag,
      lang: OpenFoodFactsLanguage.ENGLISH,
    );

    final Status status;
    try {
      status = await OpenFoodAPIClient.saveProduct(
        user,
        product,
        uriHelper: useTestEnvironment ? uriHelperFoodTest : uriHelperFoodProd,
      ).timeout(timeout);
    } on TimeoutException {
      return Result.failure(
        Failure(
          'Open Food Facts contribution timed out for barcode '
          '${payload.barcode}.',
          cause: OffContributionFailureReason.timeout,
        ),
      );
    } on SocketException {
      return Result.failure(
        Failure(
          'No network connection while contributing barcode '
          '${payload.barcode}.',
          cause: OffContributionFailureReason.offline,
        ),
      );
    } catch (error) {
      return Result.failure(
        Failure(
          'Open Food Facts contribution failed for barcode '
          '${payload.barcode}: $error',
          cause: OffContributionFailureReason.serverError,
        ),
      );
    }

    if (status.isWrongUsernameOrPassword()) {
      return const Result.failure(
        Failure(
          'Open Food Facts rejected the account credentials.',
          cause: OffContributionFailureReason.unauthorized,
        ),
      );
    }

    // `status` is `dynamic` in the underlying package (commonly `1` for ok,
    // `0` for failed, but some endpoints return it as a String); comparing
    // against the string form covers both without relying on a specific type.
    final isOk = status.status?.toString() == '1';
    if (!isOk) {
      if (status.shouldOpenNewIssue()) {
        return Result.failure(
          Failure(
            'Open Food Facts server error while contributing barcode '
            '${payload.barcode}: ${status.statusVerbose ?? status.error}.',
            cause: OffContributionFailureReason.serverError,
          ),
        );
      }
      return Result.failure(
        Failure(
          'Open Food Facts rejected the contribution for barcode '
          '${payload.barcode}: ${status.statusVerbose ?? status.error}.',
          cause: OffContributionFailureReason.rejected,
        ),
      );
    }

    return const Result.success(null);
  }
}
