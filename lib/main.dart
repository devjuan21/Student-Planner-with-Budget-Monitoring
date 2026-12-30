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
  // with Flutter's first-frame splash rendering without any artificial delay.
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
/// - Stage 2 (Flutter): lightweight [KheyoriSplashScreen] rendered on Frame 1
///   while SQLite, migrations, and essential Dashboard data load immediately in
///   the background, remaining visible for at least [minimumSplashDuration]
///   (2.5s) or longer if initialization is still in progress.
/// - Stage 3 (Dashboard): smooth cross-fade into [StudentPlannerApp] with
///   preloaded data ready on the first frame.
class KheyoriBootstrapApp extends StatefulWidget {
  const KheyoriBootstrapApp({
    super.key,
    this.startupLoader,
    this.minimumSplashDuration = const Duration(milliseconds: 2500),
  });

  /// Optional override for widget testing custom startup & failure scenarios.
  final Future<void> Function()? startupLoader;

  /// Minimum time the branded Kheyori splash screen remains visible on cold
  /// launch while essential initialization runs concurrently.
  final Duration minimumSplashDuration;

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
      // Run the minimum splash visibility timer concurrently with essential
      // startup initialization so SQLite is never delayed, while fast launches
      // still display Kheyori branding cleanly for ~2.5s and slow launches
      // remain on the splash until ready. Errors surface immediately.
      final minDisplayFuture = Future<void>.delayed(
        widget.minimumSplashDuration,
      );

      if (widget.startupLoader != null) {
        await Future.wait<void>(<Future<void>>[
          widget.startupLoader!(),
          minDisplayFuture,
        ], eagerError: true);
        if (!mounted) return;
        setState(() => _customLoaderDone = true);
        return;
      }

      late final _StartupBundle bundle;
      await Future.wait<void>(<Future<void>>[
        () async {
          final dbSw = Stopwatch()..start();
          final database = await AppDatabase.open();
          StartupPerfTracker.logStage('sqlite_open', dbSw.elapsedMilliseconds);
          openedDb = database;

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

          bundle = _StartupBundle(
            database: database,
            notificationService: LocalNotificationService(),
            preload: preload,
          );
        }(),
        minDisplayFuture,
      ], eagerError: true);

      if (!mounted) return;
      setState(() => _readyBundle = bundle);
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
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final transitionDuration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 380);

    final Widget activeChild;
    if (bundle != null) {
      activeChild = ProviderScope(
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
    } else if (_customLoaderDone) {
      activeChild = const SizedBox.shrink(
        key: ValueKey<String>('kheyori_custom_ready'),
      );
    } else {
      activeChild = MediaQuery.fromView(
        key: const ValueKey<String>('kheyori_bootstrap_splash'),
        view: View.of(context),
        child: KheyoriSplashScreen(
          key: const ValueKey<String>('kheyori_splash_single_instance'),
          error: _initError,
          onRetry: _initError != null ? _retryInitialization : null,
        ),
      );
    }

    return Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: KheyoriSplashScreen.blushBackground,
        child: AnimatedSwitcher(
          duration: transitionDuration,
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          layoutBuilder: (currentChild, previousChildren) {
            // Layer incoming Dashboard underneath outgoing opaque splash so
            // fading out the splash reveals Dashboard seamlessly without a
            // blank frame or flicker.
            return Stack(
              alignment: Alignment.topLeft,
              fit: StackFit.expand,
              children: <Widget>[?currentChild, ...previousChildren],
            );
          },
          child: activeChild,
        ),
      ),
    );
  }
}
