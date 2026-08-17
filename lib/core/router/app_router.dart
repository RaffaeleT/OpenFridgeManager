import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../features/detail/detail_page.dart';
import '../../features/home/home_page.dart';
import '../../features/inventory/inventory_page.dart';
import '../../features/overview/overview_page.dart';
import '../../features/scan/scan_page.dart';
import '../../features/scan/scan_session_state.dart';
import '../../features/settings/settings_page.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/widgets/app_shell.dart';

part 'app_router.g.dart';

/// Route paths, defined once and shared between the router configuration and
/// navigation call sites.
abstract final class AppRoutes {
  static const home = '/';
  static const overview = '/overview';
  static const inventory = '/inventory';
  static const settings = '/settings';
  static const scan = '/scan';

  /// Relative to whichever branch pushed it (Home, Overview or Inventory).
  static const detail = 'item/:id';
}

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
final _homeNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'home');
final _overviewNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'overview');
final _inventoryNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'inventory',
);
final _settingsNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'settings');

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
@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoutes.home,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            navigatorKey: _homeNavigatorKey,
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomePage(),
                routes: [
                  GoRoute(
                    path: AppRoutes.detail,
                    builder: (context, state) =>
                        DetailPage(itemId: state.pathParameters['id']!),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _overviewNavigatorKey,
            routes: [
              GoRoute(
                path: AppRoutes.overview,
                builder: (context, state) => const OverviewPage(),
                routes: [
                  GoRoute(
                    path: AppRoutes.detail,
                    builder: (context, state) =>
                        DetailPage(itemId: state.pathParameters['id']!),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _inventoryNavigatorKey,
            routes: [
              GoRoute(
                path: AppRoutes.inventory,
                builder: (context, state) => const InventoryPage(),
                routes: [
                  GoRoute(
                    path: AppRoutes.detail,
                    builder: (context, state) =>
                        DetailPage(itemId: state.pathParameters['id']!),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _settingsNavigatorKey,
            routes: [
              GoRoute(
                path: AppRoutes.settings,
                builder: (context, state) => const SettingsPage(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.scan,
        builder: (context, state) {
          final intent = ScanIntent.parse(state.uri.queryParameters['intent']);
          return ScanPage(intent: intent);
        },
      ),
    ],
    errorBuilder: (context, state) => const _RouteNotFoundPage(),
  );
}

/// Fallback page shown for unknown routes, so a malformed/unsupported
/// location never crashes the app.
class _RouteNotFoundPage extends StatelessWidget {
  const _RouteNotFoundPage();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.routeNotFoundTitle)),
      body: Center(child: Text(l10n.routeNotFoundTitle)),
    );
  }
}
