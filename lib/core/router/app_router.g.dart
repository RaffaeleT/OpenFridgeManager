// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_router.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The app's [GoRouter] configuration.
///
/// A [StatefulShellRoute.indexedStack] with 4 branches (Home, Overview,
/// Inventory, Settings), each keeping its own navigation stack/state as the
/// user switches branches via the [AppShell]'s [NavigationRail]. The product
/// detail route (`item/:id`) is nested under each of the three list-bearing
/// branches (Home, Overview, Inventory) so it pushes on top of that branch's
/// own stack rather than the shell's root navigator, matching go_router's
/// documented pattern for "details" screens reachable from multiple tabs.
///
/// The `/scan` route is a top-level route pushed on the root navigator (via
/// [_rootNavigatorKey]) so it covers the shell (including the FAB stack)
/// regardless of which branch is active when a FAB is tapped.

@ProviderFor(appRouter)
final appRouterProvider = AppRouterProvider._();

/// The app's [GoRouter] configuration.
///
/// A [StatefulShellRoute.indexedStack] with 4 branches (Home, Overview,
/// Inventory, Settings), each keeping its own navigation stack/state as the
/// user switches branches via the [AppShell]'s [NavigationRail]. The product
/// detail route (`item/:id`) is nested under each of the three list-bearing
/// branches (Home, Overview, Inventory) so it pushes on top of that branch's
/// own stack rather than the shell's root navigator, matching go_router's
/// documented pattern for "details" screens reachable from multiple tabs.
///
/// The `/scan` route is a top-level route pushed on the root navigator (via
/// [_rootNavigatorKey]) so it covers the shell (including the FAB stack)
/// regardless of which branch is active when a FAB is tapped.

final class AppRouterProvider
    extends $FunctionalProvider<GoRouter, GoRouter, GoRouter>
    with $Provider<GoRouter> {
  /// The app's [GoRouter] configuration.
  ///
  /// A [StatefulShellRoute.indexedStack] with 4 branches (Home, Overview,
  /// Inventory, Settings), each keeping its own navigation stack/state as the
  /// user switches branches via the [AppShell]'s [NavigationRail]. The product
  /// detail route (`item/:id`) is nested under each of the three list-bearing
  /// branches (Home, Overview, Inventory) so it pushes on top of that branch's
  /// own stack rather than the shell's root navigator, matching go_router's
  /// documented pattern for "details" screens reachable from multiple tabs.
  ///
  /// The `/scan` route is a top-level route pushed on the root navigator (via
  /// [_rootNavigatorKey]) so it covers the shell (including the FAB stack)
  /// regardless of which branch is active when a FAB is tapped.
  AppRouterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appRouterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appRouterHash();

  @$internal
  @override
  $ProviderElement<GoRouter> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GoRouter create(Ref ref) {
    return appRouter(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GoRouter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GoRouter>(value),
    );
  }
}

String _$appRouterHash() => r'c852d52532c7f7ff157b2aab931ac345896ee26b';
