import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_planner/core/router/app_router.dart';
import 'package:student_planner/core/theme/app_theme.dart';
import 'package:student_planner/core/theme/theme_mode_provider.dart';

/// Root application widget configuring Material Design 3 theming and GoRouter.
class StudentPlannerApp extends ConsumerWidget {
  const StudentPlannerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: 'Student Planner',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
