import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/constants/app_breakpoints.dart';
import 'package:student_planner/core/neumorphic/neumorphic_buttons.dart';
import 'package:student_planner/core/neumorphic/neumorphic_date_picker.dart';
import 'package:student_planner/core/neumorphic/neumorphic_surface_system.dart';
import 'package:student_planner/core/neumorphic/neumorphic_tokens.dart';
import 'package:student_planner/core/providers/app_providers.dart';
import 'package:student_planner/core/utils/app_formatters.dart';
import 'package:student_planner/features/schedule/models/schedule_entry.dart';
import 'package:student_planner/features/schedule/presentation/schedule_form_sheet.dart';
import 'package:student_planner/features/schedule/services/schedule_service.dart';
import 'package:student_planner/features/settings/models/app_settings.dart';
import 'package:student_planner/features/tasks/models/task_item.dart';
import 'package:uuid/uuid.dart';

const _uuid = Uuid();

Future<void> showTaskFormSheet(
  BuildContext context, {
  TaskItem? existing,
  DateTime? initialDueDate,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) =>
        _TaskFormSheet(existing: existing, initialDueDate: initialDueDate),
  );
}

Future<void> showTaskDetailSheet(
  BuildContext context,
  WidgetRef ref,
  TaskItem task,
) {
  final settings = ref.read(settingsProvider).value ?? const AppSettings();
  final textTheme = Theme.of(context).textTheme;
  final colorScheme = Theme.of(context).colorScheme;
  final neu = NeumorphicTheme.of(context);

  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    builder: (ctx) => NeumorphicSheetWrapper(
      scrollable: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(task.title, style: textTheme.titleLarge)),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: neu.accentSoftColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '${task.priority.label} • ${task.status.label}',
                  style: textTheme.labelSmall?.copyWith(
                    color: neu.accentColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (task.subject != null && task.subject!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Icon(Icons.school_outlined, size: 16, color: neu.accentColor),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Subject: ${task.subject}',
                    style: textTheme.bodyMedium?.copyWith(
                      color: neu.accentColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (task.dueDate != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Due: ${AppFormatters.formatDate(task.dueDate!, settings)}'
              '${task.dueMinutes != null ? ' at ${AppFormatters.formatMinutes(task.dueMinutes!, use24Hour: settings.use24HourTime)}' : ''}',
              style: textTheme.bodyMedium?.copyWith(
                color: task.isOverdueAt(DateTime.now())
                    ? colorScheme.error
                    : colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          if (task.description != null && task.description!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              task.description!,
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              NeumorphicPillButton(
                label: task.isCompleted ? 'Reopen' : 'Mark Completed',
                icon: task.isCompleted
                    ? Icons.replay_rounded
                    : Icons.check_circle_outline,
                onPressed: () async {
                  Navigator.of(ctx).pop();
                  await ref.read(tasksProvider.notifier).toggleCompleted(task);
                },
              ),
              NeumorphicPillButton(
                label: 'Edit',
                icon: Icons.edit_outlined,
                onPressed: () {
                  Navigator.of(ctx).pop();
                  showTaskFormSheet(context, existing: task);
                },
              ),
              NeumorphicPillButton(
                label: 'Delete',
                icon: Icons.delete_outline,
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: ctx,
                    builder: (dCtx) => AlertDialog(
                      title: const Text('Delete Task'),
                      content: const Text(
                        'Are you sure you want to delete this task?',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(dCtx).pop(false),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.of(dCtx).pop(true),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );
                  if (ok != true || !ctx.mounted) return;
                  Navigator.of(ctx).pop();
                  await ref.read(tasksProvider.notifier).deleteTask(task.id);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Task deleted.')),
                    );
                  }
                },
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _TaskFormSheet extends ConsumerStatefulWidget {
  const _TaskFormSheet({this.existing, this.initialDueDate});

  final TaskItem? existing;
  final DateTime? initialDueDate;

  @override
  ConsumerState<_TaskFormSheet> createState() => _TaskFormSheetState();
}

class _TaskFormSheetState extends ConsumerState<_TaskFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;

  String? _selectedSubject;
  DateTime? _dueDate;
  int? _dueMinutes;
  late TaskPriority _priority;
  late TaskStatus _status;
  int? _reminderMinutes;
  bool _isSaving = false;

  static const List<int?> _reminderOptions = <int?>[null, 15, 30, 60, 1440];

  @override
  void initState() {
    super.initState();
    final t = widget.existing;
    final defaultSettings =
        ref.read(settingsProvider).value ?? const AppSettings();
    _titleCtrl = TextEditingController(text: t?.title ?? '');
    _descCtrl = TextEditingController(text: t?.description ?? '');
    _selectedSubject = ScheduleLogic.normalizeSubject(t?.subject);
    _dueDate = t?.dueDate ?? widget.initialDueDate;
    _dueMinutes = t?.dueMinutes;
    _priority = t?.priority ?? TaskPriority.medium;
    _status = t?.status ?? TaskStatus.pending;
    _reminderMinutes = t != null
        ? t.reminderMinutesBefore
        : (defaultSettings.notificationsEnabled
              ? defaultSettings.defaultReminderMinutes
              : null);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  /// Opens the Schedule creation sheet pre-selected on `Class` and
  /// automatically selects any newly created Class subject upon return.
  Future<void> _openCreateClassSchedule() async {
    final beforeKeys = ref
        .read(classSubjectsProvider)
        .map((s) => s.toLowerCase())
        .toSet();
    await showScheduleFormSheet(
      context,
      initialCategory: ScheduleCategory.classSession,
    );
    if (!mounted) return;
    final updatedSubjects = ref.read(classSubjectsProvider);
    final newlyCreated = updatedSubjects
        .where((s) => !beforeKeys.contains(s.toLowerCase()))
        .toList(growable: false);
    if (newlyCreated.isNotEmpty) {
      setState(() => _selectedSubject = newlyCreated.first);
    } else if (_selectedSubject == null && updatedSubjects.length == 1) {
      setState(() => _selectedSubject = updatedSubjects.first);
    }
  }

  /// Aligns [_selectedSubject] with active [classSubjects] case-insensitively,
  /// while preserving historical subjects from deleted Class schedules so
  /// editing an older task never loses or invalidates its saved subject.
  (String?, bool) _resolveSelectedSubject(List<String> classSubjects) {
    final current = ScheduleLogic.normalizeSubject(_selectedSubject);
    if (current == null) return (null, false);

    final key = current.toLowerCase();
    for (final s in classSubjects) {
      if (s.toLowerCase() == key) {
        return (s, false);
      }
    }
    return (current, true);
  }

  Future<void> _pickDueDate() async {
    final settings = ref.read(settingsProvider).value ?? const AppSettings();
    final picked = await showNeumorphicDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      weekStartDay: settings.weekStartDay,
      title: 'Due Date',
    );
    if (picked != null) {
      setState(() => _dueDate = AppFormatters.dateOnly(picked));
    }
  }

  Future<void> _pickDueTime() async {
    final base = _dueMinutes ?? (17 * 60);
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: base ~/ 60, minute: base % 60),
    );
    if (picked != null) {
      setState(() => _dueMinutes = picked.hour * 60 + picked.minute);
    }
  }

  Future<void> _submit(List<String> classSubjects) async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      final (resolvedSubject, _) = _resolveSelectedSubject(classSubjects);
      final now = DateTime.now();
      final item = TaskItem(
        id: widget.existing?.id ?? _uuid.v4(),
        title: _titleCtrl.text.trim(),
        subject: resolvedSubject,
        description: _descCtrl.text.trim().isEmpty
            ? null
            : _descCtrl.text.trim(),
        dueDate: _dueDate,
        dueMinutes: _dueDate != null ? _dueMinutes : null,
        priority: _priority,
        status: _status,
        reminderMinutesBefore: _dueDate != null ? _reminderMinutes : null,
        createdAt: widget.existing?.createdAt ?? now,
        completedAt: _status == TaskStatus.completed
            ? (widget.existing?.completedAt ?? now)
            : null,
      );
      await ref.read(tasksProvider.notifier).saveTask(item);
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.existing == null ? 'Task created.' : 'Task updated.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Widget _buildSubjectSelector({
    required BuildContext context,
    required List<String> classSubjects,
    required String? resolvedSubject,
    required bool isHistoricalSubject,
    required TextTheme textTheme,
    required ColorScheme colorScheme,
    required NeumorphicTheme neu,
  }) {
    // Helpful empty state when no Class schedules exist and no historical
    // subject is attached to the task being edited.
    if (classSubjects.isEmpty && !isHistoricalSubject) {
      return SecondarySurfaceContainer(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.school_outlined, size: 18, color: neu.accentColor),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    'No class subjects yet',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Add a Class schedule first to select subjects automatically when creating tasks.',
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            NeumorphicPillButton(
              label: 'Create Class Schedule',
              icon: Icons.add_rounded,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              onPressed: _openCreateClassSchedule,
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NeumorphicFieldBox(
          child: DropdownButtonFormField<String?>(
            key: ValueKey<String?>(
              'subject_${resolvedSubject}_${classSubjects.join('|')}',
            ),
            initialValue: resolvedSubject,
            isExpanded: true,
            dropdownColor: neu.surfaceColor,
            borderRadius: BorderRadius.circular(
              NeumorphicSizes.secondaryRadius,
            ),
            icon: Icon(
              Icons.keyboard_arrow_down_rounded,
              color: neu.accentColor,
            ),
            decoration: const InputDecoration(labelText: 'Subject'),
            items: <DropdownMenuItem<String?>>[
              DropdownMenuItem<String?>(
                value: null,
                child: Text(
                  'None (General Task)',
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (isHistoricalSubject && resolvedSubject != null)
                DropdownMenuItem<String?>(
                  value: resolvedSubject,
                  child: Text(
                    '$resolvedSubject (Saved subject)',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              for (final subject in classSubjects)
                DropdownMenuItem<String?>(
                  value: subject,
                  child: Text(subject, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (value) => setState(() => _selectedSubject = value),
          ),
        ),
        if (classSubjects.isEmpty && isHistoricalSubject) ...[
          const SizedBox(height: AppSpacing.xs),
          NeumorphicPillButton(
            label: 'Create Class Schedule',
            icon: Icons.add_rounded,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            onPressed: _openCreateClassSchedule,
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider).value ?? const AppSettings();
    final classSubjects = ref.watch(classSubjectsProvider);
    final (resolvedSubject, isHistoricalSubject) = _resolveSelectedSubject(
      classSubjects,
    );
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final neu = NeumorphicTheme.of(context);

    return NeumorphicSheetWrapper(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.existing == null ? 'New Task' : 'Edit Task',
              style: textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.md),
            NeumorphicFieldBox(
              child: TextFormField(
                controller: _titleCtrl,
                decoration: const InputDecoration(labelText: 'Task Title *'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Title required' : null,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            _buildSubjectSelector(
              context: context,
              classSubjects: classSubjects,
              resolvedSubject: resolvedSubject,
              isHistoricalSubject: isHistoricalSubject,
              textTheme: textTheme,
              colorScheme: colorScheme,
              neu: neu,
            ),
            const SizedBox(height: AppSpacing.sm),
            NeumorphicFieldBox(
              child: TextFormField(
                controller: _descCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: NeumorphicPillButton(
                    label: _dueDate == null
                        ? 'Set Due Date'
                        : AppFormatters.formatDate(_dueDate!, settings),
                    icon: Icons.event_outlined,
                    onPressed: _pickDueDate,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: NeumorphicPillButton(
                    label: _dueMinutes == null
                        ? 'Set Time'
                        : AppFormatters.formatMinutes(
                            _dueMinutes!,
                            use24Hour: settings.use24HourTime,
                          ),
                    icon: Icons.schedule_outlined,
                    onPressed: _pickDueTime,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: NeumorphicFieldBox(
                    child: DropdownButtonFormField<TaskPriority>(
                      initialValue: _priority,
                      isExpanded: true,
                      dropdownColor: neu.surfaceColor,
                      borderRadius: BorderRadius.circular(
                        NeumorphicSizes.secondaryRadius,
                      ),
                      icon: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: neu.accentColor,
                      ),
                      decoration: const InputDecoration(labelText: 'Priority'),
                      items: [
                        for (final p in TaskPriority.values)
                          DropdownMenuItem(value: p, child: Text(p.label)),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _priority = v);
                      },
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: NeumorphicFieldBox(
                    child: DropdownButtonFormField<TaskStatus>(
                      initialValue: _status,
                      isExpanded: true,
                      dropdownColor: neu.surfaceColor,
                      borderRadius: BorderRadius.circular(
                        NeumorphicSizes.secondaryRadius,
                      ),
                      icon: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: neu.accentColor,
                      ),
                      decoration: const InputDecoration(labelText: 'Status'),
                      items: [
                        for (final s in TaskStatus.values)
                          DropdownMenuItem(value: s, child: Text(s.label)),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _status = v);
                      },
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            NeumorphicFieldBox(
              child: DropdownButtonFormField<int?>(
                initialValue: _reminderOptions.contains(_reminderMinutes)
                    ? _reminderMinutes
                    : null,
                isExpanded: true,
                dropdownColor: neu.surfaceColor,
                borderRadius: BorderRadius.circular(
                  NeumorphicSizes.secondaryRadius,
                ),
                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: neu.accentColor,
                ),
                decoration: const InputDecoration(labelText: 'Reminder'),
                items: const [
                  DropdownMenuItem<int?>(value: null, child: Text('None')),
                  DropdownMenuItem<int?>(
                    value: 15,
                    child: Text('15 minutes before'),
                  ),
                  DropdownMenuItem<int?>(
                    value: 30,
                    child: Text('30 minutes before'),
                  ),
                  DropdownMenuItem<int?>(
                    value: 60,
                    child: Text('1 hour before'),
                  ),
                  DropdownMenuItem<int?>(
                    value: 1440,
                    child: Text('1 day before'),
                  ),
                ],
                onChanged: (v) => setState(() => _reminderMinutes = v),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: _isSaving ? null : () => _submit(classSubjects),
              child: Text(_isSaving ? 'Saving...' : 'Save Task'),
            ),
          ],
        ),
      ),
    );
  }
}
