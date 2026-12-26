import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_planner/app/app.dart';
import 'package:student_planner/core/providers/app_providers.dart';
import 'package:student_planner/data/database/app_database.dart';
import 'package:student_planner/data/database/database_provider.dart';
import 'package:student_planner/features/notifications/services/local_notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final database = await AppDatabase.open();
  final notificationService = LocalNotificationService();
  await notificationService.initialize();

  runApp(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        notificationSchedulerProvider.overrideWithValue(notificationService),
      ],
      child: const StudentPlannerApp(),
    ),
  );
}
