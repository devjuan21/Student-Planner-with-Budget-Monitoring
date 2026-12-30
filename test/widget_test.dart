import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_planner/app/app.dart';
import 'package:student_planner/core/neumorphic/neumorphic_connected_folders.dart';
import 'package:student_planner/core/neumorphic/neumorphic_containers.dart';
import 'package:student_planner/core/neumorphic/neumorphic_navigation_dock.dart';
import 'package:student_planner/core/providers/app_providers.dart';
import 'package:student_planner/core/utils/app_formatters.dart';
import 'package:student_planner/features/budget/models/budget_transaction.dart';
import 'package:student_planner/features/budget/repositories/budget_repository.dart';
import 'package:student_planner/features/schedule/models/schedule_entry.dart';
import 'package:student_planner/features/schedule/repositories/schedule_repository.dart';
import 'package:student_planner/features/settings/models/app_settings.dart';
import 'package:student_planner/features/settings/repositories/settings_repository.dart';
import 'package:student_planner/features/tasks/models/task_item.dart';
import 'package:student_planner/features/tasks/repositories/task_repository.dart';

class _FakeScheduleRepo implements ScheduleRepository {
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

class _FakeTaskRepo implements TaskRepository {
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
    final target = oldSubject.trim().toLowerCase();
    for (final entry in _items.entries.toList()) {
      final sub = entry.value.subject?.trim().toLowerCase();
      if (sub == target) {
        _items[entry.key] = entry.value.copyWith(subject: newSubject);
      }
    }
  }
}

class _FakeBudgetRepo implements BudgetRepository {
  final Map<String, BudgetTransaction> _txs = {};
  final Map<String, MonthlyBudgetConfig> _configs = {};
  final Map<String, BudgetCategory> _cats = {};

  @override
  Future<List<BudgetTransaction>> fetchAll() async =>
      _txs.values.toList(growable: false);

  @override
  Future<List<BudgetTransaction>> fetchTransactionsInRange({
    required DateTime start,
    required DateTime end,
  }) async {
    return _txs.values
        .where((tx) {
          final d = AppFormatters.dateOnly(tx.occurredAt);
          return !d.isBefore(start) && !d.isAfter(end);
        })
        .toList(growable: false);
  }

  @override
  Future<List<BudgetTransaction>> fetchRecentTransactions({
    int limit = 3,
  }) async => _txs.values.take(limit).toList(growable: false);

  @override
  Future<List<BudgetTransaction>> fetchTransactionsPage({
    required int limit,
    required int offset,
  }) async => _txs.values.skip(offset).take(limit).toList(growable: false);

  @override
  Future<List<MonthlyBudgetConfig>> fetchMonthlyConfigsForKeys(
    List<String> yearMonths,
  ) async => _configs.values
      .where((c) => yearMonths.contains(c.yearMonth))
      .toList(growable: false);

  @override
  Future<void> upsertTransaction(BudgetTransaction tx) async =>
      _txs[tx.id] = tx;

  @override
  Future<void> deleteTransaction(String id) async => _txs.remove(id);

  @override
  Future<List<MonthlyBudgetConfig>> fetchAllMonthlyConfigs() async =>
      _configs.values.toList(growable: false);

  @override
  Future<void> upsertMonthlyConfig(MonthlyBudgetConfig config) async =>
      _configs[config.yearMonth] = config;

  @override
  Future<List<BudgetCategory>> fetchCustomCategories() async =>
      _cats.values.toList(growable: false);

  @override
  Future<void> upsertCustomCategory(BudgetCategory category) async =>
      _cats[category.id] = category;

  @override
  Future<void> deleteCustomCategory(String id) async => _cats.remove(id);
}

class _FakeSettingsRepo implements SettingsRepository {
  AppSettings _settings = const AppSettings();

  @override
  Future<AppSettings> loadSettings() async => _settings;

  @override
  Future<void> saveSettings(AppSettings settings) async => _settings = settings;
}

ProviderScope _buildTestApp() {
  return ProviderScope(
    overrides: [
      scheduleRepositoryProvider.overrideWithValue(_FakeScheduleRepo()),
      taskRepositoryProvider.overrideWithValue(_FakeTaskRepo()),
      budgetRepositoryProvider.overrideWithValue(_FakeBudgetRepo()),
      settingsRepositoryProvider.overrideWithValue(_FakeSettingsRepo()),
    ],
    child: const StudentPlannerApp(),
  );
}

void main() {
  testWidgets(
    'renders floating dock, switches all 5 destinations, and persists theme',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      final dock = find.byType(NeumorphicNavigationDock);
      expect(dock, findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
      expect(find.byType(NeumorphicConnectedFolders), findsOneWidget);
      expect(find.text("Today's Schedule"), findsOneWidget);
      expect(find.text('Upcoming Tasks'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byType(NeumorphicSculptedPanel),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(NeumorphicSculptedPanel), findsOneWidget);

      await tester.tap(
        find.descendant(of: dock, matching: find.text('Schedule')),
      );
      await tester.pumpAndSettle();
      expect(find.text('No schedule entries'), findsOneWidget);

      await tester.tap(find.descendant(of: dock, matching: find.text('Tasks')));
      await tester.pumpAndSettle();
      expect(find.text('No tasks recorded'), findsOneWidget);

      await tester.tap(
        find.descendant(of: dock, matching: find.text('Calendar')),
      );
      await tester.pumpAndSettle();
      expect(find.text('No calendar events'), findsOneWidget);

      await tester.tap(
        find.descendant(of: dock, matching: find.text('Budget')),
      );
      await tester.pumpAndSettle();
      expect(find.text('No budget records yet'), findsOneWidget);

      await tester.tap(
        find.descendant(of: dock, matching: find.text('Dashboard')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Budget Overview'), findsOneWidget);

      // Secondary Settings destination & dark mode toggle
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Appearance'), findsOneWidget);

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(materialApp.themeMode, ThemeMode.dark);
    },
  );

  testWidgets('creating a task updates both Tasks screen and Dashboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();

    // Open New Task sheet from Dashboard quick action
    await tester.tap(find.text('+ Task'));
    await tester.pumpAndSettle();
    expect(find.text('New Task'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Task Title *'),
      'Submit Physics Lab',
    );
    await tester.tap(find.text('Save Task'));
    await tester.pumpAndSettle();

    // Appears immediately on Dashboard connected folder
    expect(find.text('Submit Physics Lab'), findsOneWidget);

    // Also appears on Tasks screen
    final dock = find.byType(NeumorphicNavigationDock);
    await tester.tap(find.descendant(of: dock, matching: find.text('Tasks')));
    await tester.pumpAndSettle();
    expect(find.text('Submit Physics Lab'), findsOneWidget);
  });

  testWidgets('renders NavigationRail on wider viewports', (tester) async {
    tester.view.physicalSize = const Size(900, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NeumorphicNavigationDock), findsNothing);
    expect(find.text('Reports'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets(
    'Schedule screen spans search bar full-width and keeps only card (+) and empty-state Add Schedule across viewports',
    (tester) async {
      const viewports = <Size>[
        Size(320, 640), // Small phone
        Size(412, 915), // Standard phone
        Size(852, 480), // Landscape
        Size(900, 800), // Tablet / wide
      ];

      for (final size in viewports) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        // Navigate to Schedule
        await tester.tap(find.text('Schedule').last);
        await tester.pumpAndSettle();

        final searchRect = tester.getRect(
          find.widgetWithText(TextField, 'Search schedules...'),
        );
        // Search box uses full horizontal width (aligned with segmented track)
        final trackRect = tester.getRect(find.text('Daily'));
        expect(searchRect.right, greaterThan(trackRect.right));

        // Exactly ONE circular 'Add Schedule' (+) button (on Timetable card),
        // plus the 'Add Schedule' pill button in the empty state.
        expect(find.byTooltip('Add Schedule'), findsOneWidget);
        expect(find.text('Add Schedule'), findsOneWidget);

        // Switch to Weekly mode and verify Weekly Schedule card (+) & empty state remain intact
        await tester.tap(find.text('Weekly'));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Add Schedule'), findsOneWidget);
        expect(find.text('Add Schedule'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    },
  );

  testWidgets(
    'Calendar month grid renders circular dusty-rose selection and responds cleanly across viewports',
    (tester) async {
      final scheduleRepo = _FakeScheduleRepo();
      await scheduleRepo.upsert(
        ScheduleEntry(
          id: 'weekly-fri',
          title: 'Algorithms Lab',
          subject: 'Algorithms',
          date: DateTime(2026, 12, 4),
          startMinutes: 600,
          endMinutes: 660,
          category: ScheduleCategory.classSession,
          recurrence: ScheduleRecurrence.weekly,
          recurrenceDays: const [DateTime.friday],
          createdAt: DateTime(2026, 12, 1),
        ),
      );

      const viewports = <Size>[
        Size(320, 640), // Small phone
        Size(412, 915), // Standard phone
        Size(852, 480), // Landscape
        Size(900, 800), // Tablet / wide
      ];

      for (final size in viewports) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              scheduleRepositoryProvider.overrideWithValue(scheduleRepo),
              taskRepositoryProvider.overrideWithValue(_FakeTaskRepo()),
              budgetRepositoryProvider.overrideWithValue(_FakeBudgetRepo()),
              settingsRepositoryProvider.overrideWithValue(_FakeSettingsRepo()),
            ],
            child: const StudentPlannerApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Calendar').last);
        await tester.pumpAndSettle();

        // Tap date 11 and ensure smooth transition + selection update works
        await tester.tap(find.text('11').first);
        await tester.pump(const Duration(milliseconds: 110));
        await tester.pumpAndSettle();
        expect(find.text('Algorithms Lab'), findsOneWidget);

        // Tap date 18 and verify selection moves cleanly
        await tester.tap(find.text('18').first);
        await tester.pumpAndSettle();
        expect(find.text('Algorithms Lab'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    },
  );
}
