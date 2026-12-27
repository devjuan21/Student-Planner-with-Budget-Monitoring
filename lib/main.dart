import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_planner/app/app.dart';
import 'package:student_planner/core/providers/app_providers.dart';
import 'package:student_planner/core/theme/app_theme.dart';
import 'package:student_planner/data/database/app_database.dart';
import 'package:student_planner/data/database/database_provider.dart';
import 'package:student_planner/features/budget/repositories/budget_repository.dart';
import 'package:student_planner/features/notifications/services/local_notification_service.dart';
import 'package:student_planner/features/schedule/repositories/schedule_repository.dart';
import 'package:student_planner/features/settings/repositories/settings_repository.dart';
import 'package:student_planner/features/splash/presentation/kheyori_splash_screen.dart';
import 'package:student_planner/features/tasks/repositories/task_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const KheyoriBootstrapApp());
}

class _InitializedServices {
  const _InitializedServices({
    required this.database,
    required this.notificationService,
  });

  final AppDatabase database;
  final LocalNotificationService notificationService;
}

/// Coordinates native-to-Flutter splash handoff and actual application
/// initialization (SQLite open + migrations, notification service setup, and
/// initial settings/records preload) without duplicate work or white flashes.
class KheyoriBootstrapApp extends StatefulWidget {
  const KheyoriBootstrapApp({super.key});

  @override
  State<KheyoriBootstrapApp> createState() => _KheyoriBootstrapAppState();
}

class _KheyoriBootstrapAppState extends State<KheyoriBootstrapApp> {
  final Completer<void> _entranceCompleter = Completer<void>();
  _InitializedServices? _services;
  Object? _initError;
  bool _isInitializing = false;

  @override
  void initState() {
    super.initState();
    // Start actual database & service initialization immediately after the
    // first splash frame is scheduled so the transition from native #F7E5EB to
    // the Flutter KheyoriSplashScreen is instantaneous.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _runInitialization();
      }
    });
  }

  void _handleEntranceCompleted() {
    if (!_entranceCompleter.isCompleted) {
      _entranceCompleter.complete();
    }
  }

  Future<void> _runInitialization() async {
    if (_isInitializing) return;
    setState(() {
      _isInitializing = true;
      _initError = null;
    });

    try {
      final database = await AppDatabase.open();
      final notificationService = LocalNotificationService();

      // Run all required application initialization concurrently with the
      // splash entrance choreography so neither cuts off mid-frame nor delays
      // beyond actual startup work.
      await Future.wait<void>([
        notificationService.initialize(),
        SqliteSettingsRepository(database).loadSettings(),
        SqliteScheduleRepository(database).fetchAll(),
        SqliteTaskRepository(database).fetchAll(),
        SqliteBudgetRepository(database).fetchAll(),
        _entranceCompleter.future,
      ]);

      if (!mounted) return;
      setState(() {
        _services = _InitializedServices(
          database: database,
          notificationService: notificationService,
        );
        _isInitializing = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _initError = error;
        _isInitializing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final services = _services;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 360),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: services != null
            ? ProviderScope(
                key: const ValueKey<String>('kheyori_ready_app'),
                overrides: [
                  appDatabaseProvider.overrideWithValue(services.database),
                  notificationSchedulerProvider.overrideWithValue(
                    services.notificationService,
                  ),
                ],
                child: const StudentPlannerApp(),
              )
            : MaterialApp(
                key: const ValueKey<String>('kheyori_bootstrap_splash'),
                title: 'Kheyori',
                debugShowCheckedModeBanner: false,
                theme: AppTheme.lightTheme,
                home: KheyoriSplashScreen(
                  error: _initError,
                  onRetry: _initError != null ? _runInitialization : null,
                  onEntranceCompleted: _handleEntranceCompleted,
                ),
              ),
      ),
    );
  }
}
