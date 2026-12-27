import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/utils/app_formatters.dart';
import 'package:student_planner/data/database/database_provider.dart';
import 'package:student_planner/features/budget/models/budget_transaction.dart';
import 'package:student_planner/features/budget/repositories/budget_repository.dart';
import 'package:student_planner/features/budget/services/budget_service.dart';
import 'package:student_planner/features/notifications/services/local_notification_service.dart';
import 'package:student_planner/features/schedule/models/schedule_entry.dart';
import 'package:student_planner/features/schedule/repositories/schedule_repository.dart';
import 'package:student_planner/features/settings/models/app_settings.dart';
import 'package:student_planner/features/settings/repositories/settings_repository.dart';
import 'package:student_planner/features/settings/services/backup_service.dart';
import 'package:student_planner/features/tasks/models/task_item.dart';
import 'package:student_planner/features/tasks/repositories/task_repository.dart';
import 'package:uuid/uuid.dart';

const _uuid = Uuid();

/// Notification scheduler provider (overridden with [LocalNotificationService]
/// in `main.dart`; defaults to [NoOpNotificationScheduler] in tests).
final notificationSchedulerProvider = Provider<NotificationScheduler>(
  (ref) => const NoOpNotificationScheduler(),
);

final backupServiceProvider = Provider<BackupService>(
  (ref) => BackupService(ref.watch(appDatabaseProvider)),
);

final scheduleRepositoryProvider = Provider<ScheduleRepository>(
  (ref) => SqliteScheduleRepository(ref.watch(appDatabaseProvider)),
);

final taskRepositoryProvider = Provider<TaskRepository>(
  (ref) => SqliteTaskRepository(ref.watch(appDatabaseProvider)),
);

final budgetRepositoryProvider = Provider<BudgetRepository>(
  (ref) => SqliteBudgetRepository(ref.watch(appDatabaseProvider)),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SqliteSettingsRepository(ref.watch(appDatabaseProvider)),
);

/// Single-pass startup data bundle preloaded while the branded splash screen
/// is visible so providers mount with immediate data and never double-query
/// SQLite during launch.
@immutable
class AppStartupPreload {
  const AppStartupPreload({
    required this.settings,
    required this.schedules,
    required this.tasks,
    required this.budgetState,
  });

  final AppSettings settings;
  final List<ScheduleEntry> schedules;
  final List<TaskItem> tasks;
  final BudgetState budgetState;
}

final appStartupPreloadProvider = Provider<AppStartupPreload?>((ref) => null);

// ---------------------------------------------------------------------------
// Settings State
// ---------------------------------------------------------------------------

class SettingsNotifier extends AsyncNotifier<AppSettings> {
  bool _consumedPreload = false;

  @override
  Future<AppSettings> build() async {
    final preload = ref.read(appStartupPreloadProvider);
    if (!_consumedPreload && preload != null) {
      _consumedPreload = true;
      return preload.settings;
    }
    return ref.watch(settingsRepositoryProvider).loadSettings();
  }

  Future<void> updateSettings(AppSettings next) async {
    state = AsyncData(next);
    await ref.read(settingsRepositoryProvider).saveSettings(next);

    // Resync local notifications whenever reminder preferences change.
    final schedules = ref.read(schedulesProvider).value ?? const [];
    final tasks = ref.read(tasksProvider).value ?? const [];
    await ref
        .read(notificationSchedulerProvider)
        .resyncAll(schedules: schedules, tasks: tasks, settings: next);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final current = state.value ?? const AppSettings();
    await updateSettings(current.copyWith(themeMode: mode));
  }

  Future<void> reload() async {
    state = AsyncData(
      await ref.read(settingsRepositoryProvider).loadSettings(),
    );
  }
}

final settingsProvider = AsyncNotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

// ---------------------------------------------------------------------------
// Schedules State
// ---------------------------------------------------------------------------

class SchedulesNotifier extends AsyncNotifier<List<ScheduleEntry>> {
  bool _consumedPreload = false;

  @override
  Future<List<ScheduleEntry>> build() async {
    final preload = ref.read(appStartupPreloadProvider);
    if (!_consumedPreload && preload != null) {
      _consumedPreload = true;
      return preload.schedules;
    }
    return ref.watch(scheduleRepositoryProvider).fetchAll();
  }

  Future<void> saveSchedule(ScheduleEntry entry) async {
    final repo = ref.read(scheduleRepositoryProvider);
    await repo.upsert(entry);
    final updated = await repo.fetchAll();
    state = AsyncData(updated);

    final settings = ref.read(settingsProvider).value ?? const AppSettings();
    await ref
        .read(notificationSchedulerProvider)
        .scheduleForScheduleEntry(entry, settings);
  }

  /// Edits a single occurrence of a recurring schedule by excluding [date]
  /// from [series] and saving [singleOverride] as a one-time entry.
  Future<void> editSingleOccurrence({
    required ScheduleEntry series,
    required DateTime occurrenceDate,
    required ScheduleEntry singleOverride,
  }) async {
    final repo = ref.read(scheduleRepositoryProvider);
    await repo.excludeOccurrence(series, occurrenceDate);
    final standalone = singleOverride.copyWith(
      id: _uuid.v4(),
      date: AppFormatters.dateOnly(occurrenceDate),
      recurrence: ScheduleRecurrence.none,
      recurrenceDays: const <int>[],
      clearRecurrenceUntil: true,
      excludedDates: const <String>[],
    );
    await repo.upsert(standalone);
    final updated = await repo.fetchAll();
    state = AsyncData(updated);

    final settings = ref.read(settingsProvider).value ?? const AppSettings();
    final scheduler = ref.read(notificationSchedulerProvider);
    await scheduler.scheduleForScheduleEntry(standalone, settings);
  }

  Future<void> deleteSingleOccurrence({
    required ScheduleEntry series,
    required DateTime occurrenceDate,
  }) async {
    final repo = ref.read(scheduleRepositoryProvider);
    await repo.excludeOccurrence(series, occurrenceDate);
    state = AsyncData(await repo.fetchAll());
  }

  Future<void> deleteSchedule(String id) async {
    final repo = ref.read(scheduleRepositoryProvider);
    await repo.deleteById(id);
    state = AsyncData(await repo.fetchAll());
    await ref
        .read(notificationSchedulerProvider)
        .cancelForRecordId('schedule:$id');
  }

  Future<void> reload() async {
    state = AsyncData(await ref.read(scheduleRepositoryProvider).fetchAll());
  }
}

final schedulesProvider =
    AsyncNotifierProvider<SchedulesNotifier, List<ScheduleEntry>>(
      SchedulesNotifier.new,
    );

// ---------------------------------------------------------------------------
// Tasks State
// ---------------------------------------------------------------------------

class TasksNotifier extends AsyncNotifier<List<TaskItem>> {
  bool _consumedPreload = false;

  @override
  Future<List<TaskItem>> build() async {
    final preload = ref.read(appStartupPreloadProvider);
    if (!_consumedPreload && preload != null) {
      _consumedPreload = true;
      return preload.tasks;
    }
    return ref.watch(taskRepositoryProvider).fetchAll();
  }

  Future<void> saveTask(TaskItem task) async {
    final repo = ref.read(taskRepositoryProvider);
    await repo.upsert(task);
    state = AsyncData(await repo.fetchAll());

    final settings = ref.read(settingsProvider).value ?? const AppSettings();
    await ref
        .read(notificationSchedulerProvider)
        .scheduleForTask(task, settings);
  }

  Future<void> toggleCompleted(TaskItem task) async {
    final nextStatus = task.isCompleted
        ? TaskStatus.pending
        : TaskStatus.completed;
    final updated = task.copyWith(
      status: nextStatus,
      completedAt: nextStatus == TaskStatus.completed ? DateTime.now() : null,
      clearCompletedAt: nextStatus != TaskStatus.completed,
    );
    await saveTask(updated);
  }

  Future<void> deleteTask(String id) async {
    final repo = ref.read(taskRepositoryProvider);
    await repo.deleteById(id);
    state = AsyncData(await repo.fetchAll());
    await ref.read(notificationSchedulerProvider).cancelForRecordId('task:$id');
  }

  Future<void> reload() async {
    state = AsyncData(await ref.read(taskRepositoryProvider).fetchAll());
  }
}

final tasksProvider = AsyncNotifierProvider<TasksNotifier, List<TaskItem>>(
  TasksNotifier.new,
);

// ---------------------------------------------------------------------------
// Budget State
// ---------------------------------------------------------------------------

@immutable
class BudgetState {
  const BudgetState({
    required this.transactions,
    required this.monthlyConfigs,
    required this.customCategories,
  });

  final List<BudgetTransaction> transactions;
  final Map<String, MonthlyBudgetConfig> monthlyConfigs;
  final List<BudgetCategory> customCategories;

  BudgetSummary summaryForMonth(
    DateTime month, {
    int weekStartDay = DateTime.monday,
  }) {
    return BudgetLogic.calculateMonthSummary(
      yearMonth: AppFormatters.yearMonthKey(month),
      monthlyConfigs: monthlyConfigs,
      transactions: transactions,
      weekStartDay: weekStartDay,
    );
  }

  BudgetSummary summaryForActivePeriod(
    DateTime referenceDate, {
    int weekStartDay = DateTime.monday,
  }) {
    return BudgetLogic.calculateActivePeriodSummary(
      referenceDate: referenceDate,
      monthlyConfigs: monthlyConfigs,
      transactions: transactions,
      weekStartDay: weekStartDay,
    );
  }

  List<String> categoriesForType(BudgetTransactionType type) {
    final defaults = type == BudgetTransactionType.expense
        ? defaultExpenseCategories
        : defaultIncomeCategories;
    final customNames = customCategories
        .where((c) => c.type == type)
        .map((c) => c.name);
    return <String>{...defaults, ...customNames}.toList(growable: false);
  }
}

class BudgetNotifier extends AsyncNotifier<BudgetState> {
  bool _consumedPreload = false;

  @override
  Future<BudgetState> build() async {
    final preload = ref.read(appStartupPreloadProvider);
    if (!_consumedPreload && preload != null) {
      _consumedPreload = true;
      return preload.budgetState;
    }
    return _loadAll();
  }

  Future<BudgetState> _loadAll() async {
    final repo = ref.watch(budgetRepositoryProvider);
    final transactions = await repo.fetchAll();
    final configsList = await repo.fetchAllMonthlyConfigs();
    final configs = <String, MonthlyBudgetConfig>{
      for (final c in configsList) c.yearMonth: c,
    };
    final customCategories = await repo.fetchCustomCategories();
    return BudgetState(
      transactions: transactions,
      monthlyConfigs: configs,
      customCategories: customCategories,
    );
  }

  Future<void> saveTransaction(BudgetTransaction tx) async {
    final repo = ref.read(budgetRepositoryProvider);
    await repo.upsertTransaction(tx);
    state = AsyncData(await _loadAll());
  }

  Future<void> deleteTransaction(String id) async {
    final repo = ref.read(budgetRepositoryProvider);
    await repo.deleteTransaction(id);
    state = AsyncData(await _loadAll());
  }

  Future<void> saveMonthlyConfig(MonthlyBudgetConfig config) async {
    final repo = ref.read(budgetRepositoryProvider);
    await repo.upsertMonthlyConfig(config);
    state = AsyncData(await _loadAll());
  }

  Future<void> addCustomCategory(
    String name,
    BudgetTransactionType type,
  ) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final repo = ref.read(budgetRepositoryProvider);
    await repo.upsertCustomCategory(
      BudgetCategory(id: _uuid.v4(), name: trimmed, type: type),
    );
    state = AsyncData(await _loadAll());
  }

  Future<void> deleteCustomCategory(String id) async {
    final repo = ref.read(budgetRepositoryProvider);
    await repo.deleteCustomCategory(id);
    state = AsyncData(await _loadAll());
  }

  Future<void> reload() async {
    state = AsyncData(await _loadAll());
  }
}

final budgetProvider = AsyncNotifierProvider<BudgetNotifier, BudgetState>(
  BudgetNotifier.new,
);
