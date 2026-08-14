// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'scan_remove_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Builds a [ScanRemoveController] once its repository/service dependencies
/// are available.
///
/// Mirrors `scan_providers.dart`'s `scanAddControllerProvider`: a fresh
/// instance per provider read (never `keepAlive`), created/disposed
/// alongside the [ScanPage] in remove mode.

@ProviderFor(scanRemoveController)
final scanRemoveControllerProvider = ScanRemoveControllerProvider._();

/// Builds a [ScanRemoveController] once its repository/service dependencies
/// are available.
///
/// Mirrors `scan_providers.dart`'s `scanAddControllerProvider`: a fresh
/// instance per provider read (never `keepAlive`), created/disposed
/// alongside the [ScanPage] in remove mode.

final class ScanRemoveControllerProvider
    extends
        $FunctionalProvider<
          AsyncValue<ScanRemoveController>,
          ScanRemoveController,
          FutureOr<ScanRemoveController>
        >
    with
        $FutureModifier<ScanRemoveController>,
        $FutureProvider<ScanRemoveController> {
  /// Builds a [ScanRemoveController] once its repository/service dependencies
  /// are available.
  ///
  /// Mirrors `scan_providers.dart`'s `scanAddControllerProvider`: a fresh
  /// instance per provider read (never `keepAlive`), created/disposed
  /// alongside the [ScanPage] in remove mode.
  ScanRemoveControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'scanRemoveControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$scanRemoveControllerHash();

  @$internal
  @override
  $FutureProviderElement<ScanRemoveController> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ScanRemoveController> create(Ref ref) {
    return scanRemoveController(ref);
  }
}

String _$scanRemoveControllerHash() =>
    r'8b5c3c3fad772d83302c54d211a35126b57e6fdb';
