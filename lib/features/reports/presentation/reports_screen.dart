import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/constants/app_breakpoints.dart';
import 'package:student_planner/core/neumorphic/neumorphic_containers.dart';
import 'package:student_planner/core/neumorphic/neumorphic_paths.dart';
import 'package:student_planner/core/neumorphic/neumorphic_segmented_track.dart';
import 'package:student_planner/core/neumorphic/neumorphic_surface_system.dart';
import 'package:student_planner/core/neumorphic/neumorphic_tokens.dart';
import 'package:student_planner/core/providers/app_providers.dart';
import 'package:student_planner/core/utils/app_formatters.dart';
import 'package:student_planner/core/widgets/empty_state_view.dart';
import 'package:student_planner/core/widgets/responsive_page_container.dart';
import 'package:student_planner/features/budget/services/budget_service.dart';
import 'package:student_planner/features/settings/models/app_settings.dart';
import 'package:student_planner/features/tasks/services/task_service.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  static const List<String> _periods = <String>['Week', 'Month', 'Term'];
  int _selectedPeriod = 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref
            .read(backgroundStartupHydratorProvider)
            .schedulePostDashboardHydration();
      }
    });
  }

  (DateTime, DateTime) _dateRangeForPeriod(DateTime now) {
    final today = AppFormatters.dateOnly(now);
    return switch (_selectedPeriod) {
      0 => (today.subtract(const Duration(days: 6)), today),
      1 => (
        DateTime(today.year, today.month, 1),
        DateTime(today.year, today.month + 1, 0),
      ),
      _ => (DateTime(today.year, today.month - 3, 1), today),
    };
  }

  @override
  Widget build(BuildContext context) {
    final budgetState = ref.watch(budgetProvider).value;
    final tasks = ref.watch(tasksProvider).value ?? const [];
    final schedules = ref.watch(schedulesProvider).value ?? const [];
    final settings = ref.watch(settingsProvider).value ?? const AppSettings();
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final neu = NeumorphicTheme.of(context);

    final now = DateTime.now();
    final (start, end) = _dateRangeForPeriod(now);

    final budgetSummary = budgetState != null
        ? BudgetLogic.calculateRangeSummary(
            start: start,
            end: end,
            monthlyConfigs: budgetState.monthlyConfigs,
            transactions: budgetState.transactions,
            weekStartDay: settings.weekStartDay,
          )
        : null;

    final weeklyTrend = budgetState != null
        ? BudgetLogic.weeklySpendingTrend(budgetState.transactions, now)
        : const <DailySpendingPoint>[];

    final completedCount = tasks.where((t) => t.isCompleted).length;
    final pendingCount = tasks.length - completedCount;
    final overdueCount = TaskLogic.overdueTasks(tasks, now).length;
    final completionPct = TaskLogic.completionPercentage(tasks);

    final hasAnyData =
        (budgetSummary?.hasBudgetData ?? false) ||
        tasks.isNotEmpty ||
        schedules.isNotEmpty;

    return ResponsiveScrollPage(
      children: [
        NeumorphicSegmentedTrack(
          labels: _periods,
          selectedIndex: _selectedPeriod,
          onSelected: (index) => setState(() => _selectedPeriod = index),
        ),
        const SizedBox(height: AppSpacing.lg),

        if (!hasAnyData)
          const NeumorphicArchContainer(
            archHeight: 28,
            child: EmptyStateView(
              icon: Icons.bar_chart_outlined,
              title: 'No reports available',
              description: 'Spending breakdowns and academic progress summaries will be generated once you record data.',
              compact: true,
            ),
          )
        else ...[
          // Budget Report
          NeumorphicArchContainer(
            archHeight: 28,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Budget Report (${_periods[_selectedPeriod]})',
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                if (budgetSummary == null || !budgetSummary.hasBudgetData)
                  Text(
                    'No budget records in this period.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  )
                else ...[
                  SecondarySurfaceContainer(
                    child: Column(
                      children: [
                        _MetricRow(
                          label: 'Total Income',
                          value: AppFormatters.formatCurrency(
                            budgetSummary.totalIncomeCents,
                            settings,
                          ),
                        ),
                        const SizedBox(height: 6),
                        _MetricRow(
                          label: 'Total Expenses',
                          value: AppFormatters.formatCurrency(
                            budgetSummary.totalExpensesCents,
                            settings,
                          ),
                        ),
                        const Divider(height: 16),
                        _MetricRow(
                          label: 'Remaining Balance',
                          value: AppFormatters.formatCurrency(
                            budgetSummary.remainingBalanceCents,
                            settings,
                          ),
                          emphasize: true,
                        ),
                      ],
                    ),
                  ),
                  if (budgetSummary.categoryTotalsCents.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text('Spending by Category', style: textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.xs),
                    ..._buildCategoryBars(
                      budgetSummary.categoryTotalsCents,
                      budgetSummary.totalExpensesCents,
                      settings,
                      neu,
                      textTheme,
                      colorScheme,
                    ),
                  ],
                  if (weeklyTrend.any((p) => p.expenseCents > 0)) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text('7-Day Spending Trend', style: textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.xs),
                    SizedBox(
                      height: 110,
                      child: _WeeklyBarChart(points: weeklyTrend, neu: neu),
                    ),
                  ],
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Academic Report
          MainSurfaceContainer(
            organicPreset: OrganicRadiusPreset.editorial,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Academic Progress', style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.md),
                SecondarySurfaceContainer(
                  child: Column(
                    children: [
                      _MetricRow(
                        label: 'Total Tasks',
                        value: '${tasks.length}',
                      ),
                      const SizedBox(height: 6),
                      _MetricRow(label: 'Completed', value: '$completedCount'),
                      const SizedBox(height: 6),
                      _MetricRow(label: 'Pending', value: '$pendingCount'),
                      const SizedBox(height: 6),
                      _MetricRow(label: 'Overdue', value: '$overdueCount'),
                      const SizedBox(height: 6),
                      _MetricRow(
                        label: 'Scheduled Entries',
                        value: '${schedules.length}',
                      ),
                      const Divider(height: 16),
                      _MetricRow(
                        label: 'Completion Rate',
                        value: '${completionPct.toStringAsFixed(0)}%',
                        emphasize: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: completionPct / 100.0,
                    minHeight: 8,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  List<Widget> _buildCategoryBars(
    Map<String, int> totals,
    int grandTotal,
    AppSettings settings,
    NeumorphicTheme neu,
    TextTheme textTheme,
    ColorScheme colorScheme,
  ) {
    final sorted = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return [
      for (final entry in sorted)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      entry.key,
                      style: textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    AppFormatters.formatCurrency(entry.value, settings),
                    style: textTheme.labelMedium?.copyWith(
                      color: neu.accentColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: grandTotal > 0 ? entry.value / grandTotal : 0,
                  minHeight: 6,
                ),
              ),
            ],
          ),
        ),
    ];
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: emphasize
              ? textTheme.titleSmall
              : textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
        ),
        Text(
          value,
          style: emphasize
              ? textTheme.titleMedium
              : textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _WeeklyBarChart extends StatelessWidget {
  const _WeeklyBarChart({required this.points, required this.neu});

  final List<DailySpendingPoint> points;
  final NeumorphicTheme neu;

  static const List<String> _dayAbbr = <String>[
    'M',
    'T',
    'W',
    'T',
    'F',
    'S',
    'S',
  ];

  @override
  Widget build(BuildContext context) {
    final maxVal = points.fold<int>(
      1,
      (prev, p) => math.max(prev, p.expenseCents),
    );
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final p in points)
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: FractionallySizedBox(
                      heightFactor: (p.expenseCents / maxVal).clamp(0.06, 1.0),
                      child: Container(
                        width: 18,
                        decoration: BoxDecoration(
                          color: p.expenseCents > 0
                              ? neu.accentColor
                              : neu.recessedColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _dayAbbr[p.date.weekday - 1],
                  style: textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
