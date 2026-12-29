import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/utils/app_formatters.dart';
import 'package:student_planner/core/utils/startup_perf_tracker.dart';
import 'package:student_planner/data/database/database_provider.dart';
import 'package:student_planner/features/budget/models/budget_transaction.dart';
import 'package:student_planner/features/budget/repositories/budget_repository.dart';
import 'package:student_planner/features/budget/services/budget_service.dart';
import 'package:student_planner/features/notifications/services/local_notification_service.dart';
import 'package:student_planner/features/schedule/models/schedule_entry.dart';
import 'package:student_planner/features/schedule/repositories/schedule_repository.dart';
import 'package:student_planner/features/schedule/services/schedule_service.dart';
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

/// Essential startup data bundle preloaded while the branded splash screen is
/// visible so Dashboard mounts immediately without blocking on historical
/// records, reports, or notification channel setup.
@immutable
class AppStartupPreload {
  const AppStartupPreload({
    required this.settings,
    required this.schedules,
    required this.tasks,
    required this.budgetState,
    this.isPartialStartupSnapshot = false,
  });

  final AppSettings settings;
  final List<ScheduleEntry> schedules;
  final List<TaskItem> tasks;
  final BudgetState budgetState;

  /// When `true`, only active/current-period records were preloaded before
  /// showing Dashboard; full historical records are hydrated asynchronously
  /// after Dashboard's first interactive frame.
  final bool isPartialStartupSnapshot;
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
  bool _fullHistoryLoaded = false;
  int _mutationEpoch = 0;
  Future<void>? _hydrationFuture;

  @override
  Future<List<ScheduleEntry>> build() async {
    final preload = ref.read(appStartupPreloadProvider);
    if (!_consumedPreload && preload != null) {
      _consumedPreload = true;
      _fullHistoryLoaded = !preload.isPartialStartupSnapshot;
      return preload.schedules;
    }
    _fullHistoryLoaded = true;
    return ref.watch(scheduleRepositoryProvider).fetchAll();
  }

  /// Lazily hydrates historical past one-time schedule entries in the
  /// background after Dashboard becomes interactive.
  Future<void> hydrateFullHistoryIfNeeded() {
    if (_fullHistoryLoaded) return Future<void>.value();
    final inFlight = _hydrationFuture;
    if (inFlight != null) return inFlight;

    final startEpoch = _mutationEpoch;
    final future = () async {
      final all = await ref.read(scheduleRepositoryProvider).fetchAll();
      if (_mutationEpoch != startEpoch) return;
      _fullHistoryLoaded = true;
      state = AsyncData(all);
    }();

    _hydrationFuture = future;
    return future.whenComplete(() {
      if (identical(_hydrationFuture, future)) {
        _hydrationFuture = null;
      }
    });
  }

  Future<void> saveSchedule(ScheduleEntry entry) async {
    _mutationEpoch++;
    final repo = ref.read(scheduleRepositoryProvider);
    final existingAll = await repo.fetchAll();

    ScheduleEntry? previous;
    for (final s in existingAll) {
      if (s.id == entry.id) {
        previous = s;
        break;
      }
    }

    final otherClassEntries = existingAll
        .where(
          (s) =>
              s.id != entry.id && s.category == ScheduleCategory.classSession,
        )
        .toList(growable: false);
    final otherSubjects = otherClassEntries
        .map((s) => s.subject)
        .whereType<String>();

    final ScheduleEntry normalizedEntry;
    if (entry.category != ScheduleCategory.classSession) {
      normalizedEntry = entry.copyWith(clearSubject: true);
    } else {
      final isRenamingExistingClass =
          previous != null &&
          previous.category == ScheduleCategory.classSession;
      final resolvedSubject = ScheduleLogic.resolveCanonicalSubject(
        entry.subject,
        existingClassSubjects: otherSubjects,
        preferExistingCasing: !isRenamingExistingClass,
      );
      normalizedEntry = entry.copyWith(
        subject: resolvedSubject,
        clearSubject: resolvedSubject == null,
      );

      // Dynamic update: when editing an existing Class schedule's subject,
      // propagate the rename to sibling Class entries of that subject (if only
      // casing changed) and to existing Tasks referencing the old subject name.
      if (isRenamingExistingClass) {
        final oldSubject = ScheduleLogic.normalizeSubject(previous.subject);
        if (oldSubject != null &&
            resolvedSubject != null &&
            oldSubject != resolvedSubject) {
          final oldKey = oldSubject.toLowerCase();
          final newKey = resolvedSubject.toLowerCase();

          if (oldKey == newKey) {
            for (final sibling in otherClassEntries) {
              if (ScheduleLogic.canonicalSubjectKey(sibling.subject) ==
                  oldKey) {
                await repo.upsert(sibling.copyWith(subject: resolvedSubject));
              }
            }
          }

          final anotherClassStillUsesOld =
              oldKey != newKey &&
              otherClassEntries.any(
                (s) => ScheduleLogic.canonicalSubjectKey(s.subject) == oldKey,
              );
          if (!anotherClassStillUsesOld) {
            await ref
                .read(taskRepositoryProvider)
                .renameSubject(
                  oldSubject: oldSubject,
                  newSubject: resolvedSubject,
                );
            await ref.read(tasksProvider.notifier).reload();
          }
        }
      }
    }

    await repo.upsert(normalizedEntry);
    final updated = await repo.fetchAll();
    _fullHistoryLoaded = true;
    state = AsyncData(updated);

    final settings = ref.read(settingsProvider).value ?? const AppSettings();
    await ref
        .read(notificationSchedulerProvider)
        .scheduleForScheduleEntry(normalizedEntry, settings);
  }

  /// Edits a single occurrence of a recurring schedule by excluding
  /// [occurrenceDate] from [series] and saving [singleOverride] as a one-time
  /// entry.
  Future<void> editSingleOccurrence({
    required ScheduleEntry series,
    required DateTime occurrenceDate,
    required ScheduleEntry singleOverride,
  }) async {
    _mutationEpoch++;
    final repo = ref.read(scheduleRepositoryProvider);
    await repo.excludeOccurrence(series, occurrenceDate);
    final existingSubjects = (state.value ?? const <ScheduleEntry>[])
        .where((s) => s.category == ScheduleCategory.classSession)
        .map((s) => s.subject)
        .whereType<String>();
    final resolvedSubject =
        singleOverride.category == ScheduleCategory.classSession
        ? ScheduleLogic.resolveCanonicalSubject(
            singleOverride.subject,
            existingClassSubjects: existingSubjects,
          )
        : null;
    final standalone = singleOverride.copyWith(
      id: _uuid.v4(),
      subject: resolvedSubject,
      clearSubject: resolvedSubject == null,
      date: AppFormatters.dateOnly(occurrenceDate),
      recurrence: ScheduleRecurrence.none,
      recurrenceDays: const <int>[],
      clearRecurrenceUntil: true,
      excludedDates: const <String>[],
    );
    await repo.upsert(standalone);
    final updated = await repo.fetchAll();
    _fullHistoryLoaded = true;
    state = AsyncData(updated);

    final settings = ref.read(settingsProvider).value ?? const AppSettings();
    final scheduler = ref.read(notificationSchedulerProvider);
    await scheduler.scheduleForScheduleEntry(standalone, settings);
  }

  Future<void> deleteSingleOccurrence({
    required ScheduleEntry series,
    required DateTime occurrenceDate,
  }) async {
    _mutationEpoch++;
    final repo = ref.read(scheduleRepositoryProvider);
    await repo.excludeOccurrence(series, occurrenceDate);
    final updated = await repo.fetchAll();
    _fullHistoryLoaded = true;
    state = AsyncData(updated);
  }

  Future<void> deleteSchedule(String id) async {
    _mutationEpoch++;
    final repo = ref.read(scheduleRepositoryProvider);
    await repo.deleteById(id);
    final updated = await repo.fetchAll();
    _fullHistoryLoaded = true;
    state = AsyncData(updated);
    await ref
        .read(notificationSchedulerProvider)
        .cancelForRecordId('schedule:$id');
  }

  Future<void> reload() async {
    _mutationEpoch++;
    final updated = await ref.read(scheduleRepositoryProvider).fetchAll();
    _fullHistoryLoaded = true;
    state = AsyncData(updated);
  }
}

final schedulesProvider =
    AsyncNotifierProvider<SchedulesNotifier, List<ScheduleEntry>>(
      SchedulesNotifier.new,
    );

/// Reactive, deduplicated, alphabetically sorted list of unique subject names
/// derived exclusively from `Class` ([ScheduleCategory.classSession]) schedules.
final classSubjectsProvider = Provider<List<String>>((ref) {
  final schedules =
      ref.watch(schedulesProvider).value ?? const <ScheduleEntry>[];
  return ScheduleLogic.extractUniqueClassSubjects(schedules);
});

// ---------------------------------------------------------------------------
// Tasks State
// ---------------------------------------------------------------------------

class TasksNotifier extends AsyncNotifier<List<TaskItem>> {
  bool _consumedPreload = false;
  bool _fullHistoryLoaded = false;
  int _mutationEpoch = 0;
  Future<void>? _hydrationFuture;

  @override
  Future<List<TaskItem>> build() async {
    final preload = ref.read(appStartupPreloadProvider);
    if (!_consumedPreload && preload != null) {
      _consumedPreload = true;
      _fullHistoryLoaded = !preload.isPartialStartupSnapshot;
      return preload.tasks;
    }
    _fullHistoryLoaded = true;
    return ref.watch(taskRepositoryProvider).fetchAll();
  }

  /// Lazily hydrates completed historical tasks in the background after
  /// Dashboard becomes interactive.
  Future<void> hydrateFullHistoryIfNeeded() {
    if (_fullHistoryLoaded) return Future<void>.value();
    final inFlight = _hydrationFuture;
    if (inFlight != null) return inFlight;

    final startEpoch = _mutationEpoch;
    final future = () async {
      final all = await ref.read(taskRepositoryProvider).fetchAll();
      if (_mutationEpoch != startEpoch) return;
      _fullHistoryLoaded = true;
      state = AsyncData(all);
    }();

    _hydrationFuture = future;
    return future.whenComplete(() {
      if (identical(_hydrationFuture, future)) {
        _hydrationFuture = null;
      }
    });
  }

  Future<void> saveTask(TaskItem task) async {
    _mutationEpoch++;
    final repo = ref.read(taskRepositoryProvider);
    await repo.upsert(task);
    final updated = await repo.fetchAll();
    _fullHistoryLoaded = true;
    state = AsyncData(updated);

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
    _mutationEpoch++;
    final repo = ref.read(taskRepositoryProvider);
    await repo.deleteById(id);
    final updated = await repo.fetchAll();
    _fullHistoryLoaded = true;
    state = AsyncData(updated);
    await ref.read(notificationSchedulerProvider).cancelForRecordId('task:$id');
  }

  Future<void> reload() async {
    _mutationEpoch++;
    final updated = await ref.read(taskRepositoryProvider).fetchAll();
    _fullHistoryLoaded = true;
    state = AsyncData(updated);
  }
}

final tasksProvider = AsyncNotifierProvider<TasksNotifier, List<TaskItem>>(
  TasksNotifier.new,
);

// ---------------------------------------------------------------------------
// Budget State (with per-snapshot memoized summaries)
// ---------------------------------------------------------------------------

class BudgetState {
  BudgetState({
    required this.transactions,
    required this.monthlyConfigs,
    required this.customCategories,
    this.isFullHistoryLoaded = true,
  });

  final List<BudgetTransaction> transactions;
  final Map<String, MonthlyBudgetConfig> monthlyConfigs;
  final List<BudgetCategory> customCategories;
  final bool isFullHistoryLoaded;

  final Map<String, BudgetSummary> _monthSummaryCache =
      <String, BudgetSummary>{};
  final Map<String, BudgetSummary> _activeSummaryCache =
      <String, BudgetSummary>{};

  BudgetSummary summaryForMonth(
    DateTime month, {
    int weekStartDay = DateTime.monday,
  }) {
    final ym = AppFormatters.yearMonthKey(month);
    final cacheKey = '$ym|$weekStartDay';
    return _monthSummaryCache.putIfAbsent(
      cacheKey,
      () => BudgetLogic.calculateMonthSummary(
        yearMonth: ym,
        monthlyConfigs: monthlyConfigs,
        transactions: transactions,
        weekStartDay: weekStartDay,
      ),
    );
  }

  BudgetSummary summaryForActivePeriod(
    DateTime referenceDate, {
    int weekStartDay = DateTime.monday,
  }) {
    final dayIso = AppFormatters.dateToIso(referenceDate);
    final cacheKey = '$dayIso|$weekStartDay';
    return _activeSummaryCache.putIfAbsent(
      cacheKey,
      () => BudgetLogic.calculateActivePeriodSummary(
        referenceDate: referenceDate,
        monthlyConfigs: monthlyConfigs,
        transactions: transactions,
        weekStartDay: weekStartDay,
      ),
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
  bool _fullHistoryLoaded = false;
  int _mutationEpoch = 0;
  Future<void>? _hydrationFuture;

  @override
  Future<BudgetState> build() async {
    final preload = ref.read(appStartupPreloadProvider);
    if (!_consumedPreload && preload != null) {
      _consumedPreload = true;
      _fullHistoryLoaded = !preload.isPartialStartupSnapshot;
      return preload.budgetState;
    }
    _fullHistoryLoaded = true;
    return _loadAll(ref.watch(budgetRepositoryProvider));
  }

  Future<BudgetState> _loadAll(BudgetRepository repo) async {
    late final List<BudgetTransaction> transactions;
    late final List<MonthlyBudgetConfig> configsList;
    late final List<BudgetCategory> customCategories;

    await Future.wait<void>([
      repo.fetchAll().then((v) => transactions = v),
      repo.fetchAllMonthlyConfigs().then((v) => configsList = v),
      repo.fetchCustomCategories().then((v) => customCategories = v),
    ]);

    return BudgetState(
      transactions: transactions,
      monthlyConfigs: <String, MonthlyBudgetConfig>{
        for (final c in configsList) c.yearMonth: c,
      },
      customCategories: customCategories,
      isFullHistoryLoaded: true,
    );
  }

  /// Lazily loads historical transactions, past monthly configs, and custom
  /// categories after the initial Dashboard viewport is interactive.
  Future<void> hydrateFullHistoryIfNeeded() {
    if (_fullHistoryLoaded) return Future<void>.value();
    final inFlight = _hydrationFuture;
    if (inFlight != null) return inFlight;

    final startEpoch = _mutationEpoch;
    final future = () async {
      final full = await _loadAll(ref.read(budgetRepositoryProvider));
      if (_mutationEpoch != startEpoch) return;
      _fullHistoryLoaded = true;
      state = AsyncData(full);
    }();

    _hydrationFuture = future;
    return future.whenComplete(() {
      if (identical(_hydrationFuture, future)) {
        _hydrationFuture = null;
      }
    });
  }

  Future<void> saveTransaction(BudgetTransaction tx) async {
    _mutationEpoch++;
    final repo = ref.read(budgetRepositoryProvider);
    await repo.upsertTransaction(tx);
    final updated = await _loadAll(repo);
    _fullHistoryLoaded = true;
    state = AsyncData(updated);
  }

  Future<void> deleteTransaction(String id) async {
    _mutationEpoch++;
    final repo = ref.read(budgetRepositoryProvider);
    await repo.deleteTransaction(id);
    final updated = await _loadAll(repo);
    _fullHistoryLoaded = true;
    state = AsyncData(updated);
  }

  Future<void> saveMonthlyConfig(MonthlyBudgetConfig config) async {
    _mutationEpoch++;
    final repo = ref.read(budgetRepositoryProvider);
    await repo.upsertMonthlyConfig(config);
    final updated = await _loadAll(repo);
    _fullHistoryLoaded = true;
    state = AsyncData(updated);
  }

  Future<void> addCustomCategory(
    String name,
    BudgetTransactionType type,
  ) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    _mutationEpoch++;
    final repo = ref.read(budgetRepositoryProvider);
    await repo.upsertCustomCategory(
      BudgetCategory(id: _uuid.v4(), name: trimmed, type: type),
    );
    final updated = await _loadAll(repo);
    _fullHistoryLoaded = true;
    state = AsyncData(updated);
  }

  Future<void> deleteCustomCategory(String id) async {
    _mutationEpoch++;
    final repo = ref.read(budgetRepositoryProvider);
    await repo.deleteCustomCategory(id);
    final updated = await _loadAll(repo);
    _fullHistoryLoaded = true;
    state = AsyncData(updated);
  }

  Future<void> reload() async {
    _mutationEpoch++;
    final updated = await _loadAll(ref.read(budgetRepositoryProvider));
    _fullHistoryLoaded = true;
    state = AsyncData(updated);
  }
}

final budgetProvider = AsyncNotifierProvider<BudgetNotifier, BudgetState>(
  BudgetNotifier.new,
);

// ---------------------------------------------------------------------------
// Post-Dashboard Nonessential Background Hydration Coordinator
// ---------------------------------------------------------------------------

class BackgroundStartupHydrator {
  BackgroundStartupHydrator(this._ref);

  final Ref _ref;
  Future<void>? _runningFuture;
  bool _completed = false;

  /// Runs nonessential startup work (notification plugin init + historical
  /// records for secondary screens and analytics) strictly after the Dashboard
  /// becomes visible and interactive.
  Future<void> schedulePostDashboardHydration() {
    if (_completed) return Future<void>.value();
    final existing = _runningFuture;
    if (existing != null) return existing;

    final preload = _ref.read(appStartupPreloadProvider);
    final needsHistoryHydration = preload?.isPartialStartupSnapshot ?? false;

    final future = () async {
      final sw = Stopwatch()..start();

      // 1. Initialize local notification channel in background without
      //    delaying Dashboard appearance.
      await _ref.read(notificationSchedulerProvider).initialize();

      // 2. Hydrate full historical data for secondary tabs & reports only if
      //    startup used a viewport-scoped snapshot.
      if (needsHistoryHydration) {
        await Future.wait<void>([
          _ref.read(schedulesProvider.notifier).hydrateFullHistoryIfNeeded(),
          _ref.read(tasksProvider.notifier).hydrateFullHistoryIfNeeded(),
          _ref.read(budgetProvider.notifier).hydrateFullHistoryIfNeeded(),
        ]);
      }

      _completed = true;
      StartupPerfTracker.logStage(
        'background_post_dashboard_hydration',
        sw.elapsedMilliseconds,
      );
    }();

    _runningFuture = future;
    return future.whenComplete(() {
      if (identical(_runningFuture, future)) {
        _runningFuture = null;
      }
    });
  }
}

final backgroundStartupHydratorProvider = Provider<BackgroundStartupHydrator>(
  BackgroundStartupHydrator.new,
);
