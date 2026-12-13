import '../../data/ocr/expiry_date_parser.dart';
import '../../domain/entities/entities.dart';
import '../../domain/services/inventory_actions.dart';
import 'scan_notices.dart';

/// The step of the single, mode-less scan screen (ADR-10).
///
/// Not a mode: the user never picks one of these, the controller derives them
/// from what the camera recognized. They exist so the panel knows what to
/// render, not so the flow knows what it is allowed to do.
enum ScanStep {
  /// Nothing recognized yet: the camera is looking for a barcode.
  hunting,

  /// A barcode was read and is being resolved (against the inventory first,
  /// then Open Food Facts). The barcode itself is already in
  /// [ScanSessionState.barcode] so the spinner can show it.
  lookingUp,

  /// The barcode matches lots already in the inventory: show the total count
  /// and the add/remove verbs. No form — the product is already known.
  choosing,

  /// A single lot is in focus: it was just created (auto-add or a commit) or
  /// picked out of [ScanSessionState.candidates]. The expiry slot is the
  /// protagonist of the panel here.
  focused,

  /// The barcode is unknown and the Open Food Facts lookup did not return
  /// enough to satisfy [InventoryActions.add]'s required fields, so the
  /// auto-add could not complete: ask for the missing field.
  needsInfo,
}

/// Which of the two verbs the screen leads with.
///
/// **An orientation, not a mode** (ADR-10): it decides only which verb is the
/// filled button and which the outlined one. Neither verb is ever unavailable
/// because of it, and the controller's behaviour does not branch on it — only
/// the UI's emphasis does.
enum ScanIntent {
  /// Lead with "add" (the main scan FAB).
  add,

  /// Lead with "remove" (the mini `−` FAB).
  remove;

  /// The value used in the `intent` query parameter of the `/scan` route.
  String get queryValue => name;

  /// The default intent used when the `intent` query parameter is missing or
  /// not a recognized value, so a malformed deep link never crashes the app —
  /// the same contract the legacy `ScanMode.fallback` gave `/scan?mode=…`.
  static const ScanIntent fallback = ScanIntent.add;

  /// Parses [value] into a [ScanIntent], falling back to [fallback] when
  /// [value] is `null` or does not match any known intent.
  static ScanIntent parse(String? value) {
    if (value == null) {
      return fallback;
    }
    for (final intent in ScanIntent.values) {
      if (intent.name == value) {
        return intent;
      }
    }
    return fallback;
  }
}

/// The lot the session is currently acting on: the thing the user has in hand
/// right now. Dates and quantities land here.
///
/// [createdInSession] is what makes `AGGIUNGI` idempotent-per-focus: a lot
/// this session created is one the user is still stocking, so pressing the
/// verb again means "one more of these", not "another separate purchase".
/// A lot that merely *existed* is a previous purchase with its own expiry
/// date, so adding to it must create a new lot instead. Without this flag the
/// controller cannot tell the two apart, because both are just a
/// [ProductItem] with the same barcode.
class ScanFocus {
  /// Creates a focus on [item].
  const ScanFocus({required this.item, this.createdInSession = false});

  /// The lot in focus.
  final ProductItem item;

  /// Whether this very session created [item] (as opposed to finding it
  /// already in the inventory).
  final bool createdInSession;

  /// Returns a copy of this focus with [item] replaced, preserving
  /// [createdInSession].
  ///
  /// Used after a mutation of the same lot (a quantity bump, a date applied):
  /// the row changed, but *who created it* did not, and that is precisely the
  /// bit a re-read from the database would lose.
  ScanFocus withItem(ProductItem updated) =>
      ScanFocus(item: updated, createdInSession: createdInSession);
}

/// What kind of mutation the last commit performed, so the snackbar can undo
/// it without reading the database again (ADR-09's two-branch contract).
enum ScanCommitKind {
  /// A new lot was inserted. Undo: remove it.
  added,

  /// An existing lot's quantity was increased. Undo: restore
  /// [ScanCommit.previousQuantity].
  increased,

  /// Units were consumed and the lot survived. Undo: restore
  /// [ScanCommit.previousQuantity].
  consumedPartially,

  /// Units were consumed and the lot was emptied and soft deleted. Undo:
  /// `InventoryActions.undoRemove(item.id)`.
  consumedFully,
}

/// The last inventory mutation this session performed, carrying everything an
/// undo needs.
///
/// Every field comes from the value the mutation itself returned, never from
/// a fresh read: by the time the user taps ANNULLA the row may already have
/// changed, and a re-read would restore the wrong thing (ADR-09).
class ScanCommit {
  /// Creates a record of a committed mutation.
  const ScanCommit({
    required this.kind,
    required this.item,
    required this.amount,
    this.previousQuantity,
  });

  /// Which mutation was performed, and therefore which undo applies.
  final ScanCommitKind kind;

  /// The lot as it is *after* the mutation, except for
  /// [ScanCommitKind.consumedFully] where it is the lot as it was *before*
  /// (there is no "after": the row is a tombstone). Either way this is the
  /// lot whose id the undo targets, and whose name the snackbar shows.
  final ProductItem item;

  /// How many units the mutation moved. Accumulated across coalesced presses
  /// on the same focus, so the snackbar can say "3 added" after three taps.
  final double amount;

  /// The quantity to restore on undo, for the two branches that undo by
  /// [InventoryActions.update]. `null` for [ScanCommitKind.added] and
  /// [ScanCommitKind.consumedFully], which undo by removing/restoring the row
  /// instead.
  final double? previousQuantity;

  /// Whether undoing this commit means restoring a tombstone rather than
  /// rewriting a quantity.
  bool get undoRestoresRow => kind == ScanCommitKind.consumedFully;
}

/// Proof that an expiry date was written onto a lot, for the inline "saved"
/// feedback in the expiry slot.
///
/// [serial] is monotonically increasing per session, so the UI can tell a
/// *new* confirmation from the previous one even when the very same date is
/// set twice on the same lot (same [itemId], same [date]): the highlight
/// animation and the accessibility announcement key off it.
class ScanDateConfirmation {
  /// Creates a confirmation.
  const ScanDateConfirmation({
    required this.itemId,
    required this.date,
    required this.serial,
  });

  /// The lot the date was written onto.
  final String itemId;

  /// The date that was written.
  final DateTime date;

  /// Monotonic counter, unique per confirmation within a session.
  final int serial;
}

/// State of the mode-less scan session (ADR-10).
///
/// Immutable, replaced wholesale on every transition, with explicit `clearX`
/// flags for the nullable fields — the same convention as `ScanAddState` and
/// `ScanRemoveState`, and for the same reason: a plain named parameter cannot
/// tell "leave unchanged" from "clear it".
class ScanSessionState {
  /// Creates the initial state of a freshly opened scan session: camera on,
  /// nothing recognized.
  const ScanSessionState({
    this.step = ScanStep.hunting,
    this.intent = ScanIntent.add,
    this.barcode,
    this.focus,
    this.candidates = const <ProductItem>[],
    this.quantity = 1,
    this.pendingDate,
    this.pendingDateGranularity,
    this.pendingDateItemId,
    this.draftName = '',
    this.draftBrand,
    this.draftCategoryId,
    this.draftLocationId,
    this.draftUnit = 'pcs',
    this.lastCommit,
    this.lookupNotice,
    this.isRecognizingText,
    this.ocrNotice,
    this.isSaving = false,
    this.lastDateConfirmation,
    this.errorMessage,
  });

  /// The current step (see [ScanStep]).
  final ScanStep step;

  /// Which verb the panel leads with. Presentation only (see [ScanIntent]).
  final ScanIntent intent;

  /// The barcode currently being acted on, `null` before the first read.
  ///
  /// Set as soon as the barcode is accepted — i.e. already during
  /// [ScanStep.lookingUp] — so the spinner can name what it is resolving,
  /// which the three legacy flows could not do.
  final String? barcode;

  /// The lot in focus: what a date or a quantity applies to. `null` in
  /// [ScanStep.hunting], [ScanStep.lookingUp] and [ScanStep.choosing], where
  /// nothing has been singled out yet.
  final ScanFocus? focus;

  /// Every active lot carrying [barcode], FEFO-ordered (soonest expiry first,
  /// undated last). Empty for an unknown barcode.
  ///
  /// Kept whole rather than reduced to a count because [ScanStep.choosing]
  /// needs the total quantity *and* the first expiry date, and `TOGLI` needs
  /// the FEFO head with its own quantity to clamp the stepper against.
  final List<ProductItem> candidates;

  /// The stepper value: how many units the next `AGGIUNGI`/`TOGLI` moves.
  final double quantity;

  /// A date recognized but not (yet) written onto a lot.
  ///
  /// This is requirement 2 of the flow: scan the barcode, then the date, and
  /// the date attaches itself to the product just inserted — even though it
  /// was read before that product existed, because the lookup and the insert
  /// are asynchronous and the user is faster than they are.
  ///
  /// Whether it may attach to *any* lot or only to one is
  /// [pendingDateItemId]: read the two together, never this one alone.
  final DateTime? pendingDate;

  /// The lot [pendingDate] belongs to, or `null` when it is **floating**.
  ///
  /// # Invariant
  ///
  /// - **Floating** (`null`): the date was recognized with no lot in focus.
  ///   It is the only kind that may land on a lot it was not entered for —
  ///   the first focus that follows, or the lot an insert creates (ADR-10,
  ///   "data senza fuoco").
  /// - **Bound** (an id): the date was entered for that lot, or a floating
  ///   date has already been aimed at it (its write is in flight, or failed).
  ///   It may only ever be written onto *that* lot id — retried by focusing
  ///   the same lot again — and is dropped, never handed on, as soon as the
  ///   focus leaves that lot or a new barcode is accepted.
  ///
  /// Without the distinction a date the user typed for lot A, still pending
  /// because its write was in flight or had failed, looked exactly like a
  /// focus-less one, and the next focus — lot B — silently took it.
  final String? pendingDateItemId;

  /// Whether [pendingDate] is floating, i.e. free to land on the next focus
  /// or on the next lot inserted (see [pendingDateItemId]).
  bool get hasFloatingPendingDate =>
      pendingDate != null && pendingDateItemId == null;

  /// The granularity of [pendingDate] (exact day, or month rounded to its
  /// last day), so the UI can say "end of May 2026". `null` iff
  /// [pendingDate] is.
  final ExpiryDateGranularity? pendingDateGranularity;

  /// Name for the lot being created in [ScanStep.needsInfo]; prefilled from
  /// the Open Food Facts lookup when it returned one.
  final String draftName;

  /// Brand for the lot being created, when Open Food Facts reported one.
  final String? draftBrand;

  /// Category for the lot being created; resolved from the OFF tag, falling
  /// back to the `other` bucket.
  final String? draftCategoryId;

  /// Location for the lot being created: the category default, else the last
  /// location used in this session, else the fridge (ADR-10).
  final String? draftLocationId;

  /// Unit for the lot being created.
  final String draftUnit;

  /// The last mutation committed in this session, for the undo snackbar.
  /// Cleared once undone, so the same undo cannot be applied twice.
  final ScanCommit? lastCommit;

  /// Why the Open Food Facts lookup produced what it did (not found, stale,
  /// offline, failed). `null` when it succeeded fresh, or did not run.
  final ScanLookupNotice? lookupNotice;

  /// Whether OCR + parsing is in flight. `null` before any capture has been
  /// attempted (as opposed to `false`, "attempted and finished"), so the UI
  /// can tell "never tried" from "tried and done" — same convention as the
  /// flows this replaces.
  final bool? isRecognizingText;

  /// Why no date came out of the last completed OCR attempt. `null` while
  /// none has completed, or one produced a date.
  final ScanExpiryOcrNotice? ocrNotice;

  /// Whether an inventory mutation (add / consume / set expiry / undo) is in
  /// flight. Both verbs must be disabled while it is, or a double tap
  /// commits twice.
  final bool isSaving;

  /// Set when the last expiry date was successfully written onto the focused
  /// lot; cleared when the focus moves elsewhere. Drives the inline "date
  /// saved" feedback. Never set on a failed or stale write.
  final ScanDateConfirmation? lastDateConfirmation;

  /// User-presentable message for the last failed operation, if any.
  final String? errorMessage;

  /// Total units across every lot carrying [barcode] — the "Ne hai N" figure.
  ///
  /// A sum over lots, not a lot count: two lots of 3 read as 6, which is what
  /// the user has, whereas "2" would name an implementation detail they never
  /// see.
  double get totalQuantity =>
      candidates.fold<double>(0, (sum, item) => sum + item.quantity);

  /// The nearest expiry date across the lots carrying [barcode], or `null`
  /// when none of them has one. [candidates] being FEFO-ordered, this is just
  /// the head's date.
  DateTime? get firstExpiryDate =>
      candidates.isEmpty ? null : candidates.first.expiryDate;

  /// The lot `TOGLI` would consume from: the FEFO head, which is the head of
  /// [candidates] by construction.
  ProductItem? get fefoLot => candidates.isEmpty ? null : candidates.first;

  /// The stepper value clamped to what a single [InventoryActions.consume]
  /// can legitimately take out of [fefoLot].
  ///
  /// Clamping is what keeps a press single-lot, and therefore keeps the undo
  /// atomic (ADR-10, "non in scope"): consuming across two lots would need a
  /// two-row undo, which is where the bugs live. `0` when there is nothing to
  /// consume, which the caller must treat as "no-op", never as "consume
  /// everything".
  double get consumableQuantity {
    final lot = fefoLot;
    if (lot == null) {
      return 0;
    }
    return quantity < lot.quantity ? quantity : lot.quantity;
  }

  /// Whether a date read right now would have somewhere to land.
  bool get hasFocus => focus != null;

  /// Returns a copy of this state with the given fields replaced.
  ///
  /// [pendingDate] and its binding change together: passing a [pendingDate]
  /// always sets [pendingDateItemId] too — to the id given, or to `null`
  /// (floating) when none is. A new date therefore never inherits the
  /// binding of the one it replaces. [pendingDateItemId] alone re-binds the
  /// current date; [clearPendingDate] clears date, granularity and binding.
  ScanSessionState copyWith({
    ScanStep? step,
    ScanIntent? intent,
    String? barcode,
    bool clearBarcode = false,
    ScanFocus? focus,
    bool clearFocus = false,
    List<ProductItem>? candidates,
    double? quantity,
    DateTime? pendingDate,
    ExpiryDateGranularity? pendingDateGranularity,
    String? pendingDateItemId,
    bool clearPendingDate = false,
    String? draftName,
    String? draftBrand,
    bool clearDraftBrand = false,
    String? draftCategoryId,
    String? draftLocationId,
    String? draftUnit,
    ScanCommit? lastCommit,
    bool clearLastCommit = false,
    ScanLookupNotice? lookupNotice,
    bool clearLookupNotice = false,
    bool? isRecognizingText,
    ScanExpiryOcrNotice? ocrNotice,
    bool clearOcrNotice = false,
    bool? isSaving,
    ScanDateConfirmation? lastDateConfirmation,
    bool clearDateConfirmation = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ScanSessionState(
      step: step ?? this.step,
      intent: intent ?? this.intent,
      barcode: clearBarcode ? null : (barcode ?? this.barcode),
      focus: clearFocus ? null : (focus ?? this.focus),
      candidates: candidates ?? this.candidates,
      quantity: quantity ?? this.quantity,
      pendingDate: clearPendingDate ? null : (pendingDate ?? this.pendingDate),
      pendingDateGranularity: clearPendingDate
          ? null
          : (pendingDateGranularity ?? this.pendingDateGranularity),
      pendingDateItemId: clearPendingDate
          ? null
          : (pendingDateItemId ??
                (pendingDate != null ? null : this.pendingDateItemId)),
      draftName: draftName ?? this.draftName,
      draftBrand: clearDraftBrand ? null : (draftBrand ?? this.draftBrand),
      draftCategoryId: draftCategoryId ?? this.draftCategoryId,
      draftLocationId: draftLocationId ?? this.draftLocationId,
      draftUnit: draftUnit ?? this.draftUnit,
      lastCommit: clearLastCommit ? null : (lastCommit ?? this.lastCommit),
      lookupNotice: clearLookupNotice
          ? null
          : (lookupNotice ?? this.lookupNotice),
      isRecognizingText: isRecognizingText ?? this.isRecognizingText,
      ocrNotice: clearOcrNotice ? null : (ocrNotice ?? this.ocrNotice),
      isSaving: isSaving ?? this.isSaving,
      lastDateConfirmation: clearDateConfirmation
          ? null
          : (lastDateConfirmation ?? this.lastDateConfirmation),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
