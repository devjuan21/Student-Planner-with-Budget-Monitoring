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
/// - `Total Income = Monthly Allowance + Additional Income`
/// - `Total Expenses = Sum of Recorded Expenses`
/// - `Remaining Balance = Total Income - Total Expenses`
abstract final class BudgetLogic {
  /// Calculates the summary for a specific `YYYY-MM` month.
  static BudgetSummary calculateMonthSummary({
    required String yearMonth,
    required Map<String, MonthlyBudgetConfig> monthlyConfigs,
    required List<BudgetTransaction> transactions,
  }) {
    final config = monthlyConfigs[yearMonth];
    final allowanceCents = config?.allowanceCents ?? 0;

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
      spendingLimitCents: config?.spendingLimitCents,
      savingsGoalCents: config?.savingsGoalCents,
      categoryTotalsCents: categoryTotals,
    );
  }

  /// Calculates the summary across an inclusive `[start, end]` date range.
  ///
  /// Includes each covered month's allowance once (avoiding double-counting).
  static BudgetSummary calculateRangeSummary({
    required DateTime start,
    required DateTime end,
    required Map<String, MonthlyBudgetConfig> monthlyConfigs,
    required List<BudgetTransaction> transactions,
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
      allowanceCents += monthlyConfigs[ym]?.allowanceCents ?? 0;
    }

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
