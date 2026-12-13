import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/result.dart';
import '../../data/db/seed/builtin_ids.dart';
import '../../data/ocr/expiry_date_parser.dart';
import '../../data/ocr/text_recognition_service.dart';
import '../../data/off/off_failure_reason.dart';
import '../../data/off/off_lookup_result.dart';
import '../../data/off/off_lookup_service.dart';
import '../../domain/entities/entities.dart';
import '../../domain/repositories/product_items_repository.dart';
import '../../domain/services/fefo_ordering.dart';
import '../../domain/services/inventory_actions.dart';
import 'camera/barcode_scanner.dart';
import 'scan_notices.dart';
import 'scan_session_state.dart';

/// Drives the single, mode-less scan screen (ADR-10).
///
/// It replaces `ScanAddController`, `ScanExpiryController` and
/// `ScanRemoveController`, which each asked the user to declare an intention
/// *before* knowing what they were looking at. Here the system routes what it
/// recognizes:
///
/// | Recognized | Effect |
/// |---|---|
/// | a barcode | becomes the new **focus**, debounced (see [rescanWindow]) |
/// | text [ExpiryDateParser] resolves to a plausible date | applied to the focus |
/// | a date with no focus | held in [ScanSessionState.pendingDate], applied to the next focus |
///
/// A date entered *for* a lot never lands on another one, whatever the
/// camera does meanwhile: see [ScanSessionState.pendingDateItemId].
///
/// There is deliberately **no new discriminator** between "this text is a
/// date" and "this text is something else": [ExpiryDateParser] already is
/// exactly that judgement (plausibility window, expiry prefixes, lot-number
/// rejection, OCR folding), and barcodes arrive on their own channel —
/// [BarcodeScanner.detections], already checksum-validated by the decoder —
/// so the two never have to be told apart from a single string.
///
/// A plain [ChangeNotifier] rather than a `@riverpod` `Notifier`, for the
/// same reason the three controllers it absorbs were: its dependencies
/// ([OffLookupService], [InventoryActions], ...) are themselves resolved
/// asynchronously by other providers, and this is inherently screen-scoped,
/// discardable state — there is nothing to keep alive once the user leaves
/// the scan page.
///
/// # Ownership of the barcode subscription
///
/// This controller subscribes to [BarcodeScanner.detections] itself and
/// cancels the subscription in [dispose]. The page must **not** subscribe as
/// well. The three flows this replaces each had their own listener widget,
/// and one of them (`_BarcodeListener` in `scan_page.dart`) dropped the
/// [StreamSubscription] on the floor and never cancelled it: the listener
/// outlived the widget that created it and kept calling into a controller
/// nobody was watching. Making the subscription's owner the same object that
/// owns the state it feeds removes the class of bug rather than fixing an
/// instance of it.
class ScanSessionController extends ChangeNotifier {
  /// Creates a session controller.
  ///
  /// [scanner] is optional so unit tests that drive [onBarcodeDetected]
  /// directly need not stand up a camera; when it is supplied the controller
  /// subscribes to it immediately and owns that subscription for its
  /// lifetime.
  ScanSessionController({
    required InventoryActions inventoryActions,
    required ProductItemsRepository productItems,
    required OffLookupService lookupService,
    required TextRecognitionService textRecognitionService,
    BarcodeScanner? scanner,
    ExpiryDateParser parser = const ExpiryDateParser(),
    ScanIntent intent = ScanIntent.add,
    DateTime Function()? clock,
  }) : _inventoryActions = inventoryActions,
       _productItems = productItems,
       _lookupService = lookupService,
       _textRecognitionService = textRecognitionService,
       _parser = parser,
       _clock = clock ?? DateTime.now,
       _state = ScanSessionState(intent: intent) {
    if (scanner != null) {
      subscribeTo(scanner);
    }
  }

  // ignore_for_file: prefer_initializing_formals
  // The dependencies above are taken as public named parameters and assigned
  // to private fields, rather than as `this._x` initializing formals, so the
  // constructor's public API reads as ordinary named arguments while the
  // fields stay private — and so `clock` (which needs a default computed
  // here) and `intent` (which feeds `_state`, not a field of its own) sit in
  // the same list as everything else instead of splitting the signature
  // across two syntaxes.

  /// Subscribes to [scanner]'s detections, replacing any previous
  /// subscription (whose cancellation is awaited implicitly by dropping it —
  /// see [dispose] for why this controller, and not the page, owns it).
  ///
  /// Separate from the constructor so a caller that receives the scanner
  /// later (or a test that wants a controller with no camera at all) is not
  /// forced to build a fake one.
  void subscribeTo(BarcodeScanner scanner) {
    unawaited(_detections?.cancel());
    _detections = scanner.detections.listen(
      (detection) => unawaited(onBarcodeDetected(detection.rawValue)),
    );
  }

  final InventoryActions _inventoryActions;
  final ProductItemsRepository _productItems;
  final OffLookupService _lookupService;
  final TextRecognitionService _textRecognitionService;
  final ExpiryDateParser _parser;

  /// Source of "now" for the debounce window.
  ///
  /// Injected rather than read from [DateTime.now] directly so the debounce
  /// is testable without real waiting: a test advances a variable instead of
  /// sleeping for three seconds, which is both slow and flaky.
  final DateTime Function() _clock;

  StreamSubscription<BarcodeDetection>? _detections;

  /// How long the same barcode stays debounced.
  ///
  /// Long enough that a code held in the camera's field of view for a moment
  /// is read once, short enough that deliberately presenting the same package
  /// again is understood as a second, intentional scan. The window is
  /// **resettable** by construction — it is a comparison against a timestamp,
  /// not a "seen" flag — which is what the flow this replaces got wrong: its
  /// `_lastHandledBarcode` was never cleared, so rescanning a code was a
  /// permanent, silent no-op.
  static const Duration rescanWindow = Duration(seconds: 3);

  String? _lastAcceptedBarcode;
  DateTime? _lastAcceptedAt;

  /// Monotonic token identifying the most recent accepted barcode.
  ///
  /// A lookup is asynchronous; a second barcode can be accepted while the
  /// first is still resolving. Every write that follows an `await` is guarded
  /// by "is this still the read the user is waiting for?", so a slow result
  /// for an abandoned barcode can never overwrite a newer one — the ordering
  /// bug the legacy controllers avoided only by refusing new reads outright
  /// (`if (_state.isLookingUp) return;`), which is why they could not be
  /// re-aimed at a second product without leaving the page.
  int _generation = 0;

  ScanSessionState _state;

  /// The current session state.
  ScanSessionState get state => _state;

  void _update(ScanSessionState Function(ScanSessionState) transform) {
    _state = transform(_state);
    notifyListeners();
  }

  /// Resolves an OFF category tag onto this app's category id.
  ///
  /// Overridable by the provider/tests, same pattern (and same reason) as
  /// `ScanAddController.categoryIdForOffTag`: this controller has no
  /// dependency on the categories repository. Defaults to "unmapped".
  String? Function(String offTag) categoryIdForOffTag = (_) => null;

  /// Resolves a category id onto its default storage location, if it has one.
  ///
  /// Defaults to "no default", which is also the real answer for the `other`
  /// category — the fallback when no OFF tag maps — and precisely the case
  /// [_resolveLocationId] covers with the session's last location.
  String? Function(String categoryId) defaultLocationIdForCategory = (_) =>
      null;

  /// Whether [locationId] is a live (not deleted) location.
  ///
  /// A new lot must never be filed under a deleted location (ADR-11, D3): a
  /// category's default location, the lot the session cloned or the one it
  /// last used may have been deleted by another member of the shared pantry.
  /// Set by the provider; defaults to "every location is live".
  bool Function(String locationId) isActiveLocation = (_) => true;

  /// Whether [categoryId] is a live (not deleted) category. See
  /// [isActiveLocation].
  bool Function(String categoryId) isActiveCategory = (_) => true;

  String? _liveLocation(String? id) =>
      id != null && isActiveLocation(id) ? id : null;

  String? _liveCategory(String? id) =>
      id != null && isActiveCategory(id) ? id : null;

  /// The last location a lot was filed under in this session.
  ///
  /// The `other` category has no `defaultLocationId` (it is the only built-in
  /// without one), so an auto-add landing there would have no location and
  /// `InventoryActions.add` would reject it. Rather than introducing a new
  /// setting, the session remembers where the user last put something and
  /// falls back to the fridge on the very first lot (ADR-10).
  String _sessionLocationId = BuiltInLocationIds.fridge;

  /// The location the next auto-add will use, exposed so the UI can show it
  /// and so a test can assert the fallback without reaching into the DB.
  String get sessionLocationId => _sessionLocationId;

  // ---------------------------------------------------------------- barcode

  /// Handles a barcode read by the camera.
  ///
  /// Debounced: the *same* code within [rescanWindow] of the last accepted
  /// read is ignored, a different code is always accepted, and the same code
  /// after the window has elapsed is accepted again as a deliberate rescan.
  ///
  /// [now] overrides the injected clock for this call only, so a test can
  /// place a read at an exact instant; production never passes it.
  Future<void> onBarcodeDetected(String barcode, {DateTime? now}) async {
    final at = now ?? _clock();
    if (!_acceptBarcode(barcode, at)) {
      return;
    }

    final generation = ++_generation;
    _update(
      (s) => s.copyWith(
        step: ScanStep.lookingUp,
        barcode: barcode,
        candidates: const <ProductItem>[],
        clearFocus: true,
        quantity: 1,
        clearLookupNotice: true,
        clearOcrNotice: true,
        clearError: true,
        clearLastCommit: true,
        clearDateConfirmation: true,
        // A date bound to a lot of the previous barcode — its write still in
        // flight, or failed and kept for a retry — must not survive into this
        // one, where the next focus would take it. A floating date, read with
        // no focus, is exactly what this barcode is meant to receive (ADR-10).
        clearPendingDate: s.pendingDateItemId != null,
      ),
    );

    final existing = await _productItems.findByBarcode(barcode);
    if (generation != _generation) {
      return;
    }
    if (existing.isNotEmpty) {
      await _enterChoosing(generation, FefoOrdering.sorted(existing));
      return;
    }
    await _resolveUnknownBarcode(generation, barcode, now: now);
  }

  /// Decides whether [barcode] read at [at] is a new read or a repeat.
  ///
  /// Records the acceptance as a side effect, so the window always measures
  /// from the last *accepted* read: a code kept in frame emits continuously,
  /// and measuring from the last emission instead would extend the debounce
  /// indefinitely and turn "ignored for 3 s" into "ignored forever" — the
  /// very defect being fixed.
  bool _acceptBarcode(String barcode, DateTime at) {
    final lastAt = _lastAcceptedAt;
    if (barcode == _lastAcceptedBarcode &&
        lastAt != null &&
        at.difference(lastAt) < rescanWindow) {
      return false;
    }
    _lastAcceptedBarcode = barcode;
    _lastAcceptedAt = at;
    return true;
  }

  Future<void> _enterChoosing(
    int generation,
    List<ProductItem> candidates,
  ) async {
    _update((s) => s.copyWith(step: ScanStep.choosing, candidates: candidates));
    // A date read before this barcode resolved was waiting for something to
    // land on. With several lots to choose from, the FEFO head is the one the
    // user is holding often enough — and the one every other verb here acts
    // on — that guessing anything else would be worse. With exactly one lot
    // there is nothing to guess at all. Only a floating date may be guessed
    // onto a lot: a bound one already belongs to a specific lot.
    if (_state.hasFloatingPendingDate) {
      _focusOn(ScanFocus(item: candidates.first), step: ScanStep.choosing);
      await _drainPendingDate(generation);
    }
  }

  Future<void> _resolveUnknownBarcode(
    int generation,
    String barcode, {
    DateTime? now,
  }) async {
    final result = await _lookupService.lookup(barcode, now: now);
    if (generation != _generation) {
      return;
    }

    switch (result) {
      case Success<OffLookupResult>(:final value):
        await _autoAddFromLookup(generation, barcode, value, now: now);
      case FailureResult<OffLookupResult>(:final failure):
        final reason = failure.cause;
        _update(
          (s) => s.copyWith(
            step: ScanStep.needsInfo,
            lookupNotice: reason is OffFailureReason
                ? ScanLookupNotice.fromFailure(reason)
                : ScanLookupNotice.lookupFailed,
            draftName: '',
            draftCategoryId: BuiltInCategoryIds.other,
            draftLocationId: _resolveLocationId(BuiltInCategoryIds.other),
          ),
        );
    }
  }

  /// Adds the looked-up product with no further questions when Open Food
  /// Facts returned enough to satisfy [InventoryActions.add], otherwise stops
  /// at [ScanStep.needsInfo] with whatever it did return prefilled.
  ///
  /// "Enough" is exactly a non-empty name: category falls back to `other` and
  /// location to the session's, so the name is the only field OFF can leave
  /// genuinely missing.
  Future<void> _autoAddFromLookup(
    int generation,
    String barcode,
    OffLookupResult lookup, {
    DateTime? now,
  }) async {
    final product = lookup.product;
    final offTag = product.offCategoryTag;
    final categoryId =
        (offTag == null ? null : categoryIdForOffTag(offTag)) ??
        BuiltInCategoryIds.other;
    final locationId = _resolveLocationId(categoryId);
    final name = product.name.trim();
    final notice = lookup.isStale ? ScanLookupNotice.stale : null;

    _update(
      (s) => s.copyWith(
        draftName: name,
        draftBrand: product.brand,
        clearDraftBrand: product.brand == null,
        draftCategoryId: categoryId,
        draftLocationId: locationId,
        lookupNotice: notice,
        clearLookupNotice: notice == null,
      ),
    );

    if (name.isEmpty) {
      _update((s) => s.copyWith(step: ScanStep.needsInfo));
      return;
    }

    final created = await _insertLot(
      name: name,
      brand: product.brand,
      barcode: barcode,
      categoryId: categoryId,
      locationId: locationId,
      quantity: 1,
      unit: _state.draftUnit,
      // The pending date, if any, is applied here rather than by a follow-up
      // update: one write instead of two, and the lot is never briefly
      // visible without the date the user already provided.
      expiryDate: _floatingPendingDate,
      now: now,
    );
    if (generation != _generation) {
      return;
    }
    if (created == null) {
      _update((s) => s.copyWith(step: ScanStep.needsInfo));
      return;
    }

    _focusOn(
      ScanFocus(item: created, createdInSession: true),
      step: ScanStep.focused,
    );
    _update(
      (s) => s.copyWith(
        candidates: [created],
        clearPendingDate: true,
        lastCommit: ScanCommit(
          kind: ScanCommitKind.added,
          item: created,
          amount: created.quantity,
        ),
      ),
    );
  }

  /// The category's default location, else the session's last one, else the
  /// fridge (built in, never deleted): the first of them that is still live.
  String _resolveLocationId(String categoryId) =>
      _liveLocation(defaultLocationIdForCategory(categoryId)) ??
      _liveLocation(_sessionLocationId) ??
      BuiltInLocationIds.fridge;

  /// The pending date a newly inserted lot may carry: only a floating one.
  ///
  /// A bound date belongs to a lot that already exists (see
  /// [ScanSessionState.pendingDateItemId]); copying it into a new lot is the
  /// same misattribution as writing it onto another existing one.
  DateTime? get _floatingPendingDate =>
      _state.hasFloatingPendingDate ? _state.pendingDate : null;

  void _focusOn(ScanFocus focus, {required ScanStep step}) {
    _sessionLocationId = focus.item.locationId;
    _update(
      (s) => s.copyWith(
        step: step,
        focus: focus,
        // The "date saved" mark belongs to one lot: keep it only while the
        // focus stays on that same lot.
        clearDateConfirmation: s.lastDateConfirmation?.itemId != focus.item.id,
        // So does a bound pending date: once the focus leaves its lot it is
        // dropped, not handed to the lot now in focus.
        clearPendingDate:
            s.pendingDateItemId != null && s.pendingDateItemId != focus.item.id,
      ),
    );
  }

  /// Source of [ScanDateConfirmation.serial].
  int _dateConfirmationSerial = 0;

  // ------------------------------------------------------------------- date

  /// Runs OCR on the photo at [imagePath] and, if [ExpiryDateParser] finds a
  /// plausible date in the text, routes it like any other recognized date.
  ///
  /// The single copy of what used to be duplicated byte for byte between
  /// `ScanAddController` and `ScanExpiryController`.
  ///
  /// Never throws: a capture/recognition failure and a "no date in the text"
  /// both report a [ScanExpiryOcrNotice] and change nothing else, leaving the
  /// user to enter the date by hand.
  ///
  /// [forItemId] is the lot the photo was taken for (see [onDateRecognized]);
  /// when omitted it is the lot in focus *now*, before the recognition's
  /// `await` gives a new barcode the chance to move the focus elsewhere.
  Future<void> recognizeExpiryDate(
    String imagePath, {
    DateTime? now,
    String? forItemId,
  }) async {
    final target = forItemId ?? _state.focus?.item.id;
    _update((s) => s.copyWith(isRecognizingText: true, clearOcrNotice: true));

    final result = await _textRecognitionService.recognizeText(imagePath);
    switch (result) {
      case Success<String>(:final value):
        final match = _parser.parse(value, now: now);
        if (match == null) {
          _update(
            (s) => s.copyWith(
              isRecognizingText: false,
              ocrNotice: ScanExpiryOcrNotice.noDateRecognized,
            ),
          );
          return;
        }
        _update((s) => s.copyWith(isRecognizingText: false));
        await onDateRecognized(
          match.date,
          granularity: match.granularity,
          now: now,
          forItemId: target,
        );
      case FailureResult<String>():
        _update(
          (s) => s.copyWith(
            isRecognizingText: false,
            ocrNotice: ScanExpiryOcrNotice.captureFailed,
          ),
        );
    }
  }

  /// Routes a recognized (or manually entered) expiry date.
  ///
  /// [forItemId] is the lot the date was entered *for*: the one in focus when
  /// the user opened the dialog or took the photo. The UI passes it because
  /// entering a date takes time during which the camera keeps reading — the
  /// same package still in frame is re-accepted after [rescanWindow], another
  /// one may pass by — and each accepted read moves the focus. When omitted
  /// it is the lot in focus now.
  ///
  /// - With a target that is the focus, the date is written to it straight
  ///   away, bound to it while the write is in flight.
  /// - With a target that is no longer the focus, the date is still written
  ///   onto the target — the lot the user meant — and never onto the lot now
  ///   in focus (see [_writeDateOffFocus]).
  /// - With no target at all (nothing was in focus) the date is held as a
  ///   **floating** [ScanSessionState.pendingDate] and applied to the first
  ///   focus that appears (ADR-10) — which is what makes "scan the barcode,
  ///   then the date" work even though the lookup and the insert have not
  ///   finished by the time the user turns the package around.
  Future<void> onDateRecognized(
    DateTime date, {
    ExpiryDateGranularity granularity = ExpiryDateGranularity.day,
    DateTime? now,
    String? forItemId,
  }) async {
    final focusId = _state.focus?.item.id;
    final target = forItemId ?? focusId;
    if (target != null && target != focusId) {
      await _writeDateOffFocus(target, date, now: now);
      return;
    }
    _update(
      (s) => s.copyWith(
        pendingDate: date,
        pendingDateGranularity: granularity,
        // Bound to the focus when there is one, floating otherwise; see
        // [ScanSessionState.pendingDateItemId] for why the two must differ.
        pendingDateItemId: target,
        clearOcrNotice: true,
        clearError: true,
      ),
    );
    if (target == null) {
      return;
    }
    await _drainPendingDate(_generation, now: now);
  }

  /// Writes [ScanSessionState.pendingDate] onto the focused lot and clears it.
  ///
  /// # The date never changes lot
  ///
  /// The date is bound to the focused lot *before* the `await`, so for as
  /// long as the write is in flight nothing else — a new barcode's first
  /// focus, an auto-add, `AGGIUNGI` — can mistake it for a floating date and
  /// take it. A date already bound to another lot is not written at all.
  ///
  /// On failure the date stays pending, bound to this lot, so focusing the
  /// same lot again retries it rather than the user's input vanishing with
  /// an error message. It does **not** carry to the next focus: [_focusOn]
  /// and [onBarcodeDetected] drop a bound date the moment the focus leaves
  /// its lot. (The previous rule — "a failed write leaves the date pending
  /// for the next focus" — was the misattribution itself.)
  ///
  /// A stale completion (a new barcode was accepted meanwhile) touches
  /// nothing but `isSaving`: [onBarcodeDetected] already dropped the bound
  /// date, and any date pending now is a newer one this write must not
  /// clear.
  Future<void> _drainPendingDate(int generation, {DateTime? now}) async {
    final date = _state.pendingDate;
    final focus = _state.focus;
    if (date == null || focus == null) {
      return;
    }
    final target = focus.item.id;
    final boundTo = _state.pendingDateItemId;
    if (boundTo != null && boundTo != target) {
      // Unreachable through the public API ([_focusOn] drops such a date);
      // kept so a future caller cannot reintroduce the migration.
      return;
    }

    _update(
      (s) => s.copyWith(
        isSaving: true,
        clearError: true,
        pendingDateItemId: target,
      ),
    );
    final result = await _inventoryActions.setExpiry(target, date, now: now);
    if (generation != _generation) {
      _update((s) => s.copyWith(isSaving: false));
      return;
    }

    switch (result) {
      case Success<ProductItem>(:final value):
        _recordDateWritten(value, date, endsSaving: true);
      case FailureResult<ProductItem>(:final failure):
        _update(
          (s) => s.copyWith(isSaving: false, errorMessage: failure.message),
        );
    }
  }

  /// Writes [date] onto [itemId], a lot the date was entered for but that is
  /// no longer in focus (the camera moved the focus while the user was
  /// entering it).
  ///
  /// Deliberately outside [ScanSessionState.pendingDate] and `isSaving`: the
  /// panel now shows another lot, whose verbs and expiry slot this write has
  /// nothing to do with. Written onto the intended lot rather than dropped,
  /// because the user did choose a date for it and dropping it would be a
  /// silent loss they have no way to notice.
  Future<void> _writeDateOffFocus(
    String itemId,
    DateTime date, {
    DateTime? now,
  }) async {
    final generation = _generation;
    _update((s) => s.copyWith(clearOcrNotice: true, clearError: true));
    final result = await _inventoryActions.setExpiry(itemId, date, now: now);
    if (generation != _generation) {
      return;
    }
    switch (result) {
      case Success<ProductItem>(:final value):
        _recordDateWritten(value, date, endsSaving: false);
      case FailureResult<ProductItem>(:final failure):
        _update((s) => s.copyWith(errorMessage: failure.message));
    }
  }

  /// Reflects a successful write of [date] onto [written] in the state.
  ///
  /// Everything is keyed on [written]'s id, never on "the focus" captured
  /// before the write: the focus may have moved to another lot of the same
  /// product meanwhile, and must neither jump back nor be shown a
  /// confirmation that belongs to a different lot. The pending date is
  /// cleared only if it is still the very date written, bound to that lot —
  /// a newer one entered during the write is left alone.
  void _recordDateWritten(
    ProductItem written,
    DateTime date, {
    required bool endsSaving,
  }) {
    _update((s) {
      final onFocus = s.focus?.item.id == written.id;
      final settlesPending =
          s.pendingDate == date && s.pendingDateItemId == written.id;
      // `null` in copyWith means "unchanged", not "clear".
      return s.copyWith(
        isSaving: endsSaving ? false : null,
        focus: onFocus ? s.focus!.withItem(written) : null,
        candidates: _replaceCandidate(s.candidates, written),
        clearPendingDate: settlesPending,
        lastDateConfirmation: onFocus
            ? ScanDateConfirmation(
                itemId: written.id,
                date: date,
                serial: ++_dateConfirmationSerial,
              )
            : null,
      );
    });
  }

  /// Clears a pending date the user decided against, so it does not silently
  /// attach itself to whatever they scan next.
  void discardPendingDate() =>
      _update((s) => s.copyWith(clearPendingDate: true));

  // -------------------------------------------------------------- stepper

  /// Sets the stepper value, floored at 1 (a verb that moves zero units is
  /// not a smaller action, it is no action, and `consume` rejects it).
  void setQuantity(double quantity) =>
      _update((s) => s.copyWith(quantity: quantity < 1 ? 1 : quantity));

  /// Increments the stepper by one.
  void incrementQuantity() => setQuantity(_state.quantity + 1);

  /// Decrements the stepper by one, not below 1.
  void decrementQuantity() => setQuantity(_state.quantity - 1);

  // ------------------------------------------------------------------ verbs

  /// Puts [item] in focus, e.g. because the user picked it from the lots
  /// shown in [ScanStep.choosing]. Applies a date left pending.
  ///
  /// The focus is *not* marked as created in this session: the lot predates
  /// the session, so `AGGIUNGI` on it must still create a separate lot for
  /// what is a separate purchase.
  Future<void> focusOnExisting(ProductItem item, {DateTime? now}) async {
    _focusOn(ScanFocus(item: item), step: ScanStep.focused);
    await _drainPendingDate(_generation, now: now);
  }

  /// The `AGGIUNGI` verb.
  ///
  /// Creates a **new lot**, because a new purchase carries an expiry date of
  /// its own — unless the lot in focus is one this same session created, in
  /// which case the press means "one more of these" and the existing lot's
  /// quantity is increased instead. That distinction is
  /// [ScanFocus.createdInSession], and it is the whole of the deduplication
  /// rule: without it, holding the button would leave a trail of one-unit
  /// lots; with it applied too eagerly (to any lot with this barcode), a
  /// second purchase would be silently folded into an older package and
  /// inherit its expiry date.
  ///
  /// Repeated presses on the same focus **coalesce** into a single
  /// [ScanCommit], so the snackbar reads "3 added" and one ANNULLA undoes all
  /// three, rather than three snackbars each undoing a third of the action.
  ///
  /// Ignored while another mutation is in flight, so a double tap cannot
  /// commit twice.
  Future<ProductItem?> addOne({DateTime? now}) async {
    if (_state.isSaving) {
      return null;
    }
    final amount = _state.quantity;
    final focus = _state.focus;

    if (focus != null && focus.createdInSession) {
      return _increaseFocusedLot(focus, amount, now: now);
    }
    return _addNewLot(amount, now: now);
  }

  Future<ProductItem?> _increaseFocusedLot(
    ScanFocus focus,
    double amount, {
    DateTime? now,
  }) async {
    final generation = _generation;
    final before = focus.item;
    _update((s) => s.copyWith(isSaving: true, clearError: true));

    final result = await _inventoryActions.update(
      before.id,
      ProductItemChanges(quantity: before.quantity + amount),
      now: now,
    );
    if (generation != _generation) {
      _update((s) => s.copyWith(isSaving: false));
      return null;
    }

    switch (result) {
      case Success<ProductItem>(:final value):
        _update(
          (s) => s.copyWith(
            isSaving: false,
            step: ScanStep.focused,
            focus: focus.withItem(value),
            candidates: _replaceCandidate(s.candidates, value),
            lastCommit: _coalesce(
              s.lastCommit,
              ScanCommit(
                kind: ScanCommitKind.increased,
                item: value,
                amount: amount,
                // The quantity to restore is the one from *before this run of
                // presses*, not before this press: coalescing three "+1"s has
                // to undo to the starting quantity, not to the second-to-last
                // one.
                previousQuantity: before.quantity,
              ),
            ),
          ),
        );
        return value;
      case FailureResult<ProductItem>(:final failure):
        _update(
          (s) => s.copyWith(isSaving: false, errorMessage: failure.message),
        );
        return null;
    }
  }

  Future<ProductItem?> _addNewLot(double amount, {DateTime? now}) async {
    final generation = _generation;
    // Everything but the expiry date is cloned from the lot already in the
    // inventory: the product is the same product, only the package is new.
    // That is what lets `choosing` show no form at all.
    final template = _state.focus?.item ?? _state.candidates.firstOrNull;
    final name = template?.name ?? _state.draftName.trim();
    // The template's category and location only while they are live: a
    // clone of a lot left in a deleted one goes where a new product would.
    final categoryId =
        _liveCategory(template?.categoryId) ??
        _liveCategory(_state.draftCategoryId) ??
        BuiltInCategoryIds.other;
    final locationId =
        _liveLocation(template?.locationId) ??
        _liveLocation(_state.draftLocationId) ??
        _resolveLocationId(categoryId);

    _update((s) => s.copyWith(isSaving: true, clearError: true));
    final created = await _insertLot(
      name: name,
      brand: template?.brand ?? _state.draftBrand,
      barcode: _state.barcode,
      categoryId: categoryId,
      locationId: locationId,
      quantity: amount,
      unit: template?.unit ?? _state.draftUnit,
      expiryDate: _floatingPendingDate,
      now: now,
    );
    if (generation != _generation) {
      _update((s) => s.copyWith(isSaving: false));
      return null;
    }
    if (created == null) {
      return null;
    }

    _focusOn(
      ScanFocus(item: created, createdInSession: true),
      step: ScanStep.focused,
    );
    _update(
      (s) => s.copyWith(
        isSaving: false,
        candidates: FefoOrdering.sorted([...s.candidates, created]),
        clearPendingDate: true,
        lastCommit: ScanCommit(
          kind: ScanCommitKind.added,
          item: created,
          amount: amount,
        ),
      ),
    );
    return created;
  }

  /// Inserts a lot, reporting a failure on [ScanSessionState.errorMessage]
  /// and returning `null` rather than throwing. Does not touch `isSaving`:
  /// callers own that, since some of them wrap more than this one write.
  Future<ProductItem?> _insertLot({
    required String name,
    required String? brand,
    required String? barcode,
    required String categoryId,
    required String locationId,
    required double quantity,
    required String unit,
    required DateTime? expiryDate,
    DateTime? now,
  }) async {
    final result = await _inventoryActions.add(
      NewProductItem(
        name: name,
        brand: (brand?.trim().isEmpty ?? true) ? null : brand!.trim(),
        barcode: barcode,
        categoryId: categoryId,
        locationId: locationId,
        quantity: quantity,
        unit: unit,
        expiryDate: expiryDate,
      ),
      now: now,
    );
    switch (result) {
      case Success<ProductItem>(:final value):
        return value;
      case FailureResult<ProductItem>(:final failure):
        _update(
          (s) => s.copyWith(isSaving: false, errorMessage: failure.message),
        );
        return null;
    }
  }

  /// The `TOGLI` verb: consumes from the FEFO lot — the one expiring first,
  /// undated lots last — via [InventoryActions.consume].
  ///
  /// The amount is [ScanSessionState.consumableQuantity], i.e. the stepper
  /// clamped to that lot's own quantity, so one press touches exactly one lot
  /// and the undo stays a single-row operation (ADR-10). Emptying the lot and
  /// wanting more means pressing again, which then targets the next lot.
  ///
  /// Returns the resulting [ConsumeOutcome] so the caller can show a
  /// snackbar; the same information is also on [ScanSessionState.lastCommit],
  /// which is what [undoLastCommit] reads.
  Future<ConsumeOutcome?> removeOne({DateTime? now}) async {
    if (_state.isSaving) {
      return null;
    }
    final lot = _state.fefoLot;
    final amount = _state.consumableQuantity;
    if (lot == null || amount <= 0) {
      return null;
    }

    final generation = _generation;
    _update((s) => s.copyWith(isSaving: true, clearError: true));
    final result = await _inventoryActions.consume(lot.id, amount, now: now);
    if (generation != _generation) {
      _update((s) => s.copyWith(isSaving: false));
      return null;
    }

    switch (result) {
      case Success<ConsumeOutcome>(:final value):
        _applyConsumeOutcome(value, amount);
        return value;
      case FailureResult<ConsumeOutcome>(:final failure):
        _update(
          (s) => s.copyWith(isSaving: false, errorMessage: failure.message),
        );
        return null;
    }
  }

  void _applyConsumeOutcome(ConsumeOutcome outcome, double amount) {
    final after = outcome.after;
    if (after == null) {
      // The lot is gone. Dropping the focus rather than keeping a tombstone
      // in it matters: a date recognized next must not be written onto a
      // deleted row, where it would succeed silently and be invisible.
      final remaining = _state.candidates
          .where((item) => item.id != outcome.before.id)
          .toList();
      _update(
        (s) => s.copyWith(
          isSaving: false,
          step: remaining.isEmpty ? ScanStep.hunting : ScanStep.choosing,
          candidates: remaining,
          clearFocus: true,
          clearDateConfirmation: true,
          quantity: 1,
          lastCommit: ScanCommit(
            kind: ScanCommitKind.consumedFully,
            item: outcome.before,
            amount: amount,
          ),
        ),
      );
      return;
    }
    _update(
      (s) => s.copyWith(
        isSaving: false,
        step: ScanStep.choosing,
        candidates: _replaceCandidate(s.candidates, after),
        // The focus, if it was this lot, follows it; otherwise it is left
        // alone. `TOGLI` acts on the FEFO head, which need not be the lot the
        // user last touched.
        focus: s.focus?.item.id == after.id ? s.focus!.withItem(after) : null,
        clearDateConfirmation: s.focus?.item.id != after.id,
        lastCommit: ScanCommit(
          kind: ScanCommitKind.consumedPartially,
          item: after,
          amount: amount,
          previousQuantity: outcome.before.quantity,
        ),
      ),
    );
  }

  // ------------------------------------------------------------------- undo

  /// Undoes [ScanSessionState.lastCommit], honouring ADR-09's two branches:
  /// a lot that was emptied is restored with
  /// [InventoryActions.undoRemove], everything else has its quantity written
  /// back with [InventoryActions.update] — and a lot this session added is
  /// simply removed again.
  ///
  /// The quantities come from the commit record, captured when the mutation
  /// returned, never from a fresh read: by now the row may have changed, and
  /// re-reading it would undo to the wrong value.
  ///
  /// Returns whether the undo succeeded. Clears the commit either way, so an
  /// undo cannot be applied twice — a second application of "restore quantity
  /// 3" is harmless, but a second "remove the lot I added" would delete a lot
  /// the user meanwhile recreated.
  Future<bool> undoLastCommit({DateTime? now}) async {
    final commit = _state.lastCommit;
    if (commit == null) {
      return false;
    }

    _update((s) => s.copyWith(isSaving: true, clearError: true));
    final Result<Object?> result = switch (commit.kind) {
      ScanCommitKind.added => await _inventoryActions.remove(
        commit.item.id,
        now: now,
      ),
      ScanCommitKind.consumedFully => await _inventoryActions.undoRemove(
        commit.item.id,
        now: now,
      ),
      ScanCommitKind.increased ||
      ScanCommitKind.consumedPartially => await _inventoryActions.update(
        commit.item.id,
        ProductItemChanges(quantity: commit.previousQuantity),
        now: now,
      ),
    };

    final succeeded = result.isSuccess;
    _update(
      (s) => s.copyWith(
        isSaving: false,
        clearLastCommit: true,
        errorMessage: succeeded
            ? null
            : (result is FailureResult<Object?>
                  ? result.failure.message
                  : null),
        clearError: succeeded,
      ),
    );
    if (succeeded) {
      await _refreshCandidates();
    }
    return succeeded;
  }

  /// Re-reads the lots for the current barcode after an undo, since an undo
  /// can create, delete or resize a row and the cached list would otherwise
  /// disagree with the database.
  ///
  /// This is the one place a re-read is right: it happens *after* the write,
  /// to display the truth, not before one, to decide what to write.
  Future<void> _refreshCandidates() async {
    final barcode = _state.barcode;
    if (barcode == null) {
      return;
    }
    final generation = _generation;
    final lots = FefoOrdering.sorted(
      await _productItems.findByBarcode(barcode),
    );
    if (generation != _generation) {
      return;
    }
    final focusId = _state.focus?.item.id;
    final stillThere = lots.where((item) => item.id == focusId).firstOrNull;
    _update(
      (s) => s.copyWith(
        candidates: lots,
        step: lots.isEmpty ? ScanStep.hunting : s.step,
        focus: stillThere == null ? null : s.focus!.withItem(stillThere),
        clearFocus: stillThere == null,
        clearDateConfirmation: stillThere == null,
      ),
    );
  }

  // ------------------------------------------------------------ needs info

  /// Sets the name for the lot [ScanStep.needsInfo] is waiting on.
  void updateDraftName(String name) =>
      _update((s) => s.copyWith(draftName: name, clearError: true));

  /// Sets the brand for the lot being created (`ScanProductCard`'s brand
  /// field, expanded behind `Dettagli ›`). Open Food Facts prefills this when
  /// it reports one; the user can still edit or add it by hand.
  void updateDraftBrand(String brand) => _update(
    (s) => s.copyWith(draftBrand: brand, clearDraftBrand: brand.isEmpty),
  );

  /// Selects the category for the lot being created, adopting its default
  /// location when the draft has none yet.
  void selectDraftCategory(String categoryId) => _update(
    (s) => s.copyWith(
      draftCategoryId: categoryId,
      draftLocationId:
          s.draftLocationId ??
          _liveLocation(defaultLocationIdForCategory(categoryId)),
    ),
  );

  /// Selects the location for the lot being created.
  void selectDraftLocation(String locationId) =>
      _update((s) => s.copyWith(draftLocationId: locationId));

  /// Sets the unit for the lot being created.
  void updateDraftUnit(String unit) =>
      _update((s) => s.copyWith(draftUnit: unit));

  /// Commits the [ScanStep.needsInfo] draft, creating the lot the auto-add
  /// could not.
  ///
  /// Returns the created lot, or `null` when the draft is still incomplete
  /// (an empty name) or the insert failed — in both cases
  /// [ScanSessionState.errorMessage] explains why, since
  /// [InventoryActions.add] already produces user-presentable text.
  Future<ProductItem?> commitDraft({DateTime? now}) async {
    if (_state.isSaving) {
      return null;
    }
    final generation = _generation;
    final categoryId =
        _liveCategory(_state.draftCategoryId) ?? BuiltInCategoryIds.other;
    final locationId =
        _liveLocation(_state.draftLocationId) ?? _resolveLocationId(categoryId);

    _update((s) => s.copyWith(isSaving: true, clearError: true));
    final created = await _insertLot(
      name: _state.draftName.trim(),
      brand: _state.draftBrand,
      barcode: _state.barcode,
      categoryId: categoryId,
      locationId: locationId,
      quantity: _state.quantity,
      unit: _state.draftUnit,
      expiryDate: _floatingPendingDate,
      now: now,
    );
    if (generation != _generation) {
      _update((s) => s.copyWith(isSaving: false));
      return null;
    }
    if (created == null) {
      return null;
    }

    _focusOn(
      ScanFocus(item: created, createdInSession: true),
      step: ScanStep.focused,
    );
    _update(
      (s) => s.copyWith(
        isSaving: false,
        candidates: [created],
        clearPendingDate: true,
        lastCommit: ScanCommit(
          kind: ScanCommitKind.added,
          item: created,
          amount: created.quantity,
        ),
      ),
    );
    return created;
  }

  // ------------------------------------------------------------------ misc

  /// Returns to [ScanStep.hunting] for the next product, keeping the session's
  /// remembered location (and, deliberately, the debounce timestamps: the
  /// user resetting the panel has not put the package down, so the code still
  /// in frame must not immediately re-trigger).
  void reset() {
    _update((s) => ScanSessionState(intent: s.intent, draftUnit: s.draftUnit));
  }

  static List<ProductItem> _replaceCandidate(
    List<ProductItem> candidates,
    ProductItem updated,
  ) {
    final replaced = [
      for (final item in candidates)
        if (item.id == updated.id) updated else item,
    ];
    return FefoOrdering.sorted(replaced);
  }

  /// Merges [next] into [previous] when both are presses of `AGGIUNGI` on the
  /// same lot, so a run of N taps is one undoable action reading "N added".
  ///
  /// # Why the merged kind is not simply [next]'s
  ///
  /// The first press on a lot this session did not yet own **creates** it
  /// ([ScanCommitKind.added]); every press after that **increases** it
  /// ([ScanCommitKind.increased]). Taking the last press's kind would make the
  /// undo of "tapped +3 times" restore the quantity to 1 — leaving behind a
  /// one-unit lot the user never asked for, created by a press they just
  /// undid. So a run that *began* with a creation stays [ScanCommitKind.added]
  /// however long it grows, and its undo removes the lot outright, which is
  /// the only outcome that returns the inventory to where the run found it.
  ///
  /// Conversely, when the run began on a pre-existing lot the merged commit
  /// keeps the **oldest** [ScanCommit.previousQuantity], so the undo reaches
  /// back past the whole run rather than to the second-to-last press.
  static ScanCommit _coalesce(ScanCommit? previous, ScanCommit next) {
    if (previous == null || previous.item.id != next.item.id) {
      return next;
    }
    final isAddRun =
        (previous.kind == ScanCommitKind.added ||
            previous.kind == ScanCommitKind.increased) &&
        next.kind == ScanCommitKind.increased;
    if (!isAddRun) {
      return next;
    }
    final startedByCreating = previous.kind == ScanCommitKind.added;
    return ScanCommit(
      kind: startedByCreating ? ScanCommitKind.added : next.kind,
      item: next.item,
      amount: previous.amount + next.amount,
      previousQuantity: startedByCreating
          ? null
          : (previous.previousQuantity ?? next.previousQuantity),
    );
  }

  @override
  void dispose() {
    // The subscription this controller opened is the one it closes. The flow
    // this replaces leaked it (see the class doc comment).
    unawaited(_detections?.cancel());
    _detections = null;
    super.dispose();
  }
}
