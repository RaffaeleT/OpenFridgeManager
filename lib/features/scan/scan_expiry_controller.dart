import 'package:flutter/foundation.dart';

import '../../core/result.dart';
import '../../data/ocr/expiry_date_parser.dart';
import '../../data/ocr/text_recognition_service.dart';
import '../../domain/entities/entities.dart';
import '../../domain/repositories/product_items_repository.dart';
import '../../domain/services/inventory_actions.dart';
import 'scan_expiry_state.dart';

/// Drives the "recognize expiry date" scan flow (the calendar FAB).
///
/// # How the product to update is identified
///
/// The expiry FAB is reachable from anywhere in the app (see the FAB stack),
/// not from a specific product's detail page, so there is no product id
/// available up front. This controller resolves it the same way the "add"
/// flow already resolves *product data*: from the scanned **barcode**,
/// reusing the barcode-scanning camera already wired into [ScanPage] rather
/// than requiring a new capture mode or a router parameter. Concretely: the
/// user scans the barcode printed on the same package whose date they want
/// to record, [ProductItemsRepository.findByBarcode] resolves it to the
/// existing [ProductItem] (chosen as the simplest option that needs no
/// change to the router or the scan shell's camera/barcode-detection code,
/// both out of this task's scope), and:
/// - **zero matches**: [ScanExpiryProductNotice.productNotFound] is
///   reported; there is nothing to update.
/// - **exactly one match**: that product becomes [ScanExpiryState.product].
/// - **more than one match** (the same barcode was scanned for more than one
///   inventory item, e.g. two identical yogurts bought separately):
///   [ScanExpiryProductNotice.ambiguousProduct] is reported rather than
///   guessing which one the user means.
///
/// # OCR
///
/// Once a photo of the expiry print is available (see [recognizeExpiryDate]),
/// [TextRecognitionService] reads its text and [ExpiryDateParser] extracts a
/// date, which prefills [ScanExpiryState.expiryDate]. The user can accept it
/// as-is or correct it with the datepicker before [save] applies it via
/// [InventoryActions.setExpiry]. If OCR finds no plausible date, the
/// datepicker is simply left for the user to fill in manually — never a
/// crash, per the flow's explicit requirement.
class ScanExpiryController extends ChangeNotifier {
  /// Creates a controller backed by [_productItemsRepository],
  /// [_inventoryActions], [_textRecognitionService] and [_parser].
  ScanExpiryController({
    required this._productItemsRepository,
    required this._inventoryActions,
    required this._textRecognitionService,
    this._parser = const ExpiryDateParser(),
  });

  final ProductItemsRepository _productItemsRepository;
  final InventoryActions _inventoryActions;
  final TextRecognitionService _textRecognitionService;
  final ExpiryDateParser _parser;

  ScanExpiryState _state = const ScanExpiryState();

  /// The current flow state.
  ScanExpiryState get state => _state;

  void _update(ScanExpiryState Function(ScanExpiryState) transform) {
    _state = transform(_state);
    notifyListeners();
  }

  /// Resolves [barcode] to the product this flow will update.
  ///
  /// Ignored while a resolution is already in flight, mirroring
  /// `ScanAddController.onBarcodeDetected`'s debounce-during-lookup contract.
  Future<void> onBarcodeDetected(String barcode) async {
    if (_state.isResolvingProduct) {
      return;
    }
    _update(
      (s) => s.copyWith(
        barcode: barcode,
        isResolvingProduct: true,
        clearProduct: true,
        clearProductNotice: true,
      ),
    );

    final matches = await _productItemsRepository.findByBarcode(barcode);
    if (matches.isEmpty) {
      _update(
        (s) => s.copyWith(
          isResolvingProduct: false,
          productNotice: ScanExpiryProductNotice.productNotFound,
        ),
      );
      return;
    }
    if (matches.length > 1) {
      _update(
        (s) => s.copyWith(
          isResolvingProduct: false,
          productNotice: ScanExpiryProductNotice.ambiguousProduct,
        ),
      );
      return;
    }
    _update(
      (s) => s.copyWith(product: matches.single, isResolvingProduct: false),
    );
  }

  /// Runs OCR + [ExpiryDateParser] on the photo at [imagePath] and, if a
  /// plausible date is found, prefills [ScanExpiryState.expiryDate] with it.
  ///
  /// Never throws and never leaves the datepicker in an inconsistent state:
  /// a capture/recognition failure or "no date found" both simply report a
  /// [ScanExpiryOcrNotice] and leave [ScanExpiryState.expiryDate] as it was
  /// (`null` on a first attempt), for the user to fill in manually.
  Future<void> recognizeExpiryDate(String imagePath, {DateTime? now}) async {
    _update((s) => s.copyWith(isRecognizingText: true, clearOcrNotice: true));

    final result = await _textRecognitionService.recognizeText(imagePath);
    switch (result) {
      case Success<String>(:final value):
        _applyRecognizedText(value, now: now);
      case FailureResult<String>():
        _update(
          (s) => s.copyWith(
            isRecognizingText: false,
            ocrNotice: ScanExpiryOcrNotice.captureFailed,
          ),
        );
    }
  }

  void _applyRecognizedText(String text, {DateTime? now}) {
    final match = _parser.parse(text, now: now);
    if (match == null) {
      _update(
        (s) => s.copyWith(
          isRecognizingText: false,
          ocrNotice: ScanExpiryOcrNotice.noDateRecognized,
        ),
      );
      return;
    }
    _update(
      (s) => s.copyWith(
        isRecognizingText: false,
        recognizedDate: match.date,
        recognizedGranularity: match.granularity,
        expiryDate: match.date,
      ),
    );
  }

  /// Sets the expiry date shown in the datepicker, overriding any
  /// OCR-recognized value (the user correcting a misread, or filling it in
  /// manually when OCR found nothing).
  void setExpiryDate(DateTime date) =>
      _update((s) => s.copyWith(expiryDate: date));

  /// Saves [ScanExpiryState.expiryDate] onto [ScanExpiryState.product] via
  /// [InventoryActions.setExpiry].
  ///
  /// Returns the updated [ProductItem] on success, `null` on failure (no
  /// product resolved yet, or the update itself failed); on failure,
  /// [ScanExpiryState.saveError] carries a user-presentable message.
  Future<ProductItem?> save({DateTime? now}) async {
    final product = _state.product;
    if (product == null) {
      _update((s) => s.copyWith(saveError: 'No product selected to update.'));
      return null;
    }

    _update((s) => s.copyWith(isSaving: true, clearSaveError: true));
    final result = await _inventoryActions.setExpiry(
      product.id,
      _state.expiryDate,
      now: now,
    );

    switch (result) {
      case Success<ProductItem>(:final value):
        _update((s) => s.copyWith(isSaving: false, savedProduct: value));
        return value;
      case FailureResult<ProductItem>(:final failure):
        _update((s) => s.copyWith(isSaving: false, saveError: failure.message));
        return null;
    }
  }
}
