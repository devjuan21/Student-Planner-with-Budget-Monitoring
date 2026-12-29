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
import 'package:student_planner/features/schedule/services/schedule_service.dart';
import 'package:student_planner/features/settings/models/app_settings.dart';
import 'package:uuid/uuid.dart';

const _uuid = Uuid();

/// Opens the create/edit schedule bottom sheet.
Future<void> showScheduleFormSheet(
  BuildContext context, {
  ScheduleEntry? existing,
  DateTime? initialDate,
  DateTime? singleOccurrenceDate,
  ScheduleCategory? initialCategory,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _ScheduleFormSheet(
      existing: existing,
      initialDate: initialDate,
      singleOccurrenceDate: singleOccurrenceDate,
      initialCategory: initialCategory,
    ),
  );
}

/// Opens a schedule detail sheet with Edit and Delete actions (supporting
/// single-occurrence vs entire-series options for recurring schedules).
Future<void> showScheduleDetailSheet(
  BuildContext context,
  WidgetRef ref,
  ScheduleOccurrence occurrence,
) {
  final entry = occurrence.entry;
  final settings = ref.read(settingsProvider).value ?? const AppSettings();
  final textTheme = Theme.of(context).textTheme;
  final colorScheme = Theme.of(context).colorScheme;
  final neu = NeumorphicTheme.of(context);

  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    builder: (ctx) {
      return NeumorphicSheetWrapper(
        scrollable: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(entry.title, style: textTheme.titleLarge)),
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
                    entry.category.label,
                    style: textTheme.labelMedium?.copyWith(
                      color: neu.accentColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            if (entry.category == ScheduleCategory.classSession &&
                entry.subject != null &&
                entry.subject!.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  Icon(Icons.school_outlined, size: 16, color: neu.accentColor),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Subject: ${entry.subject}',
                      style: textTheme.bodyMedium?.copyWith(
                        color: neu.accentColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Text(
              '${AppFormatters.formatDate(occurrence.occurrenceDate, settings)} • '
              '${AppFormatters.formatTimeRange(entry.startMinutes, entry.endMinutes, use24Hour: settings.use24HourTime)}',
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            if (entry.recurrence != ScheduleRecurrence.none) ...[
              const SizedBox(height: AppSpacing.xxs),
              Text(
                'Repeats: ${entry.recurrence.label}',
                style: textTheme.bodySmall?.copyWith(color: neu.accentColor),
              ),
            ],
            if (entry.instructor != null && entry.instructor!.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text('Instructor: ${entry.instructor}'),
            ],
            if (entry.location != null && entry.location!.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xxs),
              Text('Location: ${entry.location}'),
            ],
            if (entry.description != null && entry.description!.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                entry.description!,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (entry.reminderMinutesBefore != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Reminder: ${entry.reminderMinutesBefore} min before',
                style: textTheme.bodySmall?.copyWith(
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
                  label: entry.recurrence == ScheduleRecurrence.none
                      ? 'Edit'
                      : 'Edit Series',
                  icon: Icons.edit_outlined,
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    showScheduleFormSheet(context, existing: entry);
                  },
                ),
                if (entry.recurrence != ScheduleRecurrence.none)
                  NeumorphicPillButton(
                    label: 'Edit This Day',
                    icon: Icons.event_repeat_outlined,
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      showScheduleFormSheet(
                        context,
                        existing: entry,
                        singleOccurrenceDate: occurrence.occurrenceDate,
                      );
                    },
                  ),
                NeumorphicPillButton(
                  label: 'Delete',
                  icon: Icons.delete_outline,
                  onPressed: () async {
                    final action = await _confirmDeleteSchedule(
                      ctx,
                      isRecurring: entry.recurrence != ScheduleRecurrence.none,
                    );
                    if (action == null) return;
                    if (!ctx.mounted) return;
                    Navigator.of(ctx).pop();
                    final notifier = ref.read(schedulesProvider.notifier);
                    if (action == _DeleteScope.single) {
                      await notifier.deleteSingleOccurrence(
                        series: entry,
                        occurrenceDate: occurrence.occurrenceDate,
                      );
                    } else {
                      await notifier.deleteSchedule(entry.id);
                    }
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            action == _DeleteScope.single
                                ? 'Removed occurrence.'
                                : 'Schedule deleted.',
                          ),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
}

enum _DeleteScope { single, series }

Future<_DeleteScope?> _confirmDeleteSchedule(
  BuildContext context, {
  required bool isRecurring,
}) {
  return showDialog<_DeleteScope>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Delete Schedule'),
      content: Text(
        isRecurring
            ? 'Delete only this occurrence or the entire recurring series?'
            : 'Are you sure you want to delete this schedule?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancel'),
        ),
        if (isRecurring)
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(_DeleteScope.single),
            child: const Text('This Occurrence'),
          ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(_DeleteScope.series),
          child: Text(isRecurring ? 'Entire Series' : 'Delete'),
        ),
      ],
    ),
  );
}

class _ScheduleFormSheet extends ConsumerStatefulWidget {
  const _ScheduleFormSheet({
    this.existing,
    this.initialDate,
    this.singleOccurrenceDate,
    this.initialCategory,
  });

  final ScheduleEntry? existing;
  final DateTime? initialDate;
  final DateTime? singleOccurrenceDate;
  final ScheduleCategory? initialCategory;

  @override
  ConsumerState<_ScheduleFormSheet> createState() => _ScheduleFormSheetState();
}

class _ScheduleFormSheetState extends ConsumerState<_ScheduleFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _subjectCtrl;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _instructorCtrl;
  late final TextEditingController _locationCtrl;

  late DateTime _date;
  late int _startMinutes;
  late int _endMinutes;
  late ScheduleCategory _category;
  late ScheduleRecurrence _recurrence;
  late Set<int> _recurrenceDays;
  DateTime? _recurrenceUntil;
  int? _reminderMinutes;
  bool _isSaving = false;

  static const List<int?> _reminderOptions = <int?>[null, 5, 15, 30, 60];
  static const List<String> _dayLabels = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  bool get _isEditingSingleOccurrence =>
      widget.existing != null && widget.singleOccurrenceDate != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final defaultSettings =
        ref.read(settingsProvider).value ?? const AppSettings();
    _category =
        e?.category ?? widget.initialCategory ?? ScheduleCategory.classSession;
    final initialSubject = e != null
        ? (e.subject ??
              (e.category == ScheduleCategory.classSession ? e.title : ''))
        : '';
    _subjectCtrl = TextEditingController(text: initialSubject);
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _descCtrl = TextEditingController(text: e?.description ?? '');
    _instructorCtrl = TextEditingController(text: e?.instructor ?? '');
    _locationCtrl = TextEditingController(text: e?.location ?? '');
    _date = AppFormatters.dateOnly(
      widget.singleOccurrenceDate ??
          e?.date ??
          widget.initialDate ??
          DateTime.now(),
    );
    _startMinutes = e?.startMinutes ?? 9 * 60;
    _endMinutes = e?.endMinutes ?? 10 * 60;
    _recurrence = _isEditingSingleOccurrence
        ? ScheduleRecurrence.none
        : (e?.recurrence ?? ScheduleRecurrence.none);
    _recurrenceDays = e != null && e.recurrenceDays.isNotEmpty
        ? e.recurrenceDays.toSet()
        : <int>{_date.weekday};
    _recurrenceUntil = _isEditingSingleOccurrence ? null : e?.recurrenceUntil;
    _reminderMinutes = e != null
        ? e.reminderMinutesBefore
        : (defaultSettings.notificationsEnabled
              ? defaultSettings.defaultReminderMinutes
              : null);
  }

  @override
  void dispose() {
    _subjectCtrl.dispose();
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _instructorCtrl.dispose();
    _locationCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final settings = ref.read(settingsProvider).value ?? const AppSettings();
    final picked = await showNeumorphicDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      weekStartDay: settings.weekStartDay,
      title: 'Schedule Date',
    );
    if (picked != null) {
      setState(() {
        _date = AppFormatters.dateOnly(picked);
        if (_recurrenceDays.isEmpty) _recurrenceDays = <int>{_date.weekday};
      });
    }
  }

  Future<void> _pickTime({required bool isStart}) async {
    final initial = isStart ? _startMinutes : _endMinutes;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initial ~/ 60, minute: initial % 60),
    );
    if (picked != null) {
      setState(() {
        final mins = picked.hour * 60 + picked.minute;
        if (isStart) {
          _startMinutes = mins;
          if (_endMinutes <= _startMinutes) {
            _endMinutes = (_startMinutes + 60).clamp(1, 23 * 60 + 59);
          }
        } else {
          _endMinutes = mins;
        }
      });
    }
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validate()) return;

    if (_endMinutes <= _startMinutes) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('End time must be after start time.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final isClass = _category == ScheduleCategory.classSession;
      final normalizedSubject = isClass
          ? ScheduleLogic.normalizeSubject(_subjectCtrl.text)
          : null;
      final rawTitle = _titleCtrl.text.trim();
      final effectiveTitle = rawTitle.isNotEmpty
          ? rawTitle
          : (normalizedSubject ?? '');

      final candidate = ScheduleEntry(
        id: _isEditingSingleOccurrence
            ? _uuid.v4()
            : (widget.existing?.id ?? _uuid.v4()),
        title: effectiveTitle,
        subject: normalizedSubject,
        description: _descCtrl.text.trim().isEmpty
            ? null
            : _descCtrl.text.trim(),
        instructor: _instructorCtrl.text.trim().isEmpty
            ? null
            : _instructorCtrl.text.trim(),
        location: _locationCtrl.text.trim().isEmpty
            ? null
            : _locationCtrl.text.trim(),
        date: _date,
        startMinutes: _startMinutes,
        endMinutes: _endMinutes,
        category: _category,
        recurrence: _recurrence,
        recurrenceDays: _recurrence == ScheduleRecurrence.weekly
            ? (_recurrenceDays.toList()..sort())
            : const <int>[],
        recurrenceUntil: _recurrence == ScheduleRecurrence.none
            ? null
            : _recurrenceUntil,
        excludedDates: _isEditingSingleOccurrence
            ? const <String>[]
            : (widget.existing?.excludedDates ?? const <String>[]),
        reminderMinutesBefore: _reminderMinutes,
        createdAt: widget.existing?.createdAt ?? DateTime.now(),
      );

      final existingList = ref.read(schedulesProvider).value ?? const [];
      final conflicts = ScheduleLogic.findConflicts(existingList, candidate);
      if (conflicts.isNotEmpty && mounted) {
        final names = conflicts.map((c) => '• ${c.title}').join('\n');
        final proceed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Schedule Conflict Detected'),
            content: Text('This time overlaps with:\n$names\n\nSave anyway?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Adjust Time'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Save Anyway'),
              ),
            ],
          ),
        );
        if (proceed != true) {
          if (mounted) setState(() => _isSaving = false);
          return;
        }
      }

      final notifier = ref.read(schedulesProvider.notifier);
      if (_isEditingSingleOccurrence) {
        await notifier.editSingleOccurrence(
          series: widget.existing!,
          occurrenceDate: widget.singleOccurrenceDate!,
          singleOverride: candidate,
        );
      } else {
        await notifier.saveSchedule(candidate);
      }

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.existing == null
                  ? 'Schedule created.'
                  : 'Schedule updated.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider).value ?? const AppSettings();
    final existingClassSubjects = ref.watch(classSubjectsProvider);
    final textTheme = Theme.of(context).textTheme;
    final neu = NeumorphicTheme.of(context);
    final isClass = _category == ScheduleCategory.classSession;

    return NeumorphicSheetWrapper(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.existing == null
                  ? 'New Schedule'
                  : (_isEditingSingleOccurrence
                        ? 'Edit Single Occurrence'
                        : 'Edit Schedule'),
              style: textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.md),
            NeumorphicFieldBox(
              child: DropdownButtonFormField<ScheduleCategory>(
                initialValue: _category,
                isExpanded: true,
                dropdownColor: neu.surfaceColor,
                borderRadius: BorderRadius.circular(
                  NeumorphicSizes.secondaryRadius,
                ),
                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: neu.accentColor,
                ),
                decoration: const InputDecoration(labelText: 'Schedule Type'),
                items: [
                  for (final c in ScheduleCategory.values)
                    DropdownMenuItem(value: c, child: Text(c.label)),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _category = v);
                },
              ),
            ),
            if (isClass) ...[
              const SizedBox(height: AppSpacing.sm),
              NeumorphicFieldBox(
                child: TextFormField(
                  controller: _subjectCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Subject Name *',
                    hintText: 'e.g., Data Structures',
                  ),
                  validator: (v) {
                    if (_category != ScheduleCategory.classSession) return null;
                    return ScheduleLogic.normalizeSubject(v) == null
                        ? 'Subject name required for Class'
                        : null;
                  },
                ),
              ),
              if (existingClassSubjects.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      for (final subject in existingClassSubjects)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: NeumorphicFilterPill(
                            label: subject,
                            isSelected:
                                ScheduleLogic.canonicalSubjectKey(
                                  _subjectCtrl.text,
                                ) ==
                                subject.toLowerCase(),
                            showCheckmark: false,
                            onTap: () =>
                                setState(() => _subjectCtrl.text = subject),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
            const SizedBox(height: AppSpacing.sm),
            NeumorphicFieldBox(
              child: TextFormField(
                controller: _titleCtrl,
                decoration: InputDecoration(
                  labelText: isClass
                      ? 'Class / Session Title (optional)'
                      : 'Event Title *',
                  hintText: isClass
                      ? 'Defaults to Subject Name if blank'
                      : null,
                ),
                validator: (v) {
                  if (_category == ScheduleCategory.classSession) {
                    // When Class subject is provided, session title is optional
                    // and defaults cleanly to the subject name.
                    return null;
                  }
                  return (v == null || v.trim().isEmpty)
                      ? 'Title required'
                      : null;
                },
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: NeumorphicPillButton(
                    label: AppFormatters.formatDate(_date, settings),
                    icon: Icons.calendar_today_outlined,
                    onPressed: _pickDate,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: NeumorphicPillButton(
                    label:
                        'Start: ${AppFormatters.formatMinutes(_startMinutes, use24Hour: settings.use24HourTime)}',
                    onPressed: () => _pickTime(isStart: true),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: NeumorphicPillButton(
                    label:
                        'End: ${AppFormatters.formatMinutes(_endMinutes, use24Hour: settings.use24HourTime)}',
                    onPressed: () => _pickTime(isStart: false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: NeumorphicFieldBox(
                    child: TextFormField(
                      controller: _instructorCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Instructor',
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: NeumorphicFieldBox(
                    child: TextFormField(
                      controller: _locationCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Room / Location',
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            NeumorphicFieldBox(
              child: TextFormField(
                controller: _descCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
            ),
            if (!_isEditingSingleOccurrence) ...[
              const SizedBox(height: AppSpacing.sm),
              NeumorphicFieldBox(
                child: DropdownButtonFormField<ScheduleRecurrence>(
                  initialValue: _recurrence,
                  isExpanded: true,
                  dropdownColor: neu.surfaceColor,
                  borderRadius: BorderRadius.circular(
                    NeumorphicSizes.secondaryRadius,
                  ),
                  icon: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: neu.accentColor,
                  ),
                  decoration: const InputDecoration(labelText: 'Recurrence'),
                  items: [
                    for (final r in ScheduleRecurrence.values)
                      DropdownMenuItem(value: r, child: Text(r.label)),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _recurrence = v);
                  },
                ),
              ),
              if (_recurrence == ScheduleRecurrence.weekly) ...[
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: 6,
                  children: [
                    for (var i = 0; i < 7; i++)
                      FilterChip(
                        label: Text(_dayLabels[i]),
                        selected: _recurrenceDays.contains(i + 1),
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              _recurrenceDays.add(i + 1);
                            } else if (_recurrenceDays.length > 1) {
                              _recurrenceDays.remove(i + 1);
                            }
                          });
                        },
                      ),
                  ],
                ),
              ],
            ],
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
                    value: 5,
                    child: Text('5 minutes before'),
                  ),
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
                ],
                onChanged: (v) => setState(() => _reminderMinutes = v),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: _isSaving ? null : _submit,
              child: Text(_isSaving ? 'Saving...' : 'Save Schedule'),
            ),
          ],
        ),
      ),
    );
  }
}
