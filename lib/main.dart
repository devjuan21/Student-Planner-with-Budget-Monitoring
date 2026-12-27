import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_planner/app/app.dart';
import 'package:student_planner/core/providers/app_providers.dart';
import 'package:student_planner/core/utils/app_formatters.dart';
import 'package:student_planner/core/utils/startup_perf_tracker.dart';
import 'package:student_planner/data/database/app_database.dart';
import 'package:student_planner/data/database/database_provider.dart';
import 'package:student_planner/features/budget/models/budget_transaction.dart';
import 'package:student_planner/features/notifications/services/local_notification_service.dart';
import 'package:student_planner/features/schedule/models/schedule_entry.dart';
import 'package:student_planner/features/settings/models/app_settings.dart';
import 'package:student_planner/features/splash/presentation/kheyori_splash_screen.dart';
import 'package:student_planner/features/tasks/models/task_item.dart';

void main() {
  StartupPerfTracker.markMainStart();
  WidgetsFlutterBinding.ensureInitialized();
  // Kick off native background-thread SQLite open immediately so it overlaps
  // with Flutter's first-frame splash rendering instead of waiting for Frame 1.
  AppDatabase.open().ignore();
  WidgetsBinding.instance.addPostFrameCallback((_) {
    StartupPerfTracker.markFirstFlutterFrame();
  });
  runApp(const KheyoriBootstrapApp());
}

class _StartupBundle {
  const _StartupBundle({
    required this.database,
    required this.notificationService,
    required this.preload,
  });

  final AppDatabase database;
  final LocalNotificationService notificationService;
  final AppStartupPreload preload;
}

/// Single source of truth for application startup:
/// - Stage 1 (native): solid `#F7E5EB` blush-pink launch window (no logo).
/// - Stage 2 (Flutter): lightweight [KheyoriSplashScreen] (no throwaway outer
///   `MaterialApp`) rendered on Frame 1 while ONLY essential Dashboard data
///   loads from a single reusable WAL SQLite connection.
/// - Stage 3 (Dashboard): immediate transition into [StudentPlannerApp];
///   nonessential historical records, custom categories, and local notification
///   channel setup execute asynchronously in the background afterward.
class KheyoriBootstrapApp extends StatefulWidget {
  const KheyoriBootstrapApp({super.key, this.startupLoader});

  /// Optional override for widget testing custom startup & failure scenarios.
  final Future<void> Function()? startupLoader;

  @override
  State<KheyoriBootstrapApp> createState() => _KheyoriBootstrapAppState();
}

class _KheyoriBootstrapAppState extends State<KheyoriBootstrapApp> {
  _StartupBundle? _readyBundle;
  bool _customLoaderDone = false;
  Object? _initError;
  Future<void>? _activeInitFuture;

  @override
  void initState() {
    super.initState();
    _activeInitFuture = _initializeEssentialStartup();
  }

  Future<void> _initializeEssentialStartup() async {
    if (_initError != null) {
      setState(() => _initError = null);
    }

    AppDatabase? openedDb;
    try {
      if (widget.startupLoader != null) {
        await widget.startupLoader!();
        if (!mounted) return;
        setState(() => _customLoaderDone = true);
        return;
      }

      final dbSw = Stopwatch()..start();
      final database = await AppDatabase.open();
      StartupPerfTracker.logStage('sqlite_open', dbSw.elapsedMilliseconds);
      openedDb = database;

      // Compute the tight date window covering both the active calendar month
      // and any week straddling the month boundary (+/- 6 days), then fetch all
      // 5 essential datasets in ONE native SQLite Batch IPC round-trip.
      final today = AppFormatters.dateOnly(DateTime.now());
      final monthStart = DateTime(today.year, today.month, 1);
      final monthEnd = DateTime(today.year, today.month + 1, 0);
      final windowStart = monthStart.subtract(const Duration(days: 6));
      final windowEnd = monthEnd.add(const Duration(days: 6));
      final relevantMonths = <String>{
        AppFormatters.yearMonthKey(windowStart),
        AppFormatters.yearMonthKey(today),
        AppFormatters.yearMonthKey(windowEnd),
      }.toList(growable: false);

      final querySw = Stopwatch()..start();
      final batchRows = await database.queryEssentialStartupBatch(
        todayIso: AppFormatters.dateToIso(today),
        windowStartIso: AppFormatters.dateToIso(windowStart),
        windowEndIso: AppFormatters.dateToIso(windowEnd),
        relevantMonths: relevantMonths,
      );
      final settings = batchRows[0].isEmpty
          ? const AppSettings()
          : AppSettings.fromMap(batchRows[0].first);
      final activeSchedules = batchRows[1]
          .map(ScheduleEntry.fromMap)
          .toList(growable: false);
      final openTasks = batchRows[2]
          .map(TaskItem.fromMap)
          .toList(growable: false);
      final activeConfigs = batchRows[3]
          .map(MonthlyBudgetConfig.fromMap)
          .toList(growable: false);
      final activePeriodTransactions = batchRows[4]
          .map(BudgetTransaction.fromMap)
          .toList(growable: false);
      StartupPerfTracker.logStage(
        'dashboard_essential_queries',
        querySw.elapsedMilliseconds,
      );

      final preload = AppStartupPreload(
        settings: settings,
        schedules: activeSchedules,
        tasks: openTasks,
        budgetState: BudgetState(
          transactions: activePeriodTransactions,
          monthlyConfigs: <String, MonthlyBudgetConfig>{
            for (final c in activeConfigs) c.yearMonth: c,
          },
          customCategories: const <BudgetCategory>[],
          isFullHistoryLoaded: false,
        ),
        isPartialStartupSnapshot: true,
      );

      if (!mounted) return;
      setState(() {
        _readyBundle = _StartupBundle(
          database: database,
          notificationService: LocalNotificationService(),
          preload: preload,
        );
      });
    } catch (error) {
      await openedDb?.close();
      if (!mounted) return;
      setState(() {
        _initError = error;
        _activeInitFuture = null;
      });
    }
  }

  void _retryInitialization() {
    if (_activeInitFuture != null) return;
    _activeInitFuture = _initializeEssentialStartup();
  }

  @override
  Widget build(BuildContext context) {
    final bundle = _readyBundle;

    if (bundle != null) {
      return ProviderScope(
        key: const ValueKey<String>('kheyori_ready_app'),
        overrides: [
          appDatabaseProvider.overrideWithValue(bundle.database),
          notificationSchedulerProvider.overrideWithValue(
            bundle.notificationService,
          ),
          appStartupPreloadProvider.overrideWithValue(bundle.preload),
        ],
        child: const StudentPlannerApp(),
      );
    }

    if (_customLoaderDone) {
      return const Directionality(
        textDirection: TextDirection.ltr,
        child: SizedBox.shrink(key: ValueKey<String>('kheyori_custom_ready')),
      );
    }

    // Lightweight host without constructing a throwaway MaterialApp/ThemeData
    // before StudentPlannerApp mounts.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery.fromView(
        key: const ValueKey<String>('kheyori_bootstrap_splash'),
        view: View.of(context),
        child: KheyoriSplashScreen(
          key: const ValueKey<String>('kheyori_splash_single_instance'),
          error: _initError,
          onRetry: _initError != null ? _retryInitialization : null,
        ),
      ),
    );
  }
}
