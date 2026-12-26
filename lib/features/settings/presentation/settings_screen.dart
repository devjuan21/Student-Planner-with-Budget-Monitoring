import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/constants/app_breakpoints.dart';
import 'package:student_planner/core/neumorphic/neumorphic_containers.dart';
import 'package:student_planner/core/neumorphic/neumorphic_paths.dart';
import 'package:student_planner/core/neumorphic/neumorphic_segmented_track.dart';
import 'package:student_planner/core/theme/theme_mode_provider.dart';
import 'package:student_planner/core/widgets/responsive_page_container.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const List<ThemeMode> _modes = <ThemeMode>[
    ThemeMode.system,
    ThemeMode.light,
    ThemeMode.dark,
  ];
  static const List<String> _labels = <String>['System', 'Light', 'Dark'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final selectedIndex = _modes.indexOf(themeMode);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return ResponsiveScrollPage(
      children: [
        NeumorphicOrganicContainer(
          preset: OrganicRadiusPreset.editorial,
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Appearance', style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Choose how Student Planner adapts to your device theme.',
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              NeumorphicSegmentedTrack(
                labels: _labels,
                selectedIndex: selectedIndex < 0 ? 0 : selectedIndex,
                onSelected: (index) => ref
                    .read(themeModeProvider.notifier)
                    .setThemeMode(_modes[index]),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const NeumorphicRecessedBox(
          borderRadius: 24,
          padding: EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          child: Column(
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.notifications_none_outlined),
                title: Text('Notifications'),
                subtitle: Text('Reminder preferences will be configured here.'),
              ),
              Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.cloud_off_outlined),
                title: Text('Cloud Sync'),
                subtitle: Text('Not configured yet.'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
