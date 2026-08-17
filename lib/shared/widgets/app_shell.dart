import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/scan/scan_session_state.dart';
import '../../l10n/generated/app_localizations.dart';
import 'fab_stack.dart';

/// The persistent app shell wrapping the four [StatefulShellRoute] branches
/// (Home, Overview, Inventory, Settings): a [NavigationRail] for navigation
/// and the [FabStack] present on every page except Settings (scanning a
/// product has no meaning there).
///
/// Mounted once by the router so the FAB stack and navigation are never
/// duplicated across the branch pages.
class AppShell extends StatelessWidget {
  const AppShell({required this.navigationShell, super.key});

  /// The navigation shell and container for the branch Navigators, supplied
  /// by [StatefulShellRoute.indexedStack].
  final StatefulNavigationShell navigationShell;

  /// Below this width, use a compact (icon-only) rail; a rail that always
  /// shows labels eats too much horizontal space on phones.
  static const double _compactRailBreakpoint = 600;

  /// Index of the Settings branch among [NavigationRailDestination]s below,
  /// the one branch that hides [FabStack].
  static const int _settingsBranchIndex = 3;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isCompact = MediaQuery.sizeOf(context).width < _compactRailBreakpoint;

    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: (index) => _onDestinationSelected(index),
            labelType: isCompact
                ? NavigationRailLabelType.selected
                : NavigationRailLabelType.all,
            destinations: [
              NavigationRailDestination(
                icon: const Icon(Icons.home_outlined),
                selectedIcon: const Icon(Icons.home),
                label: Text(l10n.navHome),
              ),
              NavigationRailDestination(
                icon: const Icon(Icons.dashboard_outlined),
                selectedIcon: const Icon(Icons.dashboard),
                label: Text(l10n.navOverview),
              ),
              NavigationRailDestination(
                icon: const Icon(Icons.kitchen_outlined),
                selectedIcon: const Icon(Icons.kitchen),
                label: Text(l10n.navInventory),
              ),
              NavigationRailDestination(
                icon: const Icon(Icons.settings_outlined),
                selectedIcon: const Icon(Icons.settings),
                label: Text(l10n.navSettings),
              ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: navigationShell),
        ],
      ),
      floatingActionButton:
          navigationShell.currentIndex == _settingsBranchIndex
          ? null
          : FabStack(onScan: (intent) => _onScan(context, intent)),
    );
  }

  void _onDestinationSelected(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  void _onScan(BuildContext context, ScanIntent intent) {
    GoRouter.of(context).push('/scan?intent=${intent.queryValue}');
  }
}
