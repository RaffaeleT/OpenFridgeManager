import '../entities/entities.dart';

/// Read access to the status rules that drive expiry classification, plus the
/// single mutation Settings exposes (the "expiring" threshold).
abstract interface class StatusRulesRepository {
  /// Returns the active rules, ordered for display.
  Future<List<StatusRule>> getAll();

  /// Watches the active rules, ordered for display.
  ///
  /// [ExpiryStatusService] listens to this so that changing a threshold in
  /// Settings immediately re-classifies the whole inventory.
  Stream<List<StatusRule>> watchAll();

  /// Returns the active rule identified by [statusKey], if any.
  Future<StatusRule?> findByStatusKey(String statusKey);

  /// Updates the "expiring" threshold, in days.
  Future<bool> updateExpiringThreshold(int days);
}
