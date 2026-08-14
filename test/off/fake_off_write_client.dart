import 'package:open_fridge_manager/core/result.dart';
import 'package:open_fridge_manager/data/off/off_contribution_failure_reason.dart';
import 'package:open_fridge_manager/data/off/off_contribution_payload.dart';
import 'package:open_fridge_manager/data/off/off_write_client.dart';
import 'package:open_fridge_manager/data/secure/off_credentials_store.dart';

/// In-memory, network-free [OffWriteClient] used by tests.
///
/// Never performs a real write against Open Food Facts: behaviour is
/// entirely scripted through [failuresToReturn] / [succeeds] so
/// [OffContributionQueue] tests can exercise retry/backoff without a real
/// HTTP call.
class FakeOffWriteClient implements OffWriteClient {
  /// Queue of failures to return, one per call, in order. Once exhausted,
  /// [saveProduct] succeeds (unless [alwaysFail] is set).
  final List<OffContributionFailureReason> failuresToReturn = [];

  /// When set, every call fails with this reason regardless of
  /// [failuresToReturn].
  OffContributionFailureReason? alwaysFail;

  /// Every payload passed to [saveProduct], in call order, so tests can
  /// assert exactly what was sent.
  final List<OffContributionPayload> sentPayloads = [];

  /// Every credentials pair passed to [saveProduct], in call order.
  final List<OffCredentials> receivedCredentials = [];

  /// How many times [saveProduct] was called.
  int callCount = 0;

  @override
  Future<Result<void>> saveProduct(
    OffCredentials credentials,
    OffContributionPayload payload,
  ) async {
    callCount++;
    sentPayloads.add(payload);
    receivedCredentials.add(credentials);

    final forcedFailure = alwaysFail;
    if (forcedFailure != null) {
      return Result.failure(
        Failure('Forced failure: $forcedFailure', cause: forcedFailure),
      );
    }

    if (failuresToReturn.isNotEmpty) {
      final reason = failuresToReturn.removeAt(0);
      return Result.failure(
        Failure('Scripted failure: $reason', cause: reason),
      );
    }

    return const Result.success(null);
  }
}
