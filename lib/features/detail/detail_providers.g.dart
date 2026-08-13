// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'detail_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Watches a single product by [id], for the Detail screen.
///
/// Emits `null` both while the id does not (yet) exist and once it has been
/// soft-deleted, so the screen can show a single "not found" state for
/// either case without distinguishing them.

@ProviderFor(watchProductById)
final watchProductByIdProvider = WatchProductByIdFamily._();

/// Watches a single product by [id], for the Detail screen.
///
/// Emits `null` both while the id does not (yet) exist and once it has been
/// soft-deleted, so the screen can show a single "not found" state for
/// either case without distinguishing them.

final class WatchProductByIdProvider
    extends
        $FunctionalProvider<
          AsyncValue<ProductItem?>,
          ProductItem?,
          Stream<ProductItem?>
        >
    with $FutureModifier<ProductItem?>, $StreamProvider<ProductItem?> {
  /// Watches a single product by [id], for the Detail screen.
  ///
  /// Emits `null` both while the id does not (yet) exist and once it has been
  /// soft-deleted, so the screen can show a single "not found" state for
  /// either case without distinguishing them.
  WatchProductByIdProvider._({
    required WatchProductByIdFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'watchProductByIdProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$watchProductByIdHash();

  @override
  String toString() {
    return r'watchProductByIdProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<ProductItem?> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<ProductItem?> create(Ref ref) {
    final argument = this.argument as String;
    return watchProductById(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is WatchProductByIdProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$watchProductByIdHash() => r'6d8418a2d44d6d5a89d2d09b86be67c4e764b640';

/// Watches a single product by [id], for the Detail screen.
///
/// Emits `null` both while the id does not (yet) exist and once it has been
/// soft-deleted, so the screen can show a single "not found" state for
/// either case without distinguishing them.

final class WatchProductByIdFamily extends $Family
    with $FunctionalFamilyOverride<Stream<ProductItem?>, String> {
  WatchProductByIdFamily._()
    : super(
        retry: null,
        name: r'watchProductByIdProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Watches a single product by [id], for the Detail screen.
  ///
  /// Emits `null` both while the id does not (yet) exist and once it has been
  /// soft-deleted, so the screen can show a single "not found" state for
  /// either case without distinguishing them.

  WatchProductByIdProvider call(String id) =>
      WatchProductByIdProvider._(argument: id, from: this);

  @override
  String toString() => r'watchProductByIdProvider';
}
