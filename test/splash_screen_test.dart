import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_planner/app/app.dart';
import 'package:student_planner/core/providers/app_providers.dart';
import 'package:student_planner/features/budget/models/budget_transaction.dart';
import 'package:student_planner/features/budget/repositories/budget_repository.dart';
import 'package:student_planner/features/notifications/services/local_notification_service.dart';
import 'package:student_planner/features/schedule/models/schedule_entry.dart';
import 'package:student_planner/features/schedule/repositories/schedule_repository.dart';
import 'package:student_planner/features/settings/models/app_settings.dart';
import 'package:student_planner/features/settings/repositories/settings_repository.dart';
import 'package:student_planner/features/splash/presentation/kheyori_splash_screen.dart';
import 'package:student_planner/features/tasks/models/task_item.dart';
import 'package:student_planner/features/tasks/repositories/task_repository.dart';
import 'package:student_planner/main.dart';

class _CountingSettingsRepo implements SettingsRepository {
  int loadCount = 0;

  @override
  Future<AppSettings> loadSettings() async {
    loadCount++;
    return const AppSettings();
  }

  @override
  Future<void> saveSettings(AppSettings settings) async {}
}

class _CountingScheduleRepo implements ScheduleRepository {
  int fetchCount = 0;

  @override
  Future<List<ScheduleEntry>> fetchAll() async {
    fetchCount++;
    return const [];
  }

  @override
  Future<List<ScheduleEntry>> fetchForStartup(DateTime today) async => const [];

  @override
  Future<void> deleteById(String id) async {}

  @override
  Future<void> excludeOccurrence(ScheduleEntry series, DateTime date) async {}

  @override
  Future<void> upsert(ScheduleEntry item) async {}
}

class _CountingTaskRepo implements TaskRepository {
  int fetchCount = 0;
  final List<TaskItem> fullItems;

  _CountingTaskRepo({this.fullItems = const []});

  @override
  Future<List<TaskItem>> fetchAll() async {
    fetchCount++;
    return fullItems;
  }

  @override
  Future<List<TaskItem>> fetchOpenForStartup() async =>
      fullItems.where((t) => !t.isCompleted).toList(growable: false);

  @override
  Future<void> deleteById(String id) async {}

  @override
  Future<void> upsert(TaskItem item) async {}

  @override
  Future<void> renameSubject({
    required String oldSubject,
    required String newSubject,
  }) async {}
}

class _CountingBudgetRepo implements BudgetRepository {
  int fetchCount = 0;
  final List<BudgetTransaction> fullTransactions;

  _CountingBudgetRepo({this.fullTransactions = const []});

  @override
  Future<List<BudgetTransaction>> fetchAll() async {
    fetchCount++;
    return fullTransactions;
  }

  @override
  Future<List<BudgetTransaction>> fetchTransactionsInRange({
    required DateTime start,
    required DateTime end,
  }) async => fullTransactions;

  @override
  Future<List<BudgetTransaction>> fetchRecentTransactions({
    int limit = 3,
  }) async => fullTransactions.take(limit).toList(growable: false);

  @override
  Future<List<BudgetTransaction>> fetchTransactionsPage({
    required int limit,
    required int offset,
  }) async => fullTransactions.skip(offset).take(limit).toList(growable: false);

  @override
  Future<List<MonthlyBudgetConfig>> fetchMonthlyConfigsForKeys(
    List<String> yearMonths,
  ) async => const [];

  @override
  Future<List<MonthlyBudgetConfig>> fetchAllMonthlyConfigs() async => const [];

  @override
  Future<List<BudgetCategory>> fetchCustomCategories() async => const [];

  @override
  Future<void> deleteCustomCategory(String id) async {}

  @override
  Future<void> deleteTransaction(String id) async {}

  @override
  Future<void> upsertCustomCategory(BudgetCategory category) async {}

  @override
  Future<void> upsertMonthlyConfig(MonthlyBudgetConfig config) async {}

  @override
  Future<void> upsertTransaction(BudgetTransaction tx) async {}
}

class _CountingNotificationScheduler extends NoOpNotificationScheduler {
  int initCount = 0;

  @override
  Future<void> initialize() async {
    initCount++;
  }
}

void main() {
  group('KheyoriSplashScreen & two-phase optimized startup', () {
    testWidgets(
      'renders Kheyori logo, separate tagline text, and loading bar across phone, small, tablet, and landscape viewports',
      (tester) async {
        const viewports = <Size>[
          Size(320, 568), // Small phone portrait
          Size(412, 915), // Tall phone portrait
          Size(852, 393), // Phone landscape
          Size(800, 1280), // Tablet portrait
        ];

        for (final size in viewports) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          await tester.pumpWidget(
            const MaterialApp(home: KheyoriSplashScreen()),
          );
          await tester.pump(const Duration(milliseconds: 350));
          await tester.pump(const Duration(milliseconds: 400));

          expect(find.text('Plan today. Bloom tomorrow.'), findsOneWidget);
          expect(find.byType(Image), findsOneWidget);
          expect(tester.takeException(), isNull);
        }

        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
      },
    );

    testWidgets(
      'KheyoriBootstrapApp keeps splash visible for minimum 2.5s on fast init, handles failure + retry immediately, and transitions smoothly',
      (tester) async {
        var attempts = 0;
        final completer = Completer<void>();

        await tester.pumpWidget(
          KheyoriBootstrapApp(
            startupLoader: () async {
              attempts++;
              if (attempts == 1) {
                throw StateError('SQLite locked');
              }
              await completer.future;
            },
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 700));

        // Failure surfaces immediately without waiting 2.5s
        expect(attempts, 1);
        expect(find.byType(KheyoriSplashScreen), findsOneWidget);
        expect(
          find.text('Unable to open local planner storage'),
          findsOneWidget,
        );

        // Retry triggers one new attempt; complete loader immediately (0ms)
        await tester.tap(find.text('Retry'));
        await tester.pump();
        expect(attempts, 2);
        completer.complete();
        await tester.pump();

        // Splash MUST still remain visible at 1.0s and 2.2s (< 2.5s minimum)
        await tester.pump(const Duration(milliseconds: 1000));
        expect(find.byType(KheyoriSplashScreen), findsOneWidget);
        expect(find.text('Plan today. Bloom tomorrow.'), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 1200));
        expect(find.byType(KheyoriSplashScreen), findsOneWidget);

        // After 2.5s minimum + 380ms cross-fade, splash transitions permanently
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 420));
        expect(find.byType(KheyoriSplashScreen), findsNothing);
        expect(attempts, 2);
      },
    );

    testWidgets(
      'KheyoriBootstrapApp keeps splash visible beyond 2.5s when slow initialization is still running',
      (tester) async {
        final slowCompleter = Completer<void>();

        await tester.pumpWidget(
          KheyoriBootstrapApp(startupLoader: () => slowCompleter.future),
        );
        await tester.pump();

        // At 3.0s (> 2.5s), splash remains visible because init is not ready
        await tester.pump(const Duration(milliseconds: 3000));
        expect(find.byType(KheyoriSplashScreen), findsOneWidget);
        expect(find.text('Plan today. Bloom tomorrow.'), findsOneWidget);

        // Once slow initialization finishes, splash cross-fades cleanly away
        slowCompleter.complete();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 420));
        expect(find.byType(KheyoriSplashScreen), findsNothing);
      },
    );

    testWidgets(
      'AppStartupPreload mounts Dashboard with zero duplicate queries and runs background hydration only after Dashboard frame',
      (tester) async {
        final settingsRepo = _CountingSettingsRepo();
        final scheduleRepo = _CountingScheduleRepo();
        final taskRepo = _CountingTaskRepo(
          fullItems: [
            TaskItem(
              id: 'hist-completed',
              title: 'Completed Last Month',
              priority: TaskPriority.low,
              status: TaskStatus.completed,
              createdAt: DateTime(2026, 11, 10),
              completedAt: DateTime(2026, 11, 11),
            ),
          ],
        );
        final budgetRepo = _CountingBudgetRepo(
          fullTransactions: [
            for (var i = 0; i < 40; i++)
              BudgetTransaction(
                id: 'tx-$i',
                title: 'Expense #$i',
                amountCents: 1000,
                type: BudgetTransactionType.expense,
                category: 'Food & Dining',
                occurredAt: DateTime.now(),
                createdAt: DateTime.now(),
              ),
          ],
        );
        final notif = _CountingNotificationScheduler();

        final preload = AppStartupPreload(
          settings: const AppSettings(currencyCode: 'PHP', currencySymbol: '₱'),
          schedules: const [],
          tasks: const [],
          budgetState: BudgetState(
            transactions: const [],
            monthlyConfigs: const {},
            customCategories: const [],
            isFullHistoryLoaded: false,
          ),
          isPartialStartupSnapshot: true,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              settingsRepositoryProvider.overrideWithValue(settingsRepo),
              scheduleRepositoryProvider.overrideWithValue(scheduleRepo),
              taskRepositoryProvider.overrideWithValue(taskRepo),
              budgetRepositoryProvider.overrideWithValue(budgetRepo),
              notificationSchedulerProvider.overrideWithValue(notif),
              appStartupPreloadProvider.overrideWithValue(preload),
            ],
            child: const StudentPlannerApp(),
          ),
        );

        // Before post-frame callback settles, Dashboard renders using preload
        expect(find.text('Dashboard'), findsWidgets);
        expect(settingsRepo.loadCount, 0);

        await tester.pumpAndSettle();

        // Post-Dashboard background hydrator ran once: initialized notifications
        // and hydrated historical records without reloading settings.
        expect(settingsRepo.loadCount, 0);
        expect(notif.initCount, 1);
        expect(scheduleRepo.fetchCount, 1);
        expect(taskRepo.fetchCount, 1);
        expect(budgetRepo.fetchCount, 1);

        // Navigate to Budget and verify transaction list pagination (25 items + Show More)
        await tester.tap(find.text('Budget').last);
        await tester.pumpAndSettle();
        expect(find.text('Show More (15 remaining)'), findsOneWidget);
      },
    );
  });
}
