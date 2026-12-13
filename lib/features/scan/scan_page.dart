import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/entities.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/undo_snack_bar.dart';
import '../settings/settings_providers.dart';
import 'camera/barcode_scanner.dart';
import 'camera/expiry_photo_capture.dart';
import 'scan_providers.dart';
import 'scan_session_controller.dart';
import 'scan_session_state.dart';
import 'widgets/scan_camera_section.dart';
import 'widgets/scan_focus_panel.dart';

/// The single, mode-less scan screen (ADR-10), started from either FAB in
/// [FabStack] and routed as `/scan?intent=add|remove`.
///
/// Layout: the top half is the camera preview with a focus rectangle (see
/// [ScanCameraSection]); the bottom half is [ScanFocusPanel], which renders
/// whatever [ScanSessionState.step] the system has routed the recognized
/// barcode/date to.
///
/// # Ownership of the barcode subscription
///
/// Unlike the three flows this replaces, this page never subscribes to
/// [BarcodeScanner.detections] itself: [ScanSessionController] owns that
/// subscription for its own lifetime (see its class doc comment for why —
/// `_lastHandledBarcode` here was one of the two defects ADR-10 fixes by
/// construction rather than by patching an instance of it).
class ScanPage extends ConsumerStatefulWidget {
  /// Creates the scan page for [intent].
  const ScanPage({required this.intent, super.key});

  /// Which verb the panel leads with (see [ScanIntent]).
  final ScanIntent intent;

  @override
  ConsumerState<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends ConsumerState<ScanPage>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(barcodeScannerProvider).start();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final scanner = ref.read(barcodeScannerProvider);
    switch (state) {
      case AppLifecycleState.resumed:
        scanner.resume();
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        scanner.pause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scanner = ref.watch(barcodeScannerProvider);
    // `scanner` is stable across rebuilds (it comes from a provider), and
    // `createExpiryPhotoCapture` is purely a function of `scanner`: it holds
    // no state of its own beyond a throwaway `ImagePicker()`, so rebuilding it
    // on every build is safe (see its doc comment).
    final capturePhoto = createExpiryPhotoCapture(scanner: scanner);
    final controllerAsync = ref.watch(
      scanSessionControllerProvider(widget.intent),
    );
    final categoriesAsync = ref.watch(watchCategoriesProvider);
    final locationsAsync = ref.watch(watchLocationsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navScan)),
      body: controllerAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text('$error')),
        data: (controller) => ListenableBuilder(
          listenable: controller,
          builder: (context, _) => _ScanSessionBody(
            scanner: scanner,
            controller: controller,
            capturePhoto: capturePhoto,
            categories: categoriesAsync.value ?? const <ProductCategory>[],
            locations: locationsAsync.value ?? const <StorageLocation>[],
          ),
        ),
      ),
    );
  }
}

/// The camera/panel split plus the undo snackbar, rebuilt on every
/// [ScanSessionController] change.
class _ScanSessionBody extends StatefulWidget {
  const _ScanSessionBody({
    required this.scanner,
    required this.controller,
    required this.capturePhoto,
    required this.categories,
    required this.locations,
  });

  final BarcodeScanner scanner;
  final ScanSessionController controller;
  final Future<String?> Function() capturePhoto;
  final List<ProductCategory> categories;
  final List<StorageLocation> locations;

  @override
  State<_ScanSessionBody> createState() => _ScanSessionBodyState();
}

class _ScanSessionBodyState extends State<_ScanSessionBody> {
  /// The commit last shown by a snackbar, so a coalesced commit (same
  /// item/kind run) updates the snackbar already on screen instead of
  /// stacking a second one (see [ScanSessionController]'s `_coalesce` doc
  /// comment: the verb *is* the commit, so every `addOne`/`removeOne`/
  /// `commitDraft` call reaches here, coalesced or not).
  ScanCommit? _lastShownCommit;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(covariant _ScanSessionBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  /// Schedules [_maybeShowCommitSnackBar] for after the current frame.
  ///
  /// [ScaffoldMessengerState.showSnackBar] throws if called while a widget is
  /// building, and this listener fires synchronously from
  /// [ScanSessionController.notifyListeners] — reached from inside `build`
  /// itself whenever the *parent* [ListenableBuilder] (in [ScanPage]) is what
  /// rebuilds this widget in response to the very same notification. A
  /// post-frame callback moves the call to right after the frame that
  /// rebuild belongs to, by which point building has finished.
  void _onControllerChanged() {
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _maybeShowCommitSnackBar();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.controller.state;
    return ScanCameraSection(
      scanner: widget.scanner,
      collapsed: state.step != ScanStep.hunting,
      panel: ScanFocusPanel(
        controller: widget.controller,
        capturePhoto: widget.capturePhoto,
        categories: widget.categories,
        locations: widget.locations,
      ),
    );
  }

  /// Shows (or refreshes) the undo snackbar for
  /// [ScanSessionState.lastCommit].
  ///
  /// Called (via a post-frame callback, see [_onControllerChanged]) on every
  /// [ScanSessionController] notification — including a coalesced commit,
  /// which is why this checks identity against [_lastShownCommit] rather than
  /// only reacting to "a commit that was `null` before": a coalesced press
  /// replaces the commit object entirely (see `_coalesce`), so this always
  /// re-shows the snackbar with the up-to-date amount instead of leaving a
  /// stale "1 added" on screen while three have actually landed.
  void _maybeShowCommitSnackBar() {
    final commit = widget.controller.state.lastCommit;
    if (commit == null || commit == _lastShownCommit) {
      return;
    }
    _lastShownCommit = commit;
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final message = switch (commit.kind) {
      ScanCommitKind.added ||
      ScanCommitKind.increased => l10n.scanSaveSuccess(commit.item.name),
      ScanCommitKind.consumedPartially ||
      ScanCommitKind.consumedFully => l10n.scanRemoveSuccess(commit.item.name),
    };
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          persist: false,
          duration: kUndoSnackBarDuration,
          action: SnackBarAction(
            label: l10n.scanRemoveUndo,
            onPressed: () => _undo(messenger, l10n),
          ),
        ),
      );
  }

  Future<void> _undo(
    ScaffoldMessengerState messenger,
    AppLocalizations l10n,
  ) async {
    final succeeded = await widget.controller.undoLastCommit();
    _lastShownCommit = null;
    if (!succeeded) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.scanRemoveUndoFailed)),
      );
    }
  }
}
