import 'package:student_planner/core/utils/app_formatters.dart';
import 'package:student_planner/features/budget/models/budget_transaction.dart';

/// Monthly income vs expense point for report charts.
class MonthlyComparisonPoint {
  const MonthlyComparisonPoint({
    required this.yearMonth,
    required this.totalIncomeCents,
    required this.totalExpensesCents,
  });

  final String yearMonth;
  final int totalIncomeCents;
  final int totalExpensesCents;
}

/// Daily expense point for weekly spending trend charts.
class DailySpendingPoint {
  const DailySpendingPoint({required this.date, required this.expenseCents});

  final DateTime date;
  final int expenseCents;
}

/// Pure, integer-cent domain calculations for budget summaries and analytics.
///
/// Formulas:
/// - `Total Income = Period Allowance + Additional Income`
/// - `Total Expenses = Sum of Recorded Expenses in Period`
/// - `Remaining Balance = Total Income - Total Expenses`
abstract final class BudgetLogic {
  /// Returns the inclusive `(start, end)` bounds of the 7-day week containing
  /// [date], aligned to [weekStartDay] (`DateTime.monday` or `DateTime.sunday`).
  static (DateTime, DateTime) weekBoundsForDate(
    DateTime date, {
    int weekStartDay = DateTime.monday,
  }) {
    final d = AppFormatters.dateOnly(date);
    final diff = (d.weekday - weekStartDay + 7) % 7;
    final start = d.subtract(Duration(days: diff));
    final end = start.add(const Duration(days: 6));
    return (start, end);
  }

  /// Returns the inclusive `(start, end)` bounds for a `YYYY-MM` month key.
  static (DateTime, DateTime) monthBoundsForKey(String yearMonth) {
    final parts = yearMonth.split('-');
    final year = int.parse(parts[0]);
    final month = int.parse(parts[1]);
    return (DateTime(year, month, 1), DateTime(year, month + 1, 0));
  }

  /// Calculates the active period summary for [referenceDate].
  ///
  /// - If the month's config uses [AllowanceFrequency.weekly], tracks the
  ///   7-day week containing [referenceDate] aligned to [weekStartDay] and
  ///   includes only transactions inside that week.
  /// - Otherwise, tracks the full calendar month containing [referenceDate].
  static BudgetSummary calculateActivePeriodSummary({
    required DateTime referenceDate,
    required Map<String, MonthlyBudgetConfig> monthlyConfigs,
    required List<BudgetTransaction> transactions,
    int weekStartDay = DateTime.monday,
  }) {
    final d = AppFormatters.dateOnly(referenceDate);
    final ym = AppFormatters.yearMonthKey(d);
    final config = monthlyConfigs[ym];

    if (config != null &&
        config.allowanceFrequency == AllowanceFrequency.weekly &&
        config.allowanceCents > 0) {
      final (weekStart, weekEnd) = weekBoundsForDate(
        d,
        weekStartDay: weekStartDay,
      );
      final startDate = config.allowanceStartDate != null
          ? AppFormatters.dateOnly(config.allowanceStartDate!)
          : null;
      final isBeforeStart = startDate != null && weekEnd.isBefore(startDate);
      final allowanceCents = isBeforeStart ? 0 : config.allowanceCents;

      var additionalIncomeCents = 0;
      var totalExpensesCents = 0;
      final categoryTotals = <String, int>{};

      for (final tx in transactions) {
        final txDay = AppFormatters.dateOnly(tx.occurredAt);
        if (txDay.isBefore(weekStart) || txDay.isAfter(weekEnd)) continue;
        if (tx.type == BudgetTransactionType.income) {
          additionalIncomeCents += tx.amountCents;
        } else {
          totalExpensesCents += tx.amountCents;
          categoryTotals[tx.category] =
              (categoryTotals[tx.category] ?? 0) + tx.amountCents;
        }
      }

      return BudgetSummary(
        allowanceCents: allowanceCents,
        additionalIncomeCents: additionalIncomeCents,
        totalExpensesCents: totalExpensesCents,
        allowanceFrequency: AllowanceFrequency.weekly,
        periodStart: weekStart,
        periodEnd: weekEnd,
        spendingLimitCents: config.spendingLimitCents,
        savingsGoalCents: config.savingsGoalCents,
        categoryTotalsCents: categoryTotals,
      );
    }

    return calculateMonthSummary(
      yearMonth: ym,
      monthlyConfigs: monthlyConfigs,
      transactions: transactions,
      weekStartDay: weekStartDay,
    );
  }

  /// Calculates the summary for a specific `YYYY-MM` month.
  static BudgetSummary calculateMonthSummary({
    required String yearMonth,
    required Map<String, MonthlyBudgetConfig> monthlyConfigs,
    required List<BudgetTransaction> transactions,
    int weekStartDay = DateTime.monday,
  }) {
    final (monthStart, monthEnd) = monthBoundsForKey(yearMonth);
    final config = monthlyConfigs[yearMonth];

    int allowanceCents = 0;
    if (config != null && config.allowanceCents > 0) {
      if (config.allowanceFrequency == AllowanceFrequency.weekly) {
        allowanceCents = _weeklyAllowanceForRange(
          start: monthStart,
          end: monthEnd,
          monthlyConfigs: monthlyConfigs,
          weekStartDay: weekStartDay,
        );
      } else {
        final startDate = config.allowanceStartDate != null
            ? AppFormatters.dateOnly(config.allowanceStartDate!)
            : null;
        if (startDate == null || !monthEnd.isBefore(startDate)) {
          allowanceCents = config.allowanceCents;
        }
      }
    }

    var additionalIncomeCents = 0;
    var totalExpensesCents = 0;
    final categoryTotals = <String, int>{};

    for (final tx in transactions) {
      if (AppFormatters.yearMonthKey(tx.occurredAt) != yearMonth) continue;
      if (tx.type == BudgetTransactionType.income) {
        additionalIncomeCents += tx.amountCents;
      } else {
        totalExpensesCents += tx.amountCents;
        categoryTotals[tx.category] =
            (categoryTotals[tx.category] ?? 0) + tx.amountCents;
      }
    }

    return BudgetSummary(
      allowanceCents: allowanceCents,
      additionalIncomeCents: additionalIncomeCents,
      totalExpensesCents: totalExpensesCents,
      allowanceFrequency: config != null && config.allowanceCents > 0
          ? config.allowanceFrequency
          : null,
      periodStart: monthStart,
      periodEnd: monthEnd,
      spendingLimitCents: config?.spendingLimitCents,
      savingsGoalCents: config?.savingsGoalCents,
      categoryTotalsCents: categoryTotals,
    );
  }

  /// Counts weekly allowance contributions across distinct weeks overlapping
  /// `[start, end]` without double-counting or mixing with monthly allowances.
  static int _weeklyAllowanceForRange({
    required DateTime start,
    required DateTime end,
    required Map<String, MonthlyBudgetConfig> monthlyConfigs,
    required int weekStartDay,
  }) {
    var total = 0;
    var (weekStart, weekEnd) = weekBoundsForDate(
      start,
      weekStartDay: weekStartDay,
    );
    while (!weekStart.isAfter(end)) {
      final config =
          monthlyConfigs[AppFormatters.yearMonthKey(weekStart)] ??
          monthlyConfigs[AppFormatters.yearMonthKey(weekEnd)];
      if (config != null &&
          config.allowanceFrequency == AllowanceFrequency.weekly &&
          config.allowanceCents > 0) {
        final startDate = config.allowanceStartDate != null
            ? AppFormatters.dateOnly(config.allowanceStartDate!)
            : null;
        if (startDate == null || !weekEnd.isBefore(startDate)) {
          total += config.allowanceCents;
        }
      }
      weekStart = weekStart.add(const Duration(days: 7));
      weekEnd = weekStart.add(const Duration(days: 6));
    }
    return total;
  }

  /// Calculates the summary across an inclusive `[start, end]` date range.
  ///
  /// - Monthly allowances are included once per covered month.
  /// - Weekly allowances are included once per distinct covered week.
  /// Never mixes weekly and monthly allowances or double-counts them.
  static BudgetSummary calculateRangeSummary({
    required DateTime start,
    required DateTime end,
    required Map<String, MonthlyBudgetConfig> monthlyConfigs,
    required List<BudgetTransaction> transactions,
    int weekStartDay = DateTime.monday,
  }) {
    final s = AppFormatters.dateOnly(start);
    final e = AppFormatters.dateOnly(end);

    final coveredMonths = <String>{};
    var cursor = DateTime(s.year, s.month, 1);
    final lastMonth = DateTime(e.year, e.month, 1);
    while (!cursor.isAfter(lastMonth)) {
      coveredMonths.add(AppFormatters.yearMonthKey(cursor));
      cursor = DateTime(cursor.year, cursor.month + 1, 1);
    }

    var allowanceCents = 0;
    for (final ym in coveredMonths) {
      final config = monthlyConfigs[ym];
      if (config != null &&
          config.allowanceFrequency == AllowanceFrequency.monthly &&
          config.allowanceCents > 0) {
        final (_, monthEnd) = monthBoundsForKey(ym);
        final startDate = config.allowanceStartDate != null
            ? AppFormatters.dateOnly(config.allowanceStartDate!)
            : null;
        if (startDate == null || !monthEnd.isBefore(startDate)) {
          allowanceCents += config.allowanceCents;
        }
      }
    }

    allowanceCents += _weeklyAllowanceForRange(
      start: s,
      end: e,
      monthlyConfigs: monthlyConfigs,
      weekStartDay: weekStartDay,
    );

    var additionalIncomeCents = 0;
    var totalExpensesCents = 0;
    final categoryTotals = <String, int>{};

    for (final tx in transactions) {
      final d = AppFormatters.dateOnly(tx.occurredAt);
      if (d.isBefore(s) || d.isAfter(e)) continue;
      if (tx.type == BudgetTransactionType.income) {
        additionalIncomeCents += tx.amountCents;
      } else {
        totalExpensesCents += tx.amountCents;
        categoryTotals[tx.category] =
            (categoryTotals[tx.category] ?? 0) + tx.amountCents;
      }
    }

    final singleMonthConfig = coveredMonths.length == 1
        ? monthlyConfigs[coveredMonths.first]
        : null;

    return BudgetSummary(
      allowanceCents: allowanceCents,
      additionalIncomeCents: additionalIncomeCents,
      totalExpensesCents: totalExpensesCents,
      allowanceFrequency:
          singleMonthConfig != null && singleMonthConfig.allowanceCents > 0
          ? singleMonthConfig.allowanceFrequency
          : null,
      periodStart: s,
      periodEnd: e,
      spendingLimitCents: singleMonthConfig?.spendingLimitCents,
      savingsGoalCents: singleMonthConfig?.savingsGoalCents,
      categoryTotalsCents: categoryTotals,
    );
  }

  /// Computes a 7-day daily spending trend ending on [referenceDate].
  static List<DailySpendingPoint> weeklySpendingTrend(
    List<BudgetTransaction> transactions,
    DateTime referenceDate,
  ) {
    final end = AppFormatters.dateOnly(referenceDate);
    final start = end.subtract(const Duration(days: 6));
    final points = <DailySpendingPoint>[];

    for (var i = 0; i < 7; i++) {
      final day = start.add(Duration(days: i));
      var sum = 0;
      for (final tx in transactions) {
        if (tx.type == BudgetTransactionType.expense &&
            AppFormatters.isSameDay(tx.occurredAt, day)) {
          sum += tx.amountCents;
        }
      }
      points.add(DailySpendingPoint(date: day, expenseCents: sum));
    }
    return points;
  }

  /// Computes monthly income vs expense comparisons for the last [months]
  /// months ending on [referenceDate].
  static List<MonthlyComparisonPoint> monthlyComparison({
    required Map<String, MonthlyBudgetConfig> monthlyConfigs,
    required List<BudgetTransaction> transactions,
    required DateTime referenceDate,
    int months = 6,
  }) {
    final points = <MonthlyComparisonPoint>[];
    for (var i = months - 1; i >= 0; i--) {
      final dt = DateTime(referenceDate.year, referenceDate.month - i, 1);
      final ym = AppFormatters.yearMonthKey(dt);
      final summary = calculateMonthSummary(
        yearMonth: ym,
        monthlyConfigs: monthlyConfigs,
        transactions: transactions,
      );
      points.add(
        MonthlyComparisonPoint(
          yearMonth: ym,
          totalIncomeCents: summary.totalIncomeCents,
          totalExpensesCents: summary.totalExpensesCents,
        ),
      );
    }
    return points;
  }
}
