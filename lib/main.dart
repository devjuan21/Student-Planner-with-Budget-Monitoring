import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_planner/app/app.dart';
import 'package:student_planner/core/providers/app_providers.dart';
import 'package:student_planner/core/theme/app_theme.dart';
import 'package:student_planner/data/database/app_database.dart';
import 'package:student_planner/data/database/database_provider.dart';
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

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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
/// - Stage 2 (Flutter): [KheyoriSplashScreen] displayed once while SQLite,
///   migrations, notifications, preferences, and initial records load in a
///   single pass with zero artificial delays.
/// - Stage 3 (Dashboard): smooth cross-fade into [StudentPlannerApp] with
///   preloaded data already available on the first frame.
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
    _activeInitFuture = _initializeOnce();
  }

  Future<void> _initializeOnce() async {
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

      final database = await AppDatabase.open();
      openedDb = database;
      final notificationService = LocalNotificationService();
      final settingsRepo = SqliteSettingsRepository(database);
      final scheduleRepo = SqliteScheduleRepository(database);
      final taskRepo = SqliteTaskRepository(database);
      final budgetRepo = SqliteBudgetRepository(database);

      late final AppSettings settings;
      late final List<ScheduleEntry> schedules;
      late final List<TaskItem> tasks;
      late final List<BudgetTransaction> transactions;
      late final List<MonthlyBudgetConfig> monthlyConfigsList;
      late final List<BudgetCategory> customCategories;

      await Future.wait<void>([
        notificationService.initialize(),
        settingsRepo.loadSettings().then((v) => settings = v),
        scheduleRepo.fetchAll().then((v) => schedules = v),
        taskRepo.fetchAll().then((v) => tasks = v),
        budgetRepo.fetchAll().then((v) => transactions = v),
        budgetRepo.fetchAllMonthlyConfigs().then((v) => monthlyConfigsList = v),
        budgetRepo.fetchCustomCategories().then((v) => customCategories = v),
      ]);

      final preload = AppStartupPreload(
        settings: settings,
        schedules: schedules,
        tasks: tasks,
        budgetState: BudgetState(
          transactions: transactions,
          monthlyConfigs: <String, MonthlyBudgetConfig>{
            for (final c in monthlyConfigsList) c.yearMonth: c,
          },
          customCategories: customCategories,
        ),
      );

      if (!mounted) return;
      setState(() {
        _readyBundle = _StartupBundle(
          database: database,
          notificationService: notificationService,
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
    _activeInitFuture = _initializeOnce();
  }

  @override
  Widget build(BuildContext context) {
    final bundle = _readyBundle;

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
      activeChild = MaterialApp(
        key: const ValueKey<String>('kheyori_bootstrap_splash'),
        title: 'Kheyori',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: KheyoriSplashScreen(
          key: const ValueKey<String>('kheyori_splash_single_instance'),
          error: _initError,
          onRetry: _initError != null ? _retryInitialization : null,
        ),
      );
    }

    return Directionality(
      textDirection: TextDirection.ltr,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        layoutBuilder: (currentChild, previousChildren) {
          // Layer the incoming ready app underneath any outgoing splash frame
          // so there is never a blank or transparent gap during cross-fade.
          return Stack(
            alignment: Alignment.topLeft,
            fit: StackFit.expand,
            children: <Widget>[?currentChild, ...previousChildren],
          );
        },
        child: activeChild,
      ),
    );
  }
}
