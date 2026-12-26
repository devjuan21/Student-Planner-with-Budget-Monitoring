import 'package:material_ui/material_ui.dart';

/// Centralized route paths for the Student Planner application.
abstract final class AppRoutes {
  static const String dashboard = '/dashboard';
  static const String schedule = '/schedule';
  static const String tasks = '/tasks';
  static const String calendar = '/calendar';
  static const String budget = '/budget';
  static const String reports = '/reports';
  static const String settings = '/settings';
}

/// Metadata for a top-level navigation destination.
class AppDestination {
  const AppDestination({
    required this.route,
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.branchIndex,
  });

  final String route;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final int branchIndex;
}

/// Ordered top-level destinations across compact and wide navigation shells.
///
/// The first 5 destinations appear in the compact [NavigationBar], while
/// Reports and Settings remain 1 tap away in the compact AppBar and appear
/// directly in the [NavigationRail] on medium and expanded layouts.
const List<AppDestination> appDestinations = <AppDestination>[
  AppDestination(
    route: AppRoutes.dashboard,
    label: 'Dashboard',
    icon: Icons.dashboard_outlined,
    selectedIcon: Icons.dashboard,
    branchIndex: 0,
  ),
  AppDestination(
    route: AppRoutes.schedule,
    label: 'Schedule',
    icon: Icons.view_week_outlined,
    selectedIcon: Icons.view_week,
    branchIndex: 1,
  ),
  AppDestination(
    route: AppRoutes.tasks,
    label: 'Tasks',
    icon: Icons.check_circle_outline,
    selectedIcon: Icons.check_circle,
    branchIndex: 2,
  ),
  AppDestination(
    route: AppRoutes.calendar,
    label: 'Calendar',
    icon: Icons.calendar_month_outlined,
    selectedIcon: Icons.calendar_month,
    branchIndex: 3,
  ),
  AppDestination(
    route: AppRoutes.budget,
    label: 'Budget',
    icon: Icons.account_balance_wallet_outlined,
    selectedIcon: Icons.account_balance_wallet,
    branchIndex: 4,
  ),
  AppDestination(
    route: AppRoutes.reports,
    label: 'Reports',
    icon: Icons.bar_chart_outlined,
    selectedIcon: Icons.bar_chart,
    branchIndex: 5,
  ),
  AppDestination(
    route: AppRoutes.settings,
    label: 'Settings',
    icon: Icons.settings_outlined,
    selectedIcon: Icons.settings,
    branchIndex: 6,
  ),
];

/// Number of primary destinations displayed in the compact [NavigationBar].
const int compactNavigationBarCount = 5;
