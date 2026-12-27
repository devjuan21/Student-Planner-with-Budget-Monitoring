import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/constants/app_breakpoints.dart';
import 'package:student_planner/core/neumorphic/neumorphic_buttons.dart';
import 'package:student_planner/core/neumorphic/neumorphic_containers.dart';
import 'package:student_planner/core/neumorphic/neumorphic_paths.dart';
import 'package:student_planner/core/neumorphic/neumorphic_segmented_track.dart';
import 'package:student_planner/core/neumorphic/neumorphic_surface_system.dart';
import 'package:student_planner/core/neumorphic/neumorphic_tokens.dart';
import 'package:student_planner/core/providers/app_providers.dart';
import 'package:student_planner/core/router/app_routes.dart';
import 'package:student_planner/core/utils/app_formatters.dart';
import 'package:student_planner/core/widgets/empty_state_view.dart';
import 'package:student_planner/core/widgets/responsive_page_container.dart';
import 'package:student_planner/features/budget/models/budget_transaction.dart';
import 'package:student_planner/features/budget/presentation/budget_form_sheets.dart';
import 'package:student_planner/features/settings/models/app_settings.dart';

class BudgetScreen extends ConsumerStatefulWidget {
  const BudgetScreen({super.key});

  @override
  ConsumerState<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends ConsumerState<BudgetScreen> {
  static const int _pageSize = 25;
  static const List<String> _monthNames = <String>[
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  late DateTime _selectedMonth;
  late DateTime _referenceDate;
  int _typeFilterIndex = 0; // 0 = All, 1 = Expenses, 2 = Income
  String _searchQuery = '';
  int _visibleTransactionCount = _pageSize;

  @override
  void initState() {
    super.initState();
    final now = AppFormatters.dateOnly(DateTime.now());
    _referenceDate = now;
    _selectedMonth = DateTime(now.year, now.month, 1);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(budgetProvider.notifier).hydrateFullHistoryIfNeeded();
      }
    });
  }

  void _stepMonth(int delta) {
    ref.read(budgetProvider.notifier).hydrateFullHistoryIfNeeded();
    setState(() {
      _visibleTransactionCount = _pageSize;
      _selectedMonth = DateTime(
        _selectedMonth.year,
        _selectedMonth.month + delta,
        1,
      );
      final today = AppFormatters.dateOnly(DateTime.now());
      _referenceDate =
          (today.year == _selectedMonth.year &&
              today.month == _selectedMonth.month)
          ? today
          : _selectedMonth;
    });
  }

  void _stepWeek(int deltaWeeks) {
    ref.read(budgetProvider.notifier).hydrateFullHistoryIfNeeded();
    setState(() {
      _visibleTransactionCount = _pageSize;
      _referenceDate = _referenceDate.add(Duration(days: 7 * deltaWeeks));
      _selectedMonth = DateTime(_referenceDate.year, _referenceDate.month, 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final budgetAsync = ref.watch(budgetProvider);
    final settings = ref.watch(settingsProvider).value ?? const AppSettings();
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final neu = NeumorphicTheme.of(context);
    final ym = AppFormatters.yearMonthKey(_selectedMonth);

    return ResponsiveScrollPage(
      children: [
        // Month navigation header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            NeumorphicCircleButton(
              icon: Icons.chevron_left_rounded,
              tooltip: 'Previous Month',
              size: NeumorphicSizes.circleActionSm,
              onPressed: () => _stepMonth(-1),
            ),
            Text(
              '${_monthNames[_selectedMonth.month - 1]} ${_selectedMonth.year}',
              style: textTheme.titleMedium,
            ),
            NeumorphicCircleButton(
              icon: Icons.chevron_right_rounded,
              tooltip: 'Next Month',
              size: NeumorphicSizes.circleActionSm,
              onPressed: () => _stepMonth(1),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        budgetAsync.when(
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: CircularProgressIndicator(),
            ),
          ),
          error: (err, _) => SecondarySurfaceContainer(
            child: Text('Could not load budget: $err'),
          ),
          data: (budgetState) {
            final monthConfig = budgetState.monthlyConfigs[ym];
            final summary = budgetState.summaryForActivePeriod(
              _referenceDate,
              weekStartDay: settings.weekStartDay,
            );
            final isWeekly =
                summary.allowanceFrequency == AllowanceFrequency.weekly;
            final monthTransactions = budgetState.transactions
                .where((tx) {
                  if (isWeekly &&
                      summary.periodStart != null &&
                      summary.periodEnd != null) {
                    final d = AppFormatters.dateOnly(tx.occurredAt);
                    if (d.isBefore(summary.periodStart!) ||
                        d.isAfter(summary.periodEnd!)) {
                      return false;
                    }
                  } else if (AppFormatters.yearMonthKey(tx.occurredAt) != ym) {
                    return false;
                  }
                  if (_typeFilterIndex == 1 &&
                      tx.type != BudgetTransactionType.expense) {
                    return false;
                  }
                  if (_typeFilterIndex == 2 &&
                      tx.type != BudgetTransactionType.income) {
                    return false;
                  }
                  final q = _searchQuery.trim().toLowerCase();
                  if (q.isNotEmpty) {
                    final mTitle = tx.title.toLowerCase().contains(q);
                    final mCat = tx.category.toLowerCase().contains(q);
                    final mSource = (tx.source ?? '').toLowerCase().contains(q);
                    if (!mTitle && !mCat && !mSource) return false;
                  }
                  return true;
                })
                .toList(growable: false);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NeumorphicSculptedPanel(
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
                          'Budget Summary',
                          style: textTheme.titleMedium?.copyWith(fontSize: 17),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  cornerAction: NeumorphicCircleButton(
                    icon: Icons.bar_chart_outlined,
                    tooltip: 'Open Reports',
                    size: NeumorphicSizes.circleActionMd,
                    iconSize: NeumorphicSizes.iconMd,
                    iconColor: neu.accentColor,
                    onPressed: () => context.go(AppRoutes.reports),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SecondarySurfaceContainer(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 16,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isWeekly
                                            ? 'Remaining Weekly Allowance'
                                            : 'Remaining Balance',
                                        style: textTheme.bodyMedium?.copyWith(
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        summary.hasBudgetData
                                            ? AppFormatters.formatCurrency(
                                                summary.remainingBalanceCents,
                                                settings,
                                              )
                                            : '—',
                                        style: textTheme.headlineSmall?.copyWith(
                                          color:
                                              summary.remainingBalanceCents < 0
                                              ? colorScheme.error
                                              : colorScheme.onSurface,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (summary.allowanceFrequency != null)
                                  NeumorphicFilterPill(
                                    label: summary.allowanceFrequency!.label,
                                    isSelected: true,
                                    showCheckmark: false,
                                    onTap: null,
                                  ),
                              ],
                            ),
                            if (summary.periodStart != null &&
                                summary.periodEnd != null) ...[
                              const SizedBox(height: AppSpacing.xs),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Period: ${AppFormatters.formatDate(summary.periodStart!, settings)} – ${AppFormatters.formatDate(summary.periodEnd!, settings)}',
                                      style: textTheme.labelSmall?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                  if (isWeekly) ...[
                                    NeumorphicFilterPill(
                                      label: 'Prev',
                                      showCheckmark: false,
                                      onTap: () => _stepWeek(-1),
                                    ),
                                    const SizedBox(width: 6),
                                    NeumorphicFilterPill(
                                      label: 'Next',
                                      showCheckmark: false,
                                      onTap: () => _stepWeek(1),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                            if (summary.hasBudgetData) ...[
                              const SizedBox(height: AppSpacing.sm),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: Text(
                                      'Allowance: ${AppFormatters.formatCurrency(summary.allowanceCents, settings)}',
                                      style: textTheme.bodySmall?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Text(
                                    'Expenses: ${AppFormatters.formatCurrency(summary.totalExpensesCents, settings)}',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                              if (summary.additionalIncomeCents > 0) ...[
                                const SizedBox(height: 2),
                                Text(
                                  'Additional Income: ${AppFormatters.formatCurrency(summary.additionalIncomeCents, settings)}',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ],
                          ],
                        ),
                      ),
                      if (summary.spendingLimitProgress != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Spending Limit',
                              style: textTheme.labelMedium,
                            ),
                            Text(
                              '${AppFormatters.formatCurrency(summary.totalExpensesCents, settings)} / '
                              '${AppFormatters.formatCurrency(summary.spendingLimitCents!, settings)}',
                              style: textTheme.labelSmall?.copyWith(
                                color: summary.spendingLimitProgress! > 1.0
                                    ? colorScheme.error
                                    : colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: summary.spendingLimitProgress!.clamp(
                              0.0,
                              1.0,
                            ),
                            minHeight: 8,
                          ),
                        ),
                      ],
                      if (summary.savingsGoalProgress != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Savings Goal', style: textTheme.labelMedium),
                            Text(
                              '${(summary.savingsGoalProgress! * 100).round()}% of '
                              '${AppFormatters.formatCurrency(summary.savingsGoalCents!, settings)}',
                              style: textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: summary.savingsGoalProgress!,
                            minHeight: 8,
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          NeumorphicPillButton(
                            label: 'Allowance',
                            icon: Icons.tune_rounded,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            onPressed: () => showMonthlyBudgetSheet(
                              context,
                              month: _selectedMonth,
                              existing: monthConfig,
                            ),
                          ),
                          NeumorphicPillButton(
                            label: '+ Expense',
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            onPressed: () => showTransactionFormSheet(
                              context,
                              initialType: BudgetTransactionType.expense,
                            ),
                          ),
                          NeumorphicPillButton(
                            label: '+ Income',
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            onPressed: () => showTransactionFormSheet(
                              context,
                              initialType: BudgetTransactionType.income,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Search & type filter for transaction history
                NeumorphicSearchField(
                  hintText: 'Search transactions or categories...',
                  onChanged: (v) => setState(() {
                    _searchQuery = v;
                    _visibleTransactionCount = _pageSize;
                  }),
                ),
                const SizedBox(height: AppSpacing.sm),
                NeumorphicSegmentedTrack(
                  labels: const <String>['All', 'Expenses', 'Income'],
                  selectedIndex: _typeFilterIndex,
                  onSelected: (index) => setState(() {
                    _typeFilterIndex = index;
                    _visibleTransactionCount = _pageSize;
                  }),
                ),
                const SizedBox(height: AppSpacing.md),

                MainSurfaceContainer(
                  organicPreset: OrganicRadiusPreset.pebble,
                  child: monthTransactions.isEmpty
                      ? EmptyStateView(
                          icon: Icons.account_balance_wallet_outlined,
                          title: 'No budget records yet',
                          description: 'Your allowances, spending limits, and recorded expenses will appear here once added.',
                          compact: true,
                          action: NeumorphicPillButton(
                            label: 'Add Expense',
                            icon: Icons.add_rounded,
                            onPressed: () => showTransactionFormSheet(
                              context,
                              initialType: BudgetTransactionType.expense,
                            ),
                          ),
                        )
                      : Column(
                          children: [
                            for (
                              var i = 0;
                              i <
                                  monthTransactions.length.clamp(
                                    0,
                                    _visibleTransactionCount,
                                  );
                              i++
                            ) ...[
                              if (i > 0) const Divider(height: 12),
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(
                                  monthTransactions[i].type ==
                                          BudgetTransactionType.income
                                      ? Icons.arrow_downward_rounded
                                      : Icons.arrow_upward_rounded,
                                  color: neu.accentColor,
                                ),
                                title: Text(monthTransactions[i].title),
                                subtitle: Text(
                                  '${monthTransactions[i].category} • '
                                  '${AppFormatters.formatDate(monthTransactions[i].occurredAt, settings)}',
                                ),
                                trailing: Text(
                                  '${monthTransactions[i].type == BudgetTransactionType.income ? '+' : '-'}'
                                  '${AppFormatters.formatCurrency(monthTransactions[i].amountCents, settings)}',
                                  style: textTheme.titleSmall?.copyWith(
                                    color:
                                        monthTransactions[i].type ==
                                            BudgetTransactionType.income
                                        ? neu.accentColor
                                        : colorScheme.onSurface,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                onTap: () => showTransactionDetailSheet(
                                  context,
                                  ref,
                                  monthTransactions[i],
                                ),
                              ),
                            ],
                            if (monthTransactions.length >
                                _visibleTransactionCount) ...[
                              const SizedBox(height: AppSpacing.md),
                              NeumorphicPillButton(
                                label:
                                    'Show More (${monthTransactions.length - _visibleTransactionCount} remaining)',
                                icon: Icons.expand_more_rounded,
                                onPressed: () => setState(
                                  () => _visibleTransactionCount += _pageSize,
                                ),
                              ),
                            ],
                          ],
                        ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
