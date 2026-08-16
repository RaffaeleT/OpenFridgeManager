import '../../domain/services/inventory_query_service.dart';

/// The current step of the "remove by scan" flow (T9).
enum ScanRemoveStep {
  /// No barcode has been scanned yet (or the flow was reset after a
  /// removal/undo, so the user can scan another item without leaving the
  /// page).
  idle,

  /// A barcode lookup against the local inventory is in flight.
  lookingUp,

  /// The scanned barcode matched no active product in the inventory.
  noMatch,

  /// The scanned barcode matched exactly one active product: ask for
  /// confirmation before removing it.
  confirming,

  /// The scanned barcode matched more than one active product: let the user
  /// pick which one to remove, ordered by nearest expiry first.
  disambiguating,

  /// The confirmed product was removed; a snackbar with Undo is shown by the
  /// page, and the flow can be reset to [idle] to scan another item.
  removed,
}

/// State for [ScanRemoveController], the "remove by scan" flow (T9).
///
/// Immutable; the controller replaces it wholesale on every transition,
/// mirroring the pattern used by `ScanAddState`.
class ScanRemoveState {
  /// Creates the initial state for a freshly opened "remove" scan session.
  const ScanRemoveState({
    this.step = ScanRemoveStep.idle,
    this.barcode,
    this.candidates = const <InventoryEntry>[],
    this.selected,
    this.errorMessage,
  });

  /// The current step of the flow.
  final ScanRemoveStep step;

  /// Barcode last decoded by the camera, if any.
  final String? barcode;

  /// Matching active products for [barcode], sorted by nearest expiry first
  /// (products without an expiry date last). Populated in
  /// [ScanRemoveStep.confirming] (a single entry) and
  /// [ScanRemoveStep.disambiguating] (two or more).
  final List<InventoryEntry> candidates;

  /// The candidate chosen for removal, once picked from [candidates] (or the
  /// sole candidate when there was only one). `null` before a choice is made.
  final InventoryEntry? selected;

  /// Message describing why the last remove/undo attempt failed, if any.
  final String? errorMessage;

  /// Whether the flow is between a barcode read and a terminal outcome the
  /// user must react to by scanning again ([ScanRemoveStep.noMatch],
  /// [ScanRemoveStep.removed]) or by sitting idle ([ScanRemoveStep.idle]).
  ///
  /// Mirrors exactly the condition `_RemoveBarcodeListener._onBarcode` uses
  /// to decide whether a new detection is accepted (see its doc comment):
  /// both must stay in sync, so this is the single place either reads it
  /// from.
  bool get isAwaitingBarcode =>
      step == ScanRemoveStep.idle ||
      step == ScanRemoveStep.noMatch ||
      step == ScanRemoveStep.removed;

  /// Returns a copy of this state with the given fields replaced.
  ScanRemoveState copyWith({
    ScanRemoveStep? step,
    String? barcode,
    List<InventoryEntry>? candidates,
    InventoryEntry? selected,
    bool clearSelected = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ScanRemoveState(
      step: step ?? this.step,
      barcode: barcode ?? this.barcode,
      candidates: candidates ?? this.candidates,
      selected: clearSelected ? null : (selected ?? this.selected),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
