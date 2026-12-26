import 'package:flutter_test/flutter_test.dart';
import 'package:student_planner/core/utils/app_formatters.dart';
import 'package:student_planner/features/budget/models/budget_transaction.dart';
import 'package:student_planner/features/budget/services/budget_service.dart';
import 'package:student_planner/features/schedule/models/schedule_entry.dart';
import 'package:student_planner/features/schedule/services/schedule_service.dart';
import 'package:student_planner/features/tasks/models/task_item.dart';
import 'package:student_planner/features/tasks/services/task_service.dart';

void main() {
  group('BudgetLogic calculations', () {
    test(
      'computes income, expenses, remaining balance, and negative balance',
      () {
        final configs = <String, MonthlyBudgetConfig>{
          '2026-12': MonthlyBudgetConfig(
            yearMonth: '2026-12',
            allowanceCents: 100000, // $1,000.00
            spendingLimitCents: 80000,
            savingsGoalCents: 25000,
            updatedAt: DateTime(2026, 12, 1),
          ),
        };
        final txs = <BudgetTransaction>[
          BudgetTransaction(
            id: 'i1',
            title: 'Tutoring',
            amountCents: 20000, // $200.00
            type: BudgetTransactionType.income,
            category: 'Freelance',
            occurredAt: DateTime(2026, 12, 5),
            createdAt: DateTime(2026, 12, 5),
          ),
          BudgetTransaction(
            id: 'e1',
            title: 'Lunch',
            amountCents: 1550, // $15.50
            type: BudgetTransactionType.expense,
            category: 'Food & Dining',
            occurredAt: DateTime(2026, 12, 6),
            createdAt: DateTime(2026, 12, 6),
          ),
          BudgetTransaction(
            id: 'e2',
            title: 'Books',
            amountCents: 4500, // $45.00
            type: BudgetTransactionType.expense,
            category: 'Books & Printing',
            occurredAt: DateTime(2026, 12, 8),
            createdAt: DateTime(2026, 12, 8),
          ),
          // Different month transaction should not affect 2026-12
          BudgetTransaction(
            id: 'e3',
            title: 'Nov Transit',
            amountCents: 9999,
            type: BudgetTransactionType.expense,
            category: 'Transport',
            occurredAt: DateTime(2026, 11, 20),
            createdAt: DateTime(2026, 11, 20),
          ),
        ];

        final summary = BudgetLogic.calculateMonthSummary(
          yearMonth: '2026-12',
          monthlyConfigs: configs,
          transactions: txs,
        );

        expect(summary.totalIncomeCents, 120000);
        expect(summary.totalExpensesCents, 6050);
        expect(summary.remainingBalanceCents, 113950);
        expect(summary.categoryTotalsCents['Food & Dining'], 1550);
        expect(summary.categoryTotalsCents['Books & Printing'], 4500);
        expect(summary.categoryTotalsCents.containsKey('Transport'), isFalse);

        // Negative balance case
        final overspent = BudgetLogic.calculateMonthSummary(
          yearMonth: '2026-11',
          monthlyConfigs: configs,
          transactions: txs,
        );
        expect(overspent.totalIncomeCents, 0);
        expect(overspent.totalExpensesCents, 9999);
        expect(overspent.remainingBalanceCents, -9999);
      },
    );

    test('range calculation does not double-count monthly allowance', () {
      final configs = <String, MonthlyBudgetConfig>{
        '2026-12': MonthlyBudgetConfig(
          yearMonth: '2026-12',
          allowanceCents: 50000,
          updatedAt: DateTime(2026, 12, 1),
        ),
      };
      final summary = BudgetLogic.calculateRangeSummary(
        start: DateTime(2026, 12, 1),
        end: DateTime(2026, 12, 31),
        monthlyConfigs: configs,
        transactions: const [],
      );
      expect(summary.allowanceCents, 50000);
      expect(summary.totalIncomeCents, 50000);
    });

    test('currency parser validates decimal inputs accurately', () {
      expect(AppFormatters.parseCurrencyToCents('125.50'), 12550);
      expect(AppFormatters.parseCurrencyToCents('1,200.05'), 120005);
      expect(AppFormatters.parseCurrencyToCents('0'), 0);
      expect(AppFormatters.parseCurrencyToCents('-10'), isNull);
      expect(AppFormatters.parseCurrencyToCents('abc'), isNull);
    });
  });

  group('TaskLogic calculations', () {
    test('tracks completion rate and overdue tasks accurately', () {
      final now = DateTime(2026, 12, 26, 12, 0);
      final tasks = <TaskItem>[
        TaskItem(
          id: '1',
          title: 'Past due pending',
          dueDate: DateTime(2026, 12, 24),
          priority: TaskPriority.high,
          status: TaskStatus.pending,
          createdAt: DateTime(2026, 12, 1),
        ),
        TaskItem(
          id: '2',
          title: 'Past due completed',
          dueDate: DateTime(2026, 12, 20),
          priority: TaskPriority.medium,
          status: TaskStatus.completed,
          createdAt: DateTime(2026, 12, 1),
          completedAt: DateTime(2026, 12, 19),
        ),
        TaskItem(
          id: '3',
          title: 'Future task',
          dueDate: DateTime(2026, 12, 30),
          priority: TaskPriority.low,
          status: TaskStatus.inProgress,
          createdAt: DateTime(2026, 12, 2),
        ),
      ];

      expect(TaskLogic.overdueTasks(tasks, now).map((t) => t.id), ['1']);
      expect(TaskLogic.completionPercentage(tasks), closeTo(33.33, 0.1));
    });
  });

  group('ScheduleLogic recurrence & conflict detection', () {
    test(
      'expands weekly schedules, respects exclusions, and finds conflicts',
      () {
        // 2026-12-21 is Monday
        final mathClass = ScheduleEntry(
          id: 's1',
          title: 'Calculus',
          date: DateTime(2026, 12, 21),
          startMinutes: 9 * 60,
          endMinutes: 10 * 60 + 30,
          category: ScheduleCategory.classSession,
          recurrence: ScheduleRecurrence.weekly,
          recurrenceDays: const [DateTime.monday, DateTime.wednesday],
          excludedDates: const ['2026-12-23'],
          createdAt: DateTime(2026, 12, 1),
        );

        expect(mathClass.occursOn(DateTime(2026, 12, 21)), isTrue); // Mon
        expect(mathClass.occursOn(DateTime(2026, 12, 22)), isFalse); // Tue
        expect(mathClass.occursOn(DateTime(2026, 12, 23)), isFalse); // Excluded
        expect(mathClass.occursOn(DateTime(2026, 12, 28)), isTrue); // Next Mon

        final overlapping = ScheduleEntry(
          id: 's2',
          title: 'Lab',
          date: DateTime(2026, 12, 28),
          startMinutes: 10 * 60,
          endMinutes: 11 * 60,
          category: ScheduleCategory.classSession,
          recurrence: ScheduleRecurrence.none,
          createdAt: DateTime(2026, 12, 1),
        );
        expect(ScheduleLogic.findConflicts([mathClass], overlapping).length, 1);

        final adjacent = overlapping.copyWith(
          id: 's3',
          startMinutes: 10 * 60 + 30,
          endMinutes: 11 * 60 + 30,
        );
        expect(ScheduleLogic.findConflicts([mathClass], adjacent), isEmpty);
      },
    );
  });
}
