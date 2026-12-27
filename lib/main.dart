import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_planner/app/app.dart';
import 'package:student_planner/core/providers/app_providers.dart';
import 'package:student_planner/core/theme/app_theme.dart';
import 'package:student_planner/data/database/app_database.dart';
import 'package:student_planner/data/database/database_provider.dart';
import 'package:student_planner/features/notifications/services/local_notification_service.dart';

Future<void> main() async {
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  try {
    final database = await AppDatabase.open();
    final notificationService = LocalNotificationService();
    await notificationService.initialize();

    FlutterNativeSplash.remove();
    runApp(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          notificationSchedulerProvider.overrideWithValue(notificationService),
        ],
        child: const StudentPlannerApp(),
      ),
    );
  } catch (error) {
    FlutterNativeSplash.remove();
    runApp(_StartupErrorApp(error: error));
  }
}

class _StartupErrorApp extends StatelessWidget {
  const _StartupErrorApp({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: Scaffold(
        backgroundColor: const Color(0xFFF7E5EB),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/splash/kheyori_splash.png',
                    width: 180,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Unable to initialize local storage',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF70485B),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$error',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF987D89),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
