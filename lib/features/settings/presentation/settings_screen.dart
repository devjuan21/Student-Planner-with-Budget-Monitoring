import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:student_planner/core/constants/app_breakpoints.dart';
import 'package:student_planner/core/neumorphic/neumorphic_buttons.dart';
import 'package:student_planner/core/neumorphic/neumorphic_paths.dart';
import 'package:student_planner/core/neumorphic/neumorphic_segmented_track.dart';
import 'package:student_planner/core/neumorphic/neumorphic_surface_system.dart';
import 'package:student_planner/core/neumorphic/neumorphic_tokens.dart';
import 'package:student_planner/core/providers/app_providers.dart';
import 'package:student_planner/core/widgets/responsive_page_container.dart';
import 'package:student_planner/data/database/database_provider.dart';
import 'package:student_planner/features/settings/models/app_settings.dart';

/// Retrieves the actual installed app version from the platform package metadata
/// (synced from pubspec.yaml).
final appVersionProvider = FutureProvider<String>((ref) async {
  try {
    final info = await PackageInfo.fromPlatform();
    if (info.version.isEmpty) return '—';
    return info.buildNumber.isNotEmpty
        ? '${info.version}+${info.buildNumber}'
        : info.version;
  } catch (_) {
    return '—';
  }
});

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const List<ThemeMode> _modes = <ThemeMode>[
    ThemeMode.system,
    ThemeMode.light,
    ThemeMode.dark,
  ];
  static const List<String> _modeLabels = <String>['System', 'Light', 'Dark'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider).value ?? const AppSettings();
    final appVersion = ref.watch(appVersionProvider).value ?? '…';
    final selectedThemeIndex = _modes.indexOf(settings.themeMode);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final neu = NeumorphicTheme.of(context);

    Future<void> save(AppSettings next) =>
        ref.read(settingsProvider.notifier).updateSettings(next);

    return ResponsiveScrollPage(
      children: [
        // Appearance
        MainSurfaceContainer(
          organicPreset: OrganicRadiusPreset.editorial,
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
                labels: _modeLabels,
                selectedIndex: selectedThemeIndex < 0 ? 0 : selectedThemeIndex,
                onSelected: (index) => ref
                    .read(settingsProvider.notifier)
                    .setThemeMode(_modes[index]),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // Preferences (left-tabbed folder container)
        FolderContainer(
          tabLabel: 'Preferences',
          tabIcon: Icons.tune_rounded,
          tabPosition: FolderTabPosition.left,
          tabWidthRatio: 0.48,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Currency'),
                trailing: DropdownButton<String>(
                  value: settings.currencyCode,
                  underline: const SizedBox.shrink(),
                  items: [
                    for (final c in supportedCurrencies)
                      DropdownMenuItem(value: c.code, child: Text(c.label)),
                  ],
                  onChanged: (code) {
                    if (code == null) return;
                    final opt = supportedCurrencies.firstWhere(
                      (c) => c.code == code,
                    );
                    save(
                      settings.copyWith(
                        currencyCode: opt.code,
                        currencySymbol: opt.symbol,
                      ),
                    );
                  },
                ),
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Week Starts On'),
                trailing: DropdownButton<int>(
                  value: settings.weekStartDay,
                  underline: const SizedBox.shrink(),
                  items: const [
                    DropdownMenuItem(
                      value: DateTime.monday,
                      child: Text('Monday'),
                    ),
                    DropdownMenuItem(
                      value: DateTime.sunday,
                      child: Text('Sunday'),
                    ),
                  ],
                  onChanged: (day) {
                    if (day != null) save(settings.copyWith(weekStartDay: day));
                  },
                ),
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Date Format'),
                trailing: DropdownButton<String>(
                  value: supportedDateFormats.contains(settings.dateFormat)
                      ? settings.dateFormat
                      : supportedDateFormats.first,
                  underline: const SizedBox.shrink(),
                  items: [
                    for (final fmt in supportedDateFormats)
                      DropdownMenuItem(value: fmt, child: Text(fmt)),
                  ],
                  onChanged: (fmt) {
                    if (fmt != null) save(settings.copyWith(dateFormat: fmt));
                  },
                ),
              ),
              const Divider(),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('24-Hour Time'),
                value: settings.use24HourTime,
                onChanged: (v) => save(settings.copyWith(use24HourTime: v)),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // Notifications (right-tabbed folder container)
        FolderContainer(
          tabLabel: 'Notifications',
          tabIcon: Icons.notifications_none_rounded,
          tabPosition: FolderTabPosition.right,
          tabWidthRatio: 0.50,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Enable Reminders'),
                value: settings.notificationsEnabled,
                onChanged: (v) async {
                  if (v) {
                    await ref
                        .read(notificationSchedulerProvider)
                        .requestPermission();
                  }
                  await save(settings.copyWith(notificationsEnabled: v));
                },
              ),
              if (settings.notificationsEnabled) ...[
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Class & Event Reminders'),
                  value: settings.classRemindersEnabled,
                  onChanged: (v) =>
                      save(settings.copyWith(classRemindersEnabled: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Task Deadline Reminders'),
                  value: settings.taskRemindersEnabled,
                  onChanged: (v) =>
                      save(settings.copyWith(taskRemindersEnabled: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Exam Reminders'),
                  value: settings.examRemindersEnabled,
                  onChanged: (v) =>
                      save(settings.copyWith(examRemindersEnabled: v)),
                ),
                const SizedBox(height: AppSpacing.xs),
                NeumorphicPillButton(
                  label: 'Send Test Notification',
                  icon: Icons.notifications_active_outlined,
                  onPressed: () async {
                    final scheduler = ref.read(notificationSchedulerProvider);
                    await scheduler.requestPermission();
                    await scheduler.showTestNotification();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Test notification sent.'),
                        ),
                      );
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // Data Management (Export / Backup / Restore / Clear)
        SecondarySurfaceContainer(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Data Management', style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  NeumorphicPillButton(
                    label: 'Export JSON',
                    icon: Icons.upload_file_outlined,
                    onPressed: () async {
                      try {
                        final file = await ref
                            .read(backupServiceProvider)
                            .exportJsonBackup();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Exported to ${file.path}')),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Export failed: $e')),
                          );
                        }
                      }
                    },
                  ),
                  NeumorphicPillButton(
                    label: 'Backup DB',
                    icon: Icons.storage_outlined,
                    onPressed: () async {
                      try {
                        final file = await ref
                            .read(backupServiceProvider)
                            .backupDatabaseFile();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Database backed up: ${file.path}'),
                            ),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Backup failed: $e')),
                          );
                        }
                      }
                    },
                  ),
                  NeumorphicPillButton(
                    label: 'Restore JSON',
                    icon: Icons.restore_rounded,
                    onPressed: () => _showRestoreDialog(context, ref),
                  ),
                  NeumorphicPillButton(
                    label: 'Clear Data',
                    icon: Icons.delete_sweep_outlined,
                    onPressed: () => _confirmClearAllData(context, ref),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // App Info
        SecondarySurfaceContainer(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.asset(
                      'assets/icon/kheyori_logo.png',
                      width: 48,
                      height: 48,
                      cacheWidth: 144,
                      cacheHeight: 144,
                      filterQuality: FilterQuality.medium,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('App Info', style: textTheme.titleMedium),
                        Text(
                          'Kheyori • Student Planner & Budget Tracker',
                          style: textTheme.labelSmall?.copyWith(
                            color: neu.accentColor,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              const _AppInfoRow(
                icon: Icons.apps_rounded,
                label: 'App Name',
                value: 'Student Planner & Budget Tracker',
              ),
              const Divider(height: 16),
              _AppInfoRow(
                icon: Icons.tag_rounded,
                label: 'Version',
                value: appVersion,
              ),
              const Divider(height: 16),
              _AppInfoRow(
                icon: Icons.code_rounded,
                label: 'Developer',
                value: 'jvee.prz',
                valueColor: neu.accentColor,
                emphasizeValue: true,
              ),
              const Divider(height: 16),
              const _AppInfoRow(
                icon: Icons.storage_outlined,
                label: 'Storage',
                value: 'Local SQLite',
              ),
              const Divider(height: 16),
              const _AppInfoRow(
                icon: Icons.devices_rounded,
                label: 'Platform',
                value: 'Android & iOS',
              ),
              const Divider(height: 20),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.lock_outline_rounded),
                title: Text('Privacy'),
                subtitle: Text(
                  'All schedules, tasks, and financial records remain stored locally on your device.',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _showRestoreDialog(BuildContext context, WidgetRef ref) async {
    final backups = await ref.read(backupServiceProvider).listJsonBackups();
    if (!context.mounted) return;
    if (backups.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No JSON backup files found yet.')),
      );
      return;
    }

    final selectedPath = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore Backup'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: backups.length,
            itemBuilder: (_, i) => ListTile(
              title: Text(backups[i].name),
              subtitle: Text('${backups[i].sizeBytes} bytes'),
              onTap: () => Navigator.of(ctx).pop(backups[i].path),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (selectedPath == null || !context.mounted) return;

    await ref.read(backupServiceProvider).restoreFromJsonFile(selectedPath);
    await ref.read(settingsProvider.notifier).reload();
    await ref.read(schedulesProvider.notifier).reload();
    await ref.read(tasksProvider.notifier).reload();
    await ref.read(budgetProvider.notifier).reload();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Backup restored successfully.')),
      );
    }
  }

  Future<void> _confirmClearAllData(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear All Data'),
        content: const Text(
          'This will permanently delete all schedules, tasks, and budget records. Preferences will be kept.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(appDatabaseProvider).clearAllUserData();
    await ref.read(notificationSchedulerProvider).cancelAll();
    await ref.read(schedulesProvider.notifier).reload();
    await ref.read(tasksProvider.notifier).reload();
    await ref.read(budgetProvider.notifier).reload();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All user records cleared.')),
      );
    }
  }
}

class _AppInfoRow extends StatelessWidget {
  const _AppInfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
    this.emphasizeValue = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;
  final bool emphasizeValue;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 18, color: colorScheme.onSurfaceVariant),
          const SizedBox(width: AppSpacing.sm),
          Text(
            label,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: textTheme.bodyMedium?.copyWith(
                color: valueColor ?? colorScheme.onSurface,
                fontWeight: emphasizeValue ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
