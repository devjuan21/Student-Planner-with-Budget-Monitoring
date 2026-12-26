import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/constants/app_breakpoints.dart';
import 'package:student_planner/core/neumorphic/neumorphic_buttons.dart';
import 'package:student_planner/core/neumorphic/neumorphic_navigation_dock.dart';
import 'package:student_planner/core/router/app_routes.dart';

/// Adaptive Material 3 + Neumorphic navigation shell.
///
/// Uses the sculpted floating [NeumorphicNavigationDock] on compact layouts
/// (< 600dp) with circular raised AppBar actions for Reports and Settings,
/// and a soft [NavigationRail] on medium (>= 600dp) and expanded (>= 840dp)
/// layouts.
class AdaptiveNavigationScaffold extends StatelessWidget {
  const AdaptiveNavigationScaffold({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onDestinationSelected(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isCompact = AppBreakpoints.isCompact(width);
    final isExpanded = AppBreakpoints.isExpanded(width);
    final currentIndex = navigationShell.currentIndex;
    final currentDestination = appDestinations[currentIndex];
    final isSecondaryOnCompact =
        isCompact && currentIndex >= compactNavigationBarCount;

    final appBar = AppBar(
      toolbarHeight: 68,
      titleSpacing: isSecondaryOnCompact ? 4 : AppSpacing.md,
      title: Text(currentDestination.label),
      leadingWidth: isSecondaryOnCompact ? 68 : null,
      leading: isSecondaryOnCompact
          ? Padding(
              padding: const EdgeInsets.only(left: 14),
              child: Center(
                child: NeumorphicCircleButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: 'Back to Dashboard',
                  size: 48,
                  onPressed: () => _onDestinationSelected(0),
                ),
              ),
            )
          : null,
      actions: isCompact
          ? [
              for (final destination in appDestinations.skip(
                compactNavigationBarCount,
              ))
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Center(
                    child: NeumorphicCircleButton(
                      icon: currentIndex == destination.branchIndex
                          ? destination.selectedIcon
                          : destination.icon,
                      tooltip: destination.label,
                      size: 48,
                      isSelected: currentIndex == destination.branchIndex,
                      onPressed: () =>
                          _onDestinationSelected(destination.branchIndex),
                    ),
                  ),
                ),
            ]
          : null,
    );

    if (isCompact) {
      return Scaffold(
        extendBody: !isSecondaryOnCompact,
        appBar: appBar,
        body: navigationShell,
        bottomNavigationBar: isSecondaryOnCompact
            ? null
            : NeumorphicNavigationDock(
                destinations: appDestinations
                    .take(compactNavigationBarCount)
                    .toList(growable: false),
                selectedIndex: currentIndex,
                onDestinationSelected: _onDestinationSelected,
              ),
      );
    }

    return Scaffold(
      appBar: appBar,
      body: Row(
        children: [
          NavigationRail(
            extended: isExpanded,
            selectedIndex: currentIndex,
            onDestinationSelected: _onDestinationSelected,
            labelType: isExpanded
                ? NavigationRailLabelType.none
                : NavigationRailLabelType.all,
            destinations: [
              for (final destination in appDestinations)
                NavigationRailDestination(
                  icon: Icon(destination.icon),
                  selectedIcon: Icon(destination.selectedIcon),
                  label: Text(destination.label),
                ),
            ],
          ),
          const VerticalDivider(),
          Expanded(child: navigationShell),
        ],
      ),
    );
  }
}
