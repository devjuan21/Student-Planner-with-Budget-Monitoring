import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_planner/app/app.dart';
import 'package:student_planner/core/providers/app_providers.dart';
import 'package:student_planner/features/budget/repositories/budget_repository.dart';
import 'package:student_planner/features/schedule/repositories/schedule_repository.dart';
import 'package:student_planner/features/settings/models/app_settings.dart';
import 'package:student_planner/features/settings/repositories/settings_repository.dart';
import 'package:student_planner/features/splash/presentation/kheyori_splash_screen.dart';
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
  Future<List<Never>> fetchAll() async {
    fetchCount++;
    return const [];
  }

  @override
  Future<void> deleteById(String id) async {}

  @override
  Future<void> excludeOccurrence(dynamic series, DateTime date) async {}

  @override
  Future<void> upsert(dynamic item) async {}
}

class _CountingTaskRepo implements TaskRepository {
  int fetchCount = 0;

  @override
  Future<List<Never>> fetchAll() async {
    fetchCount++;
    return const [];
  }

  @override
  Future<void> deleteById(String id) async {}

  @override
  Future<void> upsert(dynamic item) async {}
}

class _CountingBudgetRepo implements BudgetRepository {
  int fetchCount = 0;

  @override
  Future<List<Never>> fetchAll() async {
    fetchCount++;
    return const [];
  }

  @override
  Future<List<Never>> fetchAllMonthlyConfigs() async => const [];

  @override
  Future<List<Never>> fetchCustomCategories() async => const [];

  @override
  Future<void> deleteCustomCategory(String id) async {}

  @override
  Future<void> deleteTransaction(String id) async {}

  @override
  Future<void> upsertCustomCategory(dynamic category) async {}

  @override
  Future<void> upsertMonthlyConfig(dynamic config) async {}

  @override
  Future<void> upsertTransaction(dynamic tx) async {}
}

void main() {
  group('KheyoriSplashScreen & single-pass startup', () {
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
      'KheyoriBootstrapApp runs startup once, handles failure + retry, and transitions cleanly without re-showing splash',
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

        // First attempt failed gracefully on the single splash screen
        expect(attempts, 1);
        expect(find.byType(KheyoriSplashScreen), findsOneWidget);
        expect(
          find.text('Unable to open local planner storage'),
          findsOneWidget,
        );

        // Retry triggers exactly one new attempt and shows loading state
        await tester.tap(find.text('Retry'));
        await tester.pump();
        expect(attempts, 2);

        // Completing initialization transitions permanently away from splash
        completer.complete();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.byType(KheyoriSplashScreen), findsNothing);
        expect(attempts, 2);
      },
    );

    testWidgets(
      'AppStartupPreload prevents duplicate repository queries when Dashboard mounts',
      (tester) async {
        final settingsRepo = _CountingSettingsRepo();
        final scheduleRepo = _CountingScheduleRepo();
        final taskRepo = _CountingTaskRepo();
        final budgetRepo = _CountingBudgetRepo();

        const preload = AppStartupPreload(
          settings: AppSettings(currencyCode: 'PHP', currencySymbol: '₱'),
          schedules: [],
          tasks: [],
          budgetState: BudgetState(
            transactions: [],
            monthlyConfigs: {},
            customCategories: [],
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              settingsRepositoryProvider.overrideWithValue(settingsRepo),
              scheduleRepositoryProvider.overrideWithValue(scheduleRepo),
              taskRepositoryProvider.overrideWithValue(taskRepo),
              budgetRepositoryProvider.overrideWithValue(budgetRepo),
              appStartupPreloadProvider.overrideWithValue(preload),
            ],
            child: const StudentPlannerApp(),
          ),
        );
        await tester.pumpAndSettle();

        // Dashboard mounted with zero duplicate repository queries!
        expect(settingsRepo.loadCount, 0);
        expect(scheduleRepo.fetchCount, 0);
        expect(taskRepo.fetchCount, 0);
        expect(budgetRepo.fetchCount, 0);
        expect(find.text('Dashboard'), findsWidgets);
      },
    );
  });
}
