import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_planner/app/app.dart';
import 'package:student_planner/core/providers/app_providers.dart';
import 'package:student_planner/features/budget/models/budget_transaction.dart';
import 'package:student_planner/features/budget/repositories/budget_repository.dart';
import 'package:student_planner/features/schedule/models/schedule_entry.dart';
import 'package:student_planner/features/schedule/repositories/schedule_repository.dart';
import 'package:student_planner/features/settings/models/app_settings.dart';
import 'package:student_planner/features/settings/repositories/settings_repository.dart';
import 'package:student_planner/features/tasks/models/task_item.dart';
import 'package:student_planner/features/tasks/repositories/task_repository.dart';

class _MemScheduleRepo implements ScheduleRepository {
  final List<ScheduleEntry> _items = [];
  @override
  Future<List<ScheduleEntry>> fetchAll() async => List.unmodifiable(_items);
  @override
  Future<List<ScheduleEntry>> fetchForStartup(DateTime today) => fetchAll();
  @override
  Future<void> upsert(ScheduleEntry e) async {
    _items.removeWhere((x) => x.id == e.id);
    _items.add(e);
  }

  @override
  Future<void> deleteById(String id) async =>
      _items.removeWhere((x) => x.id == id);
  @override
  Future<void> excludeOccurrence(ScheduleEntry s, DateTime d) async {}
}

class _MemTaskRepo implements TaskRepository {
  final List<TaskItem> _items = [];
  @override
  Future<List<TaskItem>> fetchAll() async => List.unmodifiable(_items);
  @override
  Future<List<TaskItem>> fetchOpenForStartup() async =>
      _items.where((t) => !t.isCompleted).toList(growable: false);
  @override
  Future<void> upsert(TaskItem t) async {
    _items.removeWhere((x) => x.id == t.id);
    _items.add(t);
  }

  @override
  Future<void> deleteById(String id) async =>
      _items.removeWhere((x) => x.id == id);
  @override
  Future<void> renameSubject({
    required String oldSubject,
    required String newSubject,
  }) async {}
}

class _MemBudgetRepo implements BudgetRepository {
  final List<BudgetTransaction> _txs = [];
  final Map<String, MonthlyBudgetConfig> _configs = {};
  final List<BudgetCategory> _cats = [];
  @override
  Future<List<BudgetTransaction>> fetchAll() async => List.unmodifiable(_txs);
  @override
  Future<List<BudgetTransaction>> fetchTransactionsInRange({
    required DateTime start,
    required DateTime end,
  }) async => List.unmodifiable(_txs);
  @override
  Future<List<BudgetTransaction>> fetchRecentTransactions({
    int limit = 3,
  }) async => _txs.take(limit).toList(growable: false);
  @override
  Future<List<BudgetTransaction>> fetchTransactionsPage({
    required int limit,
    required int offset,
  }) async => _txs.skip(offset).take(limit).toList(growable: false);
  @override
  Future<List<MonthlyBudgetConfig>> fetchMonthlyConfigsForKeys(
    List<String> yearMonths,
  ) async => _configs.values
      .where((c) => yearMonths.contains(c.yearMonth))
      .toList(growable: false);
  @override
  Future<void> upsertTransaction(BudgetTransaction tx) async {
    _txs.removeWhere((x) => x.id == tx.id);
    _txs.add(tx);
  }

  @override
  Future<void> deleteTransaction(String id) async =>
      _txs.removeWhere((x) => x.id == id);
  @override
  Future<List<MonthlyBudgetConfig>> fetchAllMonthlyConfigs() async =>
      _configs.values.toList();
  @override
  Future<void> upsertMonthlyConfig(MonthlyBudgetConfig c) async =>
      _configs[c.yearMonth] = c;
  @override
  Future<List<BudgetCategory>> fetchCustomCategories() async =>
      List.unmodifiable(_cats);
  @override
  Future<void> upsertCustomCategory(BudgetCategory c) async => _cats.add(c);
  @override
  Future<void> deleteCustomCategory(String id) async =>
      _cats.removeWhere((x) => x.id == id);
}

class _MemSettingsRepo implements SettingsRepository {
  AppSettings _s = const AppSettings();
  @override
  Future<AppSettings> loadSettings() async => _s;
  @override
  Future<void> saveSettings(AppSettings s) async => _s = s;
}

void main() {
  testWidgets('repro flow: allowance + expense + date picker + edit/delete', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          scheduleRepositoryProvider.overrideWithValue(_MemScheduleRepo()),
          taskRepositoryProvider.overrideWithValue(_MemTaskRepo()),
          budgetRepositoryProvider.overrideWithValue(_MemBudgetRepo()),
          settingsRepositoryProvider.overrideWithValue(_MemSettingsRepo()),
        ],
        child: const StudentPlannerApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Go to Budget
    await tester.tap(find.text('Budget').last);
    await tester.pumpAndSettle();

    // Open Allowance sheet, switch to Weekly, open Date Picker, select, save
    await tester.tap(find.text('Allowance'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Weekly'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '1000');
    await tester.tap(find.textContaining('Start Date:'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Weekly Allowance'));
    await tester.pumpAndSettle();

    // Open + Expense, switch to Income and back, open custom category, pick date, save
    await tester.tap(find.text('+ Expense'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Income').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Expense').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'NSTP Shirt');
    await tester.enterText(find.byType(TextFormField).at(1), '50');
    await tester.tap(find.byTooltip('Add Custom Category'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Uniforms');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Date:'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Expense'));
    await tester.pumpAndSettle();

    // Tap saved transaction -> Edit -> Save
    await tester.tap(find.text('NSTP Shirt'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Expense'));
    await tester.pumpAndSettle();

    // Tap saved transaction -> Delete
    await tester.tap(find.text('NSTP Shirt'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
  });
}
