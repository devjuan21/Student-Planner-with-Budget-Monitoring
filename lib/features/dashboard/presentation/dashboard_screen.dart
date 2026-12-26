import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/constants/app_breakpoints.dart';
import 'package:student_planner/core/neumorphic/neumorphic_buttons.dart';
import 'package:student_planner/core/neumorphic/neumorphic_containers.dart';
import 'package:student_planner/core/neumorphic/neumorphic_folder_panel.dart';
import 'package:student_planner/core/neumorphic/neumorphic_paths.dart';
import 'package:student_planner/core/neumorphic/neumorphic_tokens.dart';
import 'package:student_planner/core/router/app_routes.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final horizontalPadding = AppSpacing.horizontalGutter(width);
    final isWide = width >= 720;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final neu = NeumorphicTheme.of(context);

    final scheduleFolder = NeumorphicFolderPanel(
      tabLabel: "Today's Schedule",
      tabIcon: Icons.view_week_outlined,
      tabPosition: FolderTabPosition.left,
      tabWidthRatio: 0.56,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('No classes scheduled yet', style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Your upcoming classes and study blocks will appear here once added.',
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          NeumorphicPillButton(
            label: 'Open Schedule',
            icon: Icons.arrow_forward_rounded,
            onPressed: () => context.go(AppRoutes.schedule),
          ),
        ],
      ),
    );

    final tasksFolder = NeumorphicFolderPanel(
      tabLabel: 'Upcoming Tasks',
      tabIcon: Icons.check_circle_outline,
      tabPosition: FolderTabPosition.right,
      tabWidthRatio: 0.54,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('No tasks recorded yet', style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Assignments, exams, and personal reminders will be tracked here.',
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          NeumorphicPillButton(
            label: 'Open Tasks',
            icon: Icons.arrow_forward_rounded,
            onPressed: () => context.go(AppRoutes.tasks),
          ),
        ],
      ),
    );

    final budgetOverview = NeumorphicSculptedPanel(
      header: Row(
        children: [
          Icon(
            Icons.pie_chart_outline_rounded,
            size: 20,
            color: neu.accentColor,
          ),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              'Budget Overview',
              style: textTheme.titleMedium?.copyWith(fontSize: 17),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      cornerAction: NeumorphicCircleButton(
        icon: Icons.account_balance_wallet_outlined,
        tooltip: 'Open Budget',
        size: NeumorphicSizes.circleActionSm,
        iconSize: 20,
        iconColor: neu.accentColor,
        onPressed: () => context.go(AppRoutes.budget),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NeumorphicRecessedBox(
            borderRadius: 20,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Current Balance',
                        style: textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text('—', style: textTheme.headlineSmall),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: Text(
                    'Not configured',
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Add allowances and expenses in Budget to see your summary here.',
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );

    final bottomClearance = AppBreakpoints.isCompact(width)
        ? 118.0
        : AppSpacing.xl;

    return SafeArea(
      top: false,
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppBreakpoints.maxContentWidth,
          ),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              AppSpacing.sm,
              horizontalPadding,
              bottomClearance,
            ),
            children: [
              // Recessed search compartment
              NeumorphicRecessedBox(
                borderRadius: 28,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    const Expanded(
                      child: TextField(
                        decoration: InputDecoration(
                          hintText: 'Search schedule, tasks, or budget',
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Circular raised quick actions
              Row(
                children: [
                  Expanded(
                    child: _QuickActionItem(
                      icon: Icons.view_week_outlined,
                      label: 'Schedule',
                      onPressed: () => context.go(AppRoutes.schedule),
                    ),
                  ),
                  Expanded(
                    child: _QuickActionItem(
                      icon: Icons.check_circle_outline,
                      label: 'Tasks',
                      onPressed: () => context.go(AppRoutes.tasks),
                    ),
                  ),
                  Expanded(
                    child: _QuickActionItem(
                      icon: Icons.calendar_month_outlined,
                      label: 'Calendar',
                      onPressed: () => context.go(AppRoutes.calendar),
                    ),
                  ),
                  Expanded(
                    child: _QuickActionItem(
                      icon: Icons.account_balance_wallet_outlined,
                      label: 'Budget',
                      onPressed: () => context.go(AppRoutes.budget),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // Folder-shaped Schedule & Tasks panels
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: scheduleFolder),
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(child: tasksFolder),
                  ],
                )
              else ...[
                scheduleFolder,
                const SizedBox(height: AppSpacing.lg),
                tasksFolder,
              ],
              const SizedBox(height: AppSpacing.lg),

              // Sculpted geometric Budget Overview
              budgetOverview,
              const SizedBox(height: AppSpacing.lg),

              // Recessed Activity compartment
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: AppSpacing.xs),
                child: Text('Activity', style: textTheme.titleMedium),
              ),
              NeumorphicRecessedBox(
                borderRadius: 22,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 20,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.history_rounded,
                      size: 20,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'No activity yet. Recent schedule updates, completed tasks, and transactions will appear here.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionItem extends StatelessWidget {
  const _QuickActionItem({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        NeumorphicCircleButton(
          icon: icon,
          tooltip: label,
          size: 56,
          iconSize: 24,
          onPressed: onPressed,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          label,
          style: textTheme.labelMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
