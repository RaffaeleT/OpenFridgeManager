import 'package:flutter/foundation.dart';

import '../../core/result.dart';
import '../../domain/entities/entities.dart';
import '../../domain/repositories/product_items_repository.dart';
import '../../domain/repositories/status_rules_repository.dart';
import '../../domain/services/expiry_status_service.dart';
import '../../domain/services/inventory_actions.dart';
import '../../domain/services/inventory_query_service.dart';
import 'scan_remove_state.dart';

/// Drives the "remove by scan" flow: resolves a scanned barcode against the
/// active inventory (never OFF, unlike `ScanAddController`) and removes the
/// matched product via [InventoryActions.remove].
///
/// # Match count handling
/// - **0 matches**: [state].step becomes [ScanRemoveStep.noMatch]; nothing is
///   removed and the caller can scan again without leaving the page (see
///   [reset]).
/// - **1 match**: [state].step becomes [ScanRemoveStep.confirming], carrying
///   that single candidate; the page must ask for confirmation before
///   calling [confirmRemove].
/// - **N matches**: [state].step becomes [ScanRemoveStep.disambiguating],
///   carrying every candidate sorted by nearest-expiry-first (products
///   without an expiry date sort last, same convention as
///   [InventoryQueryService.filter]); the page lets the user pick one via
///   [selectCandidate], which then moves to [ScanRemoveStep.confirming].
///
/// A plain [ChangeNotifier], not a `@riverpod` `Notifier`, for the same
/// reason as `ScanAddController`: its dependencies are resolved
/// asynchronously by other providers and it is discardable, screen-scoped
/// state with nothing to keep alive once the user leaves the scan page.
class ScanRemoveController extends ChangeNotifier {
  /// Creates a controller backed by [_productItems] (for the barcode match),
  /// [_statusRules] and [_expiryStatusService] (to classify/sort candidates)
  /// and [_inventoryActions] (the only lawful way to remove/restore).
  ScanRemoveController({
    required this._productItems,
    required this._statusRules,
    required this._inventoryActions,
    this._expiryStatusService = const ExpiryStatusService(),
  });

  final ProductItemsRepository _productItems;
  final StatusRulesRepository _statusRules;
  final InventoryActions _inventoryActions;
  final ExpiryStatusService _expiryStatusService;

  ScanRemoveState _state = const ScanRemoveState();

  /// The current flow state.
  ScanRemoveState get state => _state;

  void _update(ScanRemoveState Function(ScanRemoveState) transform) {
    _state = transform(_state);
    notifyListeners();
  }

  /// Resolves [barcode] against the active inventory and updates [state]
  /// accordingly (see the class doc comment for the 0/1/N handling).
  ///
  /// Ignored while a lookup, removal or undo is already in flight (`step ==
  /// lookingUp`), so a barcode read repeatedly in quick succession by the
  /// camera cannot open more than one confirmation/disambiguation at a time.
  /// [now] is forwarded to the sorting classification so tests can pin
  /// "today" deterministically.
  Future<void> onBarcodeDetected(String barcode, {DateTime? now}) async {
    if (_state.step == ScanRemoveStep.lookingUp) {
      return;
    }
    _update(
      (s) => const ScanRemoveState().copyWith(
        step: ScanRemoveStep.lookingUp,
        barcode: barcode,
      ),
    );

    final matches = await _productItems.findByBarcode(barcode);
    final rules = await _statusRules.getAll();
    final candidates = _classifyAndSort(matches, rules, now: now);

    if (candidates.isEmpty) {
      _update(
        (s) => s.copyWith(step: ScanRemoveStep.noMatch, candidates: const []),
      );
      return;
    }
    if (candidates.length == 1) {
      _update(
        (s) => s.copyWith(
          step: ScanRemoveStep.confirming,
          candidates: candidates,
          selected: candidates.first,
        ),
      );
      return;
    }
    _update(
      (s) => s.copyWith(
        step: ScanRemoveStep.disambiguating,
        candidates: candidates,
        clearSelected: true,
      ),
    );
  }

  List<InventoryEntry> _classifyAndSort(
    List<ProductItem> items,
    List<StatusRule> rules, {
    DateTime? now,
  }) {
    final entries = [
      for (final item in items)
        InventoryEntry(
          item: item,
          status: _expiryStatusService.resolve(
            expiryDate: item.expiryDate,
            rules: rules,
            now: now,
          ),
          daysUntilExpiry: _expiryStatusService.daysUntilExpiry(
            expiryDate: item.expiryDate,
            now: now,
          ),
        ),
    ];
    entries.sort((a, b) {
      final aDays = a.daysUntilExpiry;
      final bDays = b.daysUntilExpiry;
      if (aDays == null && bDays == null) {
        return 0;
      }
      // Products without an expiry date have no meaningful "soonest to
      // expire" position, so they always sort after every dated product
      // rather than (incorrectly) floating to the top as if most urgent.
      if (aDays == null) {
        return 1;
      }
      if (bDays == null) {
        return -1;
      }
      return aDays.compareTo(bDays);
    });
    return entries;
  }

  /// Picks [entry] from [state].candidates in the disambiguation step, moving
  /// to [ScanRemoveStep.confirming] for that single entry.
  void selectCandidate(InventoryEntry entry) {
    if (_state.step != ScanRemoveStep.disambiguating) {
      return;
    }
    _update(
      (s) => s.copyWith(step: ScanRemoveStep.confirming, selected: entry),
    );
  }

  /// Cancels an in-progress confirmation/disambiguation, returning to
  /// [ScanRemoveStep.idle] so the user can scan a different barcode without
  /// leaving the page.
  void cancel() => _update((s) => const ScanRemoveState());

  /// Resets the flow back to [ScanRemoveStep.idle] after a removal, so the
  /// user can scan another product to remove without leaving the page.
  void reset() => _update((s) => const ScanRemoveState());

  /// Removes [state].selected via [InventoryActions.remove] (soft delete).
  ///
  /// Returns the removed [ProductItem] on success, so the page can show an
  /// Undo snackbar carrying its id/name without a second read. On failure —
  /// including the case where the item was already removed by another flow
  /// in the time between the match and this confirmation — updates
  /// [state].errorMessage and returns `null`; the step is left at
  /// [ScanRemoveStep.confirming]/[ScanRemoveStep.disambiguating] rather than
  /// silently dropping back to idle, so the failure is visible.
  Future<ProductItem?> confirmRemove({DateTime? now}) async {
    final selected = _state.selected;
    if (selected == null) {
      return null;
    }

    final result = await _inventoryActions.remove(selected.item.id, now: now);
    switch (result) {
      case Success<ProductItem>(:final value):
        _update(
          (s) => s.copyWith(step: ScanRemoveStep.removed, clearError: true),
        );
        return value;
      case FailureResult<ProductItem>(:final failure):
        _update((s) => s.copyWith(errorMessage: failure.message));
        return null;
    }
  }

  /// Restores a product previously removed via [confirmRemove] (the Undo
  /// action). Returns whether the restore succeeded; on failure the caller
  /// (the scan page) is expected to show a localized error, since neither
  /// removal nor undo may fail silently.
  Future<bool> undoRemove(String id, {DateTime? now}) async {
    final result = await _inventoryActions.undoRemove(id, now: now);
    return result.isSuccess;
  }
}
