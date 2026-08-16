import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../camera/barcode_scanner.dart';
import 'scan_camera_preview.dart';

/// Shared shell for the top-camera/bottom-panel split used by every scan
/// mode (`add`, `expiry`, `remove`).
///
/// Before the first barcode is read, the split is 50/50, exactly like
/// before this widget existed: no toggle icon, [ScanCameraPreview] fills the
/// upper half. Once [collapsed] turns `true` (the mode-specific "a barcode
/// has been read and the user is expected to work on the panel below"
/// signal — see each body's doc comment for its own condition), the camera
/// animates down to a thin, always-live strip with a toggle icon, so the
/// panel underneath (form, datepicker, save button…) gets the space back.
/// The user can tap the strip (or the icon) to flip between collapsed and
/// expanded on demand; a fresh [collapsed] signal (e.g. a reset back to
/// "awaiting barcode") takes the decision back from the user (see
/// [didUpdateWidget]).
class ScanCameraSection extends StatefulWidget {
  /// Creates the collapsible camera section wrapping [scanner] above
  /// [panel].
  const ScanCameraSection({
    required this.scanner,
    required this.collapsed,
    required this.panel,
    super.key,
  });

  /// The camera abstraction backing [ScanCameraPreview].
  final BarcodeScanner scanner;

  /// The mode-specific "a barcode has been read" signal: `true` means the
  /// camera should default to collapsed, `false` means it should default to
  /// (and, before any scan, always be) fully expanded.
  final bool collapsed;

  /// The bottom panel (form/status content specific to the current scan
  /// mode), wrapped in a bottom-only `SafeArea` so its content — and any
  /// button at its end — never draws under the system navigation bar/handle
  /// (see the plan's Parte B3; the top inset is already handled by
  /// [ScanPage]'s `AppBar`).
  final Widget panel;

  /// Height of the collapsed camera strip: the line-height of
  /// `headlineLarge` (32sp -> 40dp), brought up to the minimum Material
  /// touch target so the strip and its toggle icon both stay tappable.
  static const double collapsedHeight = kMinInteractiveDimension; // 48

  /// Duration of the expand/collapse animation. Chosen to match
  /// [kThemeAnimationDuration], the same duration Material uses for its own
  /// implicit theme transitions — this is the first explicit animation in
  /// the repo (there is no existing convention to follow instead).
  static const Duration _animationDuration = kThemeAnimationDuration;

  /// Curve of the expand/collapse animation: a plain ease, matching the
  /// gentle in-and-out feel of Material's own implicit animations.
  static const Curve _animationCurve = Curves.easeInOut;

  @override
  State<ScanCameraSection> createState() => _ScanCameraSectionState();
}

class _ScanCameraSectionState extends State<ScanCameraSection> {
  /// The user's manual toggle choice for the *current* [widget.collapsed]
  /// signal, if any. `null` means "no manual choice yet, follow the
  /// automatic signal". Reset to `null` whenever the automatic signal
  /// changes (see [didUpdateWidget]): a manual choice only overrides the
  /// automatic signal for as long as that signal itself doesn't change
  /// (e.g. a manual expand right after a scan is undone by the next reset
  /// to "awaiting barcode", not carried over to it).
  bool? _userOverride;

  @override
  void didUpdateWidget(covariant ScanCameraSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.collapsed != widget.collapsed) {
      _userOverride = null;
    }
  }

  bool get _isCollapsed => _userOverride ?? widget.collapsed;

  /// The toggle affordance (icon + tappable strip) only exists once a
  /// barcode has been read: before that, the screen must stay exactly like
  /// today's 50/50 split, with no icon.
  bool get _canToggle => widget.collapsed || _userOverride != null;

  void _toggle() {
    setState(() => _userOverride = !_isCollapsed);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    // `LayoutBuilder` wraps the whole `Column`, not just the camera strip: a
    // `Column` only gives its *flexible* (`Expanded`) children a bounded
    // height, so a `LayoutBuilder` placed directly as the strip's own slot
    // (the Column's first, non-`Expanded`, child) would receive an
    // unconstrained `constraints.maxHeight` (`double.infinity`), turning
    // `expandedHeight` below into an infinite `AnimatedContainer` height and
    // corrupting layout/semantics from the very first frame. Reading the
    // constraints one level up, on `ScanCameraSection` itself (bounded by
    // whatever finite height its own parent — here, `Scaffold.body` — gives
    // it), avoids that entirely.
    return LayoutBuilder(
      builder: (context, constraints) {
        // Reproduces today's 50/50 split as an animatable number, rather
        // than as two `Expanded` siblings, so the collapse/expand can be
        // animated between it and `collapsedHeight`.
        final expandedHeight = constraints.maxHeight / 2;
        return Column(
          children: [
            AnimatedContainer(
              duration: ScanCameraSection._animationDuration,
              curve: ScanCameraSection._animationCurve,
              height: _isCollapsed
                  ? ScanCameraSection.collapsedHeight
                  : expandedHeight,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _canToggle ? _toggle : null,
                child: ClipRect(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ScanCameraPreview(
                        scanner: widget.scanner,
                        onRetry: widget.scanner.start,
                      ),
                      if (_canToggle)
                        Positioned(
                          right: 4,
                          top: 0,
                          bottom: 0,
                          child: IconButton(
                            key: const Key('scan_camera_toggle_button'),
                            icon: Icon(
                              _isCollapsed
                                  ? Icons.expand_more
                                  : Icons.expand_less,
                            ),
                            color: Colors.white,
                            tooltip: _isCollapsed
                                ? l10n.scanCameraExpand
                                : l10n.scanCameraCollapse,
                            onPressed: _toggle,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(child: SafeArea(top: false, child: widget.panel)),
          ],
        );
      },
    );
  }
}
