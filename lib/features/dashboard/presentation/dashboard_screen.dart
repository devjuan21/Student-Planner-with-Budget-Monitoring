import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/constants/app_breakpoints.dart';
import 'package:student_planner/core/neumorphic/neumorphic_buttons.dart';
import 'package:student_planner/core/neumorphic/neumorphic_connected_folders.dart';
import 'package:student_planner/core/neumorphic/neumorphic_containers.dart';
import 'package:student_planner/core/neumorphic/neumorphic_surface_system.dart';
import 'package:student_planner/core/neumorphic/neumorphic_tokens.dart';
import 'package:student_planner/core/providers/app_providers.dart';
import 'package:student_planner/core/router/app_routes.dart';
import 'package:student_planner/core/utils/app_formatters.dart';
import 'package:student_planner/core/utils/startup_perf_tracker.dart';
import 'package:student_planner/features/budget/models/budget_transaction.dart';
import 'package:student_planner/features/budget/presentation/budget_form_sheets.dart';
import 'package:student_planner/features/schedule/presentation/schedule_form_sheet.dart';
import 'package:student_planner/features/schedule/services/schedule_service.dart';
import 'package:student_planner/features/settings/models/app_settings.dart';
import 'package:student_planner/features/tasks/presentation/task_form_sheet.dart';
import 'package:student_planner/features/tasks/services/task_service.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  String _searchQuery = '';
  bool _loadSecondaryActivity = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      StartupPerfTracker.markDashboardInteractive();
      if (!mounted) return;
      // Lazily enable below-the-fold secondary Activity section and trigger
      // nonessential background hydration (notifications + historical records)
      // strictly after the primary Dashboard viewport is interactive.
      setState(() => _loadSecondaryActivity = true);
      ref
          .read(backgroundStartupHydratorProvider)
          .schedulePostDashboardHydration();
    });
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final horizontalPadding = AppSpacing.horizontalGutter(width);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final neu = NeumorphicTheme.of(context);

    final settings = ref.watch(settingsProvider).value ?? const AppSettings();
    final schedules = ref.watch(schedulesProvider).value ?? const [];
    final tasks = ref.watch(tasksProvider).value ?? const [];
    final budgetState = ref.watch(budgetProvider).value;

    final now = DateTime.now();
    final today = AppFormatters.dateOnly(now);
    final todaySchedules = ScheduleLogic.occurrencesForDate(schedules, today);
    final openTasks = TaskLogic.filterAndSort(
      tasks.where((t) => !t.isCompleted).toList(),
      sortOrder: TaskSortOrder.dueDate,
      now: now,
    );
    final overdueTasks = TaskLogic.overdueTasks(tasks, now);
    final activeBudget = budgetState?.summaryForActivePeriod(
      today,
      weekStartDay: settings.weekStartDay,
    );

    final query = _searchQuery.trim().toLowerCase();

    final connectedFolders = NeumorphicConnectedFolders(
      topTabLabel: "Today's Schedule",
      topTabIcon: Icons.view_week_outlined,
      topChild: todaySchedules.isEmpty
          ? Column(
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
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < todaySchedules.take(3).length; i++) ...[
                  if (i > 0) const Divider(height: 12),
                  InkWell(
                    onTap: () => showScheduleDetailSheet(
                      context,
                      ref,
                      todaySchedules[i],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  todaySchedules[i].entry.title,
                                  style: textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  AppFormatters.formatTimeRange(
                                    todaySchedules[i].entry.startMinutes,
                                    todaySchedules[i].entry.endMinutes,
                                    use24Hour: settings.use24HourTime,
                                  ),
                                  style: textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            todaySchedules[i].entry.category.label,
                            style: textTheme.labelSmall?.copyWith(
                              color: neu.accentColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                NeumorphicPillButton(
                  label: 'Open Schedule',
                  icon: Icons.arrow_forward_rounded,
                  onPressed: () => context.go(AppRoutes.schedule),
                ),
              ],
            ),
      bottomTabLabel: 'Upcoming Tasks',
      bottomTabIcon: Icons.check_circle_outline,
      bottomChild: openTasks.isEmpty
          ? Column(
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
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (overdueTasks.isNotEmpty) ...[
                  Text(
                    '${overdueTasks.length} overdue ${overdueTasks.length == 1 ? 'task' : 'tasks'}',
                    style: textTheme.labelMedium?.copyWith(
                      color: colorScheme.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],
                for (var i = 0; i < openTasks.take(3).length; i++) ...[
                  if (i > 0) const Divider(height: 12),
                  InkWell(
                    onTap: () =>
                        showTaskDetailSheet(context, ref, openTasks[i]),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  openTasks[i].title,
                                  style: textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (openTasks[i].dueDate != null)
                                  Text(
                                    'Due ${AppFormatters.formatDate(openTasks[i].dueDate!, settings)}',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: openTasks[i].isOverdueAt(now)
                                          ? colorScheme.error
                                          : colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Text(
                            openTasks[i].priority.label,
                            style: textTheme.labelSmall?.copyWith(
                              color: neu.accentColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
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
        size: NeumorphicSizes.circleActionMd,
        iconSize: NeumorphicSizes.iconMd,
        iconColor: neu.accentColor,
        onPressed: () => context.go(AppRoutes.budget),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SecondarySurfaceContainer(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            activeBudget?.allowanceFrequency ==
                                    AllowanceFrequency.weekly
                                ? 'Remaining Weekly Allowance'
                                : 'Remaining Allowance',
                            style: textTheme.labelMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            activeBudget != null && activeBudget.hasBudgetData
                                ? AppFormatters.formatCurrency(
                                    activeBudget.remainingBalanceCents,
                                    settings,
                                  )
                                : '—',
                            style: textTheme.headlineSmall?.copyWith(
                              color:
                                  (activeBudget?.remainingBalanceCents ?? 0) < 0
                                  ? colorScheme.error
                                  : colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    if (activeBudget?.allowanceFrequency != null)
                      NeumorphicFilterPill(
                        label: activeBudget!.allowanceFrequency!.label,
                        isSelected: true,
                        showCheckmark: false,
                        onTap: null,
                      )
                    else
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
                if (activeBudget != null && activeBudget.hasBudgetData) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          'Allowance: ${AppFormatters.formatCurrency(activeBudget.allowanceCents, settings)}',
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        'Spent: ${AppFormatters.formatCurrency(activeBudget.totalExpensesCents, settings)}',
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            activeBudget != null &&
                    activeBudget.hasBudgetData &&
                    activeBudget.periodStart != null &&
                    activeBudget.periodEnd != null
                ? 'Period: ${AppFormatters.formatDate(activeBudget.periodStart!, settings)} – ${AppFormatters.formatDate(activeBudget.periodEnd!, settings)}'
                : 'Add allowances and expenses in Budget to see your summary here.',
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

    // Lazily populate below-the-fold Activity compartment after Frame 1
    final recentTx = _loadSecondaryActivity
        ? (budgetState?.transactions.take(3).toList(growable: false) ??
              const <BudgetTransaction>[])
        : const <BudgetTransaction>[];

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
              // Functional global search compartment
              NeumorphicSearchField(
                hintText: 'Search schedule, tasks, or budget',
                onChanged: (v) => setState(() => _searchQuery = v),
              ),
              if (query.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                _SearchResultsPanel(
                  query: query,
                  schedules: schedules,
                  tasks: tasks,
                  transactions: budgetState?.transactions ?? const [],
                  settings: settings,
                ),
              ],
              const SizedBox(height: AppSpacing.lg),

              // Circular raised quick actions (create records directly!)
              Row(
                children: [
                  Expanded(
                    child: _QuickActionItem(
                      icon: Icons.add_box_outlined,
                      label: '+ Class',
                      onPressed: () => showScheduleFormSheet(context),
                    ),
                  ),
                  Expanded(
                    child: _QuickActionItem(
                      icon: Icons.add_task_rounded,
                      label: '+ Task',
                      onPressed: () => showTaskFormSheet(context),
                    ),
                  ),
                  Expanded(
                    child: _QuickActionItem(
                      icon: Icons.receipt_long_outlined,
                      label: '+ Expense',
                      onPressed: () => showTransactionFormSheet(
                        context,
                        initialType: BudgetTransactionType.expense,
                      ),
                    ),
                  ),
                  Expanded(
                    child: _QuickActionItem(
                      icon: Icons.savings_outlined,
                      label: '+ Income',
                      onPressed: () => showTransactionFormSheet(
                        context,
                        initialType: BudgetTransactionType.income,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // Vertically connected inverted (top) + normal (bottom) folders
              connectedFolders,
              const SizedBox(height: AppSpacing.lg),

              // Coordinated corner-pocket Budget Overview
              budgetOverview,
              const SizedBox(height: AppSpacing.lg),

              // Recessed Activity compartment
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: AppSpacing.xs),
                child: Text('Activity', style: textTheme.titleMedium),
              ),
              SecondarySurfaceContainer(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 16,
                ),
                child: recentTx.isEmpty
                    ? Row(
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
                      )
                    : Column(
                        children: [
                          for (var i = 0; i < recentTx.length; i++) ...[
                            if (i > 0) const Divider(height: 12),
                            InkWell(
                              onTap: () => showTransactionDetailSheet(
                                context,
                                ref,
                                recentTx[i],
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      recentTx[i].title,
                                      style: textTheme.bodyMedium?.copyWith(
                                        fontWeight: FontWeight.w500,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Text(
                                    '${recentTx[i].type == BudgetTransactionType.income ? '+' : '-'}'
                                    '${AppFormatters.formatCurrency(recentTx[i].amountCents, settings)}',
                                    style: textTheme.labelLarge?.copyWith(
                                      color: neu.accentColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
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

class _SearchResultsPanel extends ConsumerWidget {
  const _SearchResultsPanel({
    required this.query,
    required this.schedules,
    required this.tasks,
    required this.transactions,
    required this.settings,
  });

  final String query;
  final List schedules;
  final List tasks;
  final List<BudgetTransaction> transactions;
  final AppSettings settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final matchingSchedules = schedules
        .where(
          (s) =>
              (s.title as String).toLowerCase().contains(query) ||
              ((s.subject as String?) ?? '').toLowerCase().contains(query),
        )
        .take(3)
        .toList();
    final matchingTasks = tasks
        .where(
          (t) =>
              (t.title as String).toLowerCase().contains(query) ||
              ((t.subject as String?) ?? '').toLowerCase().contains(query),
        )
        .take(3)
        .toList();
    final matchingTx = transactions
        .where((tx) => tx.title.toLowerCase().contains(query))
        .take(3)
        .toList();

    final hasMatches =
        matchingSchedules.isNotEmpty ||
        matchingTasks.isNotEmpty ||
        matchingTx.isNotEmpty;

    return SecondarySurfaceContainer(
      padding: const EdgeInsets.all(14),
      child: !hasMatches
          ? const Text('No matching records found.')
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final s in matchingSchedules)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.view_week_outlined, size: 18),
                    title: Text(s.title as String),
                    subtitle: Text('Schedule • ${s.category.label}'),
                    onTap: () => showScheduleDetailSheet(
                      context,
                      ref,
                      ScheduleOccurrence(entry: s, occurrenceDate: s.date),
                    ),
                  ),
                for (final t in matchingTasks)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.check_circle_outline, size: 18),
                    title: Text(t.title as String),
                    subtitle: Text('Task • ${t.status.label}'),
                    onTap: () => showTaskDetailSheet(context, ref, t),
                  ),
                for (final tx in matchingTx)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.account_balance_wallet_outlined,
                      size: 18,
                    ),
                    title: Text(tx.title),
                    subtitle: Text(
                      '${tx.type.label} • ${AppFormatters.formatCurrency(tx.amountCents, settings)}',
                    ),
                    onTap: () => showTransactionDetailSheet(context, ref, tx),
                  ),
              ],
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

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onPressed,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          NeumorphicCircleButton(
            icon: icon,
            tooltip: label,
            size: NeumorphicSizes.circleActionLg,
            iconSize: NeumorphicSizes.iconLg,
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
      ),
    );
  }
}
