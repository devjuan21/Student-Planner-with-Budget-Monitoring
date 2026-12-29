import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:student_planner/app/app.dart';
import 'package:student_planner/core/providers/app_providers.dart';
import 'package:student_planner/core/utils/app_formatters.dart';
import 'package:student_planner/data/database/app_database.dart';
import 'package:student_planner/data/database/database_provider.dart';
import 'package:student_planner/features/budget/models/budget_transaction.dart';
import 'package:student_planner/features/budget/repositories/budget_repository.dart';
import 'package:student_planner/features/schedule/models/schedule_entry.dart';
import 'package:student_planner/features/schedule/repositories/schedule_repository.dart';
import 'package:student_planner/features/schedule/services/schedule_service.dart';
import 'package:student_planner/features/settings/models/app_settings.dart';
import 'package:student_planner/features/settings/repositories/settings_repository.dart';
import 'package:student_planner/features/tasks/models/task_item.dart';
import 'package:student_planner/features/tasks/repositories/task_repository.dart';

class _MemScheduleRepo implements ScheduleRepository {
  final Map<String, ScheduleEntry> _items = {};

  @override
  Future<List<ScheduleEntry>> fetchAll() async =>
      _items.values.toList(growable: false);

  @override
  Future<List<ScheduleEntry>> fetchForStartup(DateTime today) => fetchAll();

  @override
  Future<void> upsert(ScheduleEntry entry) async => _items[entry.id] = entry;

  @override
  Future<void> deleteById(String id) async => _items.remove(id);

  @override
  Future<void> excludeOccurrence(ScheduleEntry series, DateTime date) async {
    final iso = AppFormatters.dateToIso(date);
    _items[series.id] = series.copyWith(
      excludedDates: [...series.excludedDates, iso],
    );
  }
}

class _MemTaskRepo implements TaskRepository {
  final Map<String, TaskItem> _items = {};

  @override
  Future<List<TaskItem>> fetchAll() async =>
      _items.values.toList(growable: false);

  @override
  Future<List<TaskItem>> fetchOpenForStartup() async =>
      _items.values.where((t) => !t.isCompleted).toList(growable: false);

  @override
  Future<void> upsert(TaskItem task) async => _items[task.id] = task;

  @override
  Future<void> deleteById(String id) async => _items.remove(id);

  @override
  Future<void> renameSubject({
    required String oldSubject,
    required String newSubject,
  }) async {
    final key = oldSubject.trim().toLowerCase();
    for (final e in _items.entries.toList()) {
      if (e.value.subject?.trim().toLowerCase() == key) {
        _items[e.key] = e.value.copyWith(subject: newSubject);
      }
    }
  }
}

class _MemBudgetRepo implements BudgetRepository {
  @override
  Future<List<BudgetTransaction>> fetchAll() async => const [];
  @override
  Future<List<BudgetTransaction>> fetchTransactionsInRange({
    required DateTime start,
    required DateTime end,
  }) async => const [];
  @override
  Future<List<BudgetTransaction>> fetchRecentTransactions({
    int limit = 3,
  }) async => const [];
  @override
  Future<List<BudgetTransaction>> fetchTransactionsPage({
    required int limit,
    required int offset,
  }) async => const [];
  @override
  Future<List<MonthlyBudgetConfig>> fetchMonthlyConfigsForKeys(
    List<String> yearMonths,
  ) async => const [];
  @override
  Future<List<MonthlyBudgetConfig>> fetchAllMonthlyConfigs() async => const [];
  @override
  Future<List<BudgetCategory>> fetchCustomCategories() async => const [];
  @override
  Future<void> upsertTransaction(BudgetTransaction tx) async {}
  @override
  Future<void> deleteTransaction(String id) async {}
  @override
  Future<void> upsertMonthlyConfig(MonthlyBudgetConfig config) async {}
  @override
  Future<void> upsertCustomCategory(BudgetCategory category) async {}
  @override
  Future<void> deleteCustomCategory(String id) async {}
}

class _MemSettingsRepo implements SettingsRepository {
  AppSettings _s = const AppSettings();
  @override
  Future<AppSettings> loadSettings() async => _s;
  @override
  Future<void> saveSettings(AppSettings settings) async => _s = settings;
}

void main() {
  sqfliteFfiInit();

  test('ScheduleLogic normalizes whitespace, deduplicates case-insensitively, and ignores non-Class schedules', () {
    final baseDate = DateTime(2026, 12, 30);
    final entries = <ScheduleEntry>[
      ScheduleEntry(
        id: 'c1',
        title: 'Morning Lecture',
        subject: '  Discrete   Mathematics ',
        date: baseDate,
        startMinutes: 540,
        endMinutes: 600,
        category: ScheduleCategory.classSession,
        recurrence: ScheduleRecurrence.none,
        createdAt: baseDate,
      ),
      ScheduleEntry(
        id: 'c2',
        title: 'Afternoon Lab',
        subject: 'discrete mathematics',
        date: baseDate,
        startMinutes: 780,
        endMinutes: 840,
        category: ScheduleCategory.classSession,
        recurrence: ScheduleRecurrence.none,
        createdAt: baseDate,
      ),
      ScheduleEntry(
        id: 'e1',
        title: 'Midterm Review',
        subject: 'Should Be Ignored On Study',
        date: baseDate,
        startMinutes: 900,
        endMinutes: 960,
        category: ScheduleCategory.study,
        recurrence: ScheduleRecurrence.none,
        createdAt: baseDate,
      ),
    ];

    final subjects = ScheduleLogic.extractUniqueClassSubjects(entries);
    expect(subjects, ['Discrete Mathematics']);
  });

  test('SQLite v3->v4 migration, Class subject persistence, rename sync, and task preservation on delete across restart', () async {
    final tempDir = await Directory.systemTemp.createTemp('sp_subj_sql_');
    final dbPath = p.join(tempDir.path, 'subject_persistence.db');

    try {
      // 1. Seed a v3 database (without schedules.subject) containing a legacy Class
      final v3Db = await databaseFactoryFfi.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: 3,
          onCreate: (db, _) async {
            await db.execute('''
                CREATE TABLE schedules (
                  id TEXT PRIMARY KEY,
                  title TEXT NOT NULL,
                  description TEXT,
                  instructor TEXT,
                  location TEXT,
                  date_iso TEXT NOT NULL,
                  start_minutes INTEGER NOT NULL,
                  end_minutes INTEGER NOT NULL,
                  category TEXT NOT NULL,
                  recurrence TEXT NOT NULL,
                  recurrence_days TEXT,
                  recurrence_until_iso TEXT,
                  excluded_dates_iso TEXT,
                  reminder_minutes_before INTEGER,
                  created_at_iso TEXT NOT NULL
                )
              ''');
            await db.execute('''
                CREATE TABLE tasks (
                  id TEXT PRIMARY KEY,
                  title TEXT NOT NULL,
                  description TEXT,
                  subject TEXT,
                  due_date_iso TEXT,
                  due_minutes INTEGER,
                  priority TEXT NOT NULL,
                  status TEXT NOT NULL,
                  reminder_minutes_before INTEGER,
                  created_at_iso TEXT NOT NULL,
                  completed_at_iso TEXT
                )
              ''');
            await db.execute('''
                CREATE TABLE app_settings (
                  id INTEGER PRIMARY KEY,
                  theme_mode TEXT NOT NULL DEFAULT 'system',
                  currency_code TEXT NOT NULL DEFAULT 'USD',
                  currency_symbol TEXT NOT NULL DEFAULT '\$',
                  week_start_day INTEGER NOT NULL DEFAULT 1,
                  date_format TEXT NOT NULL DEFAULT 'MMM d, yyyy',
                  use_24_hour_time INTEGER NOT NULL DEFAULT 0,
                  notifications_enabled INTEGER NOT NULL DEFAULT 1,
                  class_reminders_enabled INTEGER NOT NULL DEFAULT 1,
                  task_reminders_enabled INTEGER NOT NULL DEFAULT 1,
                  exam_reminders_enabled INTEGER NOT NULL DEFAULT 1,
                  default_reminder_minutes INTEGER NOT NULL DEFAULT 15
                )
              ''');
            await db.insert('schedules', {
              'id': 'legacy-class',
              'title': 'Calculus I',
              'date_iso': '2026-12-30',
              'start_minutes': 540,
              'end_minutes': 600,
              'category': 'classSession',
              'recurrence': 'none',
              'created_at_iso': '2026-12-30T08:00:00.000',
            });
          },
        ),
      );
      await v3Db.close();

      // 2. Open with AppDatabase (v4) and verify legacy Class subject backfill
      final db1 = await AppDatabase.openWithFactory(
        databaseFactoryFfi,
        path: dbPath,
      );
      final container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db1)],
      );

      final initialSchedules = await container.read(schedulesProvider.future);
      expect(initialSchedules.first.subject, 'Calculus I');
      expect(container.read(classSubjectsProvider), ['Calculus I']);

      // 3. Create task associated with Calculus I
      await container
          .read(tasksProvider.notifier)
          .saveTask(
            TaskItem(
              id: 't1',
              title: 'Problem Set 4',
              subject: 'Calculus I',
              priority: TaskPriority.high,
              status: TaskStatus.pending,
              createdAt: DateTime(2026, 12, 30),
            ),
          );

      // 4. Rename Class subject -> updates options AND linked task in SQLite
      await container
          .read(schedulesProvider.notifier)
          .saveSchedule(
            initialSchedules.first.copyWith(
              subject: '  Calculus   II ',
              title: 'Calculus II Lecture',
            ),
          );
      expect(container.read(classSubjectsProvider), ['Calculus II']);
      expect(
        (await container.read(tasksProvider.future)).first.subject,
        'Calculus II',
      );

      // 5. Delete Class schedule -> task and its historical subject remain intact
      await container
          .read(schedulesProvider.notifier)
          .deleteSchedule('legacy-class');
      expect(container.read(classSubjectsProvider), isEmpty);
      final survivingTasks = await SqliteTaskRepository(db1).fetchAll();
      expect(survivingTasks.length, 1);
      expect(survivingTasks.first.subject, 'Calculus II');

      container.dispose();
      await db1.close();

      // 6. Reopen SQLite after simulated restart -> task & subject still intact
      final db2 = await AppDatabase.openWithFactory(
        databaseFactoryFfi,
        path: dbPath,
      );
      final afterRestartTasks = await SqliteTaskRepository(db2).fetchAll();
      expect(afterRestartTasks.length, 1);
      expect(afterRestartTasks.first.title, 'Problem Set 4');
      expect(afterRestartTasks.first.subject, 'Calculus II');
      await db2.close();
    } finally {
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    }
  });

  testWidgets(
    'UI flow: Task empty state -> inline Create Class Schedule -> auto-selected Subject dropdown -> edit & delete preservation',
    (tester) async {
      tester.view.physicalSize = const Size(430, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final scheduleRepo = _MemScheduleRepo();
      final taskRepo = _MemTaskRepo();

      // Seed a non-Class schedule to prove it does NOT appear as a Task subject
      await scheduleRepo.upsert(
        ScheduleEntry(
          id: 'study-1',
          title: 'Evening Self-Study',
          date: DateTime(2026, 12, 30),
          startMinutes: 1080,
          endMinutes: 1140,
          category: ScheduleCategory.study,
          recurrence: ScheduleRecurrence.none,
          createdAt: DateTime(2026, 12, 30),
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            scheduleRepositoryProvider.overrideWithValue(scheduleRepo),
            taskRepositoryProvider.overrideWithValue(taskRepo),
            budgetRepositoryProvider.overrideWithValue(_MemBudgetRepo()),
            settingsRepositoryProvider.overrideWithValue(_MemSettingsRepo()),
          ],
          child: const StudentPlannerApp(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Open New Task -> empty state shown
      await tester.tap(find.text('+ Task'));
      await tester.pumpAndSettle();
      expect(find.text('No class subjects yet'), findsOneWidget);
      expect(find.text('Create Class Schedule'), findsOneWidget);

      // 2. Tap Create Class Schedule -> enter Subject Name -> Save Schedule
      await tester.tap(find.text('Create Class Schedule'));
      await tester.pumpAndSettle();
      expect(find.text('New Schedule'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Subject Name *'),
        '  Operating   Systems  ',
      );
      await tester.ensureVisible(find.text('Save Schedule'));
      await tester.tap(find.text('Save Schedule'));
      await tester.pumpAndSettle();

      // 3. Back in New Task: Operating Systems is auto-selected in Subject dropdown!
      expect(find.text('No class subjects yet'), findsNothing);
      expect(find.text('Operating Systems'), findsWidgets);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Task Title *'),
        'Build Virtual Memory Simulator',
      );
      await tester.ensureVisible(find.text('Save Task'));
      await tester.tap(find.text('Save Task'));
      await tester.pumpAndSettle();

      expect((await taskRepo.fetchAll()).first.subject, 'Operating Systems');

      // 4. Delete Class schedule -> open Edit Task -> saved subject renders safely
      final container = ProviderScope.containerOf(
        tester.element(find.byType(StudentPlannerApp)),
      );
      final classId = (await scheduleRepo.fetchAll())
          .firstWhere((s) => s.category == ScheduleCategory.classSession)
          .id;
      await container.read(schedulesProvider.notifier).deleteSchedule(classId);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Build Virtual Memory Simulator'));
      await tester.pumpAndSettle();
      expect(find.text('Subject: Operating Systems'), findsOneWidget);

      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.text('Operating Systems (Saved subject)'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );
}
