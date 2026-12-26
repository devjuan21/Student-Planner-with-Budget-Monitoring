import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/constants/app_breakpoints.dart';
import 'package:student_planner/core/neumorphic/neumorphic_buttons.dart';
import 'package:student_planner/core/neumorphic/neumorphic_containers.dart';
import 'package:student_planner/core/neumorphic/neumorphic_paths.dart';
import 'package:student_planner/core/neumorphic/neumorphic_segmented_track.dart';
import 'package:student_planner/core/neumorphic/neumorphic_tokens.dart';
import 'package:student_planner/core/providers/app_providers.dart';
import 'package:student_planner/core/utils/app_formatters.dart';
import 'package:student_planner/core/widgets/empty_state_view.dart';
import 'package:student_planner/core/widgets/responsive_page_container.dart';
import 'package:student_planner/features/settings/models/app_settings.dart';
import 'package:student_planner/features/tasks/models/task_item.dart';
import 'package:student_planner/features/tasks/presentation/task_form_sheet.dart';
import 'package:student_planner/features/tasks/services/task_service.dart';

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  static const List<String> _statusLabels = <String>[
    'All',
    'Pending',
    'Active',
    'Done',
  ];

  int _selectedStatusTab = 0;
  TaskPriority? _priorityFilter;
  bool _overdueOnly = false;
  TaskSortOrder _sortOrder = TaskSortOrder.dueDate;
  String _searchQuery = '';

  TaskStatus? get _statusFilter => switch (_selectedStatusTab) {
    1 => TaskStatus.pending,
    2 => TaskStatus.inProgress,
    3 => TaskStatus.completed,
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final tasksAsync = ref.watch(tasksProvider);
    final settings = ref.watch(settingsProvider).value ?? const AppSettings();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final neu = NeumorphicTheme.of(context);
    final now = DateTime.now();

    return ResponsiveScrollPage(
      children: [
        // Search + Add Task button
        Row(
          children: [
            Expanded(
              child: NeumorphicRecessedBox(
                borderRadius: 26,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 2,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: TextField(
                        onChanged: (v) => setState(() => _searchQuery = v),
                        decoration: const InputDecoration(
                          hintText: 'Search tasks or subjects...',
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(vertical: 11),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            NeumorphicCircleButton(
              icon: Icons.add_rounded,
              tooltip: 'Add Task',
              size: NeumorphicSizes.circleActionSm,
              iconColor: neu.accentColor,
              onPressed: () => showTaskFormSheet(context),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        NeumorphicSegmentedTrack(
          labels: _statusLabels,
          selectedIndex: _selectedStatusTab,
          onSelected: (index) => setState(() => _selectedStatusTab = index),
        ),
        const SizedBox(height: AppSpacing.sm),

        // Priority, Overdue, and Sort controls
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: FilterChip(
                  label: const Text('Overdue'),
                  selected: _overdueOnly,
                  onSelected: (v) => setState(() => _overdueOnly = v),
                ),
              ),
              for (final p in TaskPriority.values)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: FilterChip(
                    label: Text(p.label),
                    selected: _priorityFilter == p,
                    onSelected: (_) => setState(
                      () => _priorityFilter = _priorityFilter == p ? null : p,
                    ),
                  ),
                ),
              PopupMenuButton<TaskSortOrder>(
                tooltip: 'Sort Tasks',
                initialValue: _sortOrder,
                onSelected: (order) => setState(() => _sortOrder = order),
                itemBuilder: (_) => [
                  for (final s in TaskSortOrder.values)
                    PopupMenuItem(value: s, child: Text('Sort: ${s.label}')),
                ],
                child: Chip(
                  avatar: const Icon(Icons.sort_rounded, size: 16),
                  label: Text(_sortOrder.label),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        tasksAsync.when(
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: CircularProgressIndicator(),
            ),
          ),
          error: (err, _) =>
              NeumorphicRecessedBox(child: Text('Could not load tasks: $err')),
          data: (allTasks) {
            final filtered = TaskLogic.filterAndSort(
              allTasks,
              statusFilter: _statusFilter,
              priorityFilter: _priorityFilter,
              overdueOnly: _overdueOnly,
              query: _searchQuery,
              sortOrder: _sortOrder,
              now: now,
            );

            return NeumorphicOrganicContainer(
              preset: OrganicRadiusPreset.swoop,
              padding: const EdgeInsets.all(20),
              child: filtered.isEmpty
                  ? EmptyStateView(
                      icon: Icons.check_circle_outline,
                      title: allTasks.isEmpty
                          ? 'No tasks recorded'
                          : 'No matching tasks',
                      description: allTasks.isEmpty
                          ? 'Assignments, exams, and personal study tasks will appear here once created.'
                          : 'Adjust your search or filters to view other tasks.',
                      compact: true,
                      action: NeumorphicPillButton(
                        label: 'Add Task',
                        icon: Icons.add_rounded,
                        onPressed: () => showTaskFormSheet(context),
                      ),
                    )
                  : Column(
                      children: [
                        for (var i = 0; i < filtered.length; i++) ...[
                          if (i > 0) const Divider(height: 12),
                          _TaskListTile(
                            task: filtered[i],
                            settings: settings,
                            isOverdue: filtered[i].isOverdueAt(now),
                            onToggle: () => ref
                                .read(tasksProvider.notifier)
                                .toggleCompleted(filtered[i]),
                            onTap: () =>
                                showTaskDetailSheet(context, ref, filtered[i]),
                            textTheme: textTheme,
                            colorScheme: colorScheme,
                            neu: neu,
                          ),
                        ],
                      ],
                    ),
            );
          },
        ),
      ],
    );
  }
}

class _TaskListTile extends StatelessWidget {
  const _TaskListTile({
    required this.task,
    required this.settings,
    required this.isOverdue,
    required this.onToggle,
    required this.onTap,
    required this.textTheme,
    required this.colorScheme,
    required this.neu,
  });

  final TaskItem task;
  final AppSettings settings;
  final bool isOverdue;
  final VoidCallback onToggle;
  final VoidCallback onTap;
  final TextTheme textTheme;
  final ColorScheme colorScheme;
  final NeumorphicTheme neu;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Checkbox(value: task.isCompleted, onChanged: (_) => onToggle()),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      decoration: task.isCompleted
                          ? TextDecoration.lineThrough
                          : null,
                      color: task.isCompleted
                          ? colorScheme.onSurfaceVariant
                          : colorScheme.onSurface,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      if (task.subject != null && task.subject!.isNotEmpty) ...[
                        Flexible(
                          child: Text(
                            task.subject!,
                            style: textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      if (task.dueDate != null)
                        Text(
                          '${isOverdue ? 'Overdue • ' : ''}${AppFormatters.formatDate(task.dueDate!, settings)}',
                          style: textTheme.bodySmall?.copyWith(
                            color: isOverdue
                                ? colorScheme.error
                                : colorScheme.onSurfaceVariant,
                            fontWeight: isOverdue ? FontWeight.w600 : null,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: neu.accentSoftColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                task.priority.label,
                style: textTheme.labelSmall?.copyWith(
                  color: neu.accentColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
