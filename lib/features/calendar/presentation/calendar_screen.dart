import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/constants/app_breakpoints.dart';
import 'package:student_planner/core/neumorphic/neumorphic_buttons.dart';
import 'package:student_planner/core/neumorphic/neumorphic_containers.dart';
import 'package:student_planner/core/neumorphic/neumorphic_painter.dart';
import 'package:student_planner/core/neumorphic/neumorphic_paths.dart';
import 'package:student_planner/core/neumorphic/neumorphic_segmented_track.dart';
import 'package:student_planner/core/neumorphic/neumorphic_tokens.dart';
import 'package:student_planner/core/providers/app_providers.dart';
import 'package:student_planner/core/utils/app_formatters.dart';
import 'package:student_planner/core/widgets/empty_state_view.dart';
import 'package:student_planner/core/widgets/responsive_page_container.dart';
import 'package:student_planner/features/schedule/models/schedule_entry.dart';
import 'package:student_planner/features/schedule/presentation/schedule_form_sheet.dart';
import 'package:student_planner/features/schedule/services/schedule_service.dart';
import 'package:student_planner/features/settings/models/app_settings.dart';
import 'package:student_planner/features/tasks/models/task_item.dart';
import 'package:student_planner/features/tasks/presentation/task_form_sheet.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  static const List<String> _monthNames = <String>[
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  int _viewIndex = 0; // 0 = Monthly, 1 = Weekly, 2 = Daily
  late DateTime _selectedDate;
  late DateTime _focusedMonth;

  @override
  void initState() {
    super.initState();
    final now = AppFormatters.dateOnly(DateTime.now());
    _selectedDate = now;
    _focusedMonth = DateTime(now.year, now.month, 1);
  }

  void _stepPeriod(int delta) {
    setState(() {
      if (_viewIndex == 0) {
        _focusedMonth = DateTime(
          _focusedMonth.year,
          _focusedMonth.month + delta,
          1,
        );
      } else if (_viewIndex == 1) {
        _selectedDate = _selectedDate.add(Duration(days: 7 * delta));
        _focusedMonth = DateTime(_selectedDate.year, _selectedDate.month, 1);
      } else {
        _selectedDate = _selectedDate.add(Duration(days: delta));
        _focusedMonth = DateTime(_selectedDate.year, _selectedDate.month, 1);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final schedules = ref.watch(schedulesProvider).value ?? const [];
    final tasks = ref.watch(tasksProvider).value ?? const [];
    final settings = ref.watch(settingsProvider).value ?? const AppSettings();
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final neu = NeumorphicTheme.of(context);

    final daySchedules = ScheduleLogic.occurrencesForDate(
      schedules,
      _selectedDate,
    );
    final dayTasks = tasks
        .where(
          (t) =>
              t.dueDate != null &&
              AppFormatters.isSameDay(t.dueDate!, _selectedDate),
        )
        .toList(growable: false);

    return ResponsiveScrollPage(
      children: [
        NeumorphicSegmentedTrack(
          labels: const <String>['Month', 'Week', 'Day'],
          selectedIndex: _viewIndex,
          onSelected: (index) => setState(() => _viewIndex = index),
        ),
        const SizedBox(height: AppSpacing.md),

        NeumorphicArchContainer(
          archHeight: 28,
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  NeumorphicCircleButton(
                    icon: Icons.chevron_left_rounded,
                    tooltip: 'Previous',
                    size: NeumorphicSizes.circleActionSm,
                    onPressed: () => _stepPeriod(-1),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          '${_monthNames[_focusedMonth.month - 1]} ${_focusedMonth.year}',
                          style: textTheme.titleLarge,
                          textAlign: TextAlign.center,
                        ),
                        TextButton(
                          onPressed: () {
                            final today = AppFormatters.dateOnly(
                              DateTime.now(),
                            );
                            setState(() {
                              _selectedDate = today;
                              _focusedMonth = DateTime(
                                today.year,
                                today.month,
                                1,
                              );
                            });
                          },
                          child: const Text('Today'),
                        ),
                      ],
                    ),
                  ),
                  NeumorphicCircleButton(
                    icon: Icons.chevron_right_rounded,
                    tooltip: 'Next',
                    size: NeumorphicSizes.circleActionSm,
                    onPressed: () => _stepPeriod(1),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              if (_viewIndex == 0)
                _MonthGrid(
                  month: _focusedMonth,
                  selectedDate: _selectedDate,
                  weekStartDay: settings.weekStartDay,
                  schedules: schedules,
                  tasks: tasks,
                  onSelectDate: (d) => setState(() => _selectedDate = d),
                )
              else if (_viewIndex == 1)
                _WeekStrip(
                  selectedDate: _selectedDate,
                  weekStartDay: settings.weekStartDay,
                  schedules: schedules,
                  tasks: tasks,
                  onSelectDate: (d) => setState(() => _selectedDate = d),
                ),
              const SizedBox(height: AppSpacing.md),
              // Selected date header + quick create actions
              Row(
                children: [
                  Expanded(
                    child: Text(
                      AppFormatters.formatDate(_selectedDate, settings),
                      style: textTheme.titleMedium,
                    ),
                  ),
                  NeumorphicPillButton(
                    label: '+ Class',
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    onPressed: () => showScheduleFormSheet(
                      context,
                      initialDate: _selectedDate,
                    ),
                  ),
                  const SizedBox(width: 8),
                  NeumorphicPillButton(
                    label: '+ Task',
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    onPressed: () => showTaskFormSheet(
                      context,
                      initialDueDate: _selectedDate,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (daySchedules.isEmpty && dayTasks.isEmpty)
                const EmptyStateView(
                  icon: Icons.calendar_month_outlined,
                  title: 'No calendar events',
                  description: 'Scheduled classes, deadlines, and key academic dates will be shown on your calendar.',
                  compact: true,
                )
              else
                Column(
                  children: [
                    for (final occ in daySchedules)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          occ.entry.category == ScheduleCategory.exam
                              ? Icons.school_outlined
                              : Icons.view_week_outlined,
                          color: neu.accentColor,
                        ),
                        title: Text(occ.entry.title),
                        subtitle: Text(
                          '${occ.entry.category.label} • '
                          '${AppFormatters.formatTimeRange(occ.entry.startMinutes, occ.entry.endMinutes, use24Hour: settings.use24HourTime)}',
                        ),
                        onTap: () => showScheduleDetailSheet(context, ref, occ),
                      ),
                    for (final task in dayTasks)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          task.isCompleted
                              ? Icons.check_circle
                              : Icons.radio_button_unchecked,
                          color: task.isOverdueAt(DateTime.now())
                              ? colorScheme.error
                              : neu.accentColor,
                        ),
                        title: Text(
                          task.title,
                          style: TextStyle(
                            decoration: task.isCompleted
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        subtitle: Text(
                          'Task • ${task.priority.label} • ${task.status.label}',
                        ),
                        onTap: () => showTaskDetailSheet(context, ref, task),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.selectedDate,
    required this.weekStartDay,
    required this.schedules,
    required this.tasks,
    required this.onSelectDate,
  });

  final DateTime month;
  final DateTime selectedDate;
  final int weekStartDay;
  final List<ScheduleEntry> schedules;
  final List<TaskItem> tasks;
  final ValueChanged<DateTime> onSelectDate;

  @override
  Widget build(BuildContext context) {
    final neu = NeumorphicTheme.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final headers = weekStartDay == DateTime.sunday
        ? const <String>['S', 'M', 'T', 'W', 'T', 'F', 'S']
        : const <String>['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final firstWeekday = DateTime(month.year, month.month, 1).weekday;
    final leadingBlanks = (firstWeekday - weekStartDay + 7) % 7;
    final totalCells = leadingBlanks + daysInMonth;
    final rows = (totalCells / 7).ceil();

    return Column(
      children: [
        Row(
          children: [
            for (final h in headers)
              Expanded(
                child: Center(
                  child: Text(
                    h,
                    style: textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        for (var r = 0; r < rows; r++) ...[
          if (r > 0) const SizedBox(height: 4),
          Row(
            children: [
              for (var c = 0; c < 7; c++)
                Expanded(
                  child: _buildCell(
                    context,
                    r * 7 + c - leadingBlanks + 1,
                    daysInMonth,
                    neu,
                    colorScheme,
                    textTheme,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildCell(
    BuildContext context,
    int dayNum,
    int daysInMonth,
    NeumorphicTheme neu,
    ColorScheme colorScheme,
    TextTheme textTheme,
  ) {
    if (dayNum < 1 || dayNum > daysInMonth) {
      return const SizedBox(height: 52);
    }
    final date = DateTime(month.year, month.month, dayNum);
    final isSelected = AppFormatters.isSameDay(date, selectedDate);
    final isToday = AppFormatters.isSameDay(date, DateTime.now());
    final hasSchedule = schedules.any((s) => s.occursOn(date));
    final hasTask = tasks.any(
      (t) => t.dueDate != null && AppFormatters.isSameDay(t.dueDate!, date),
    );
    final hasAnyEvent = hasSchedule || hasTask;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final animDuration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 220);

    final Color textColor = isSelected || isToday
        ? neu.accentColor
        : colorScheme.onSurface;

    final FontWeight fontWeight = isSelected || isToday
        ? FontWeight.w700
        : hasAnyEvent
        ? FontWeight.w600
        : FontWeight.w500;

    final TextStyle numeralStyle =
        (textTheme.labelMedium ?? const TextStyle(fontSize: 13)).copyWith(
          fontSize: 13,
          height: 1.0,
          color: textColor,
          fontWeight: fontWeight,
          fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
        );

    return Semantics(
      button: true,
      selected: isSelected,
      label:
          '${_monthNamesShort[month.month - 1]} $dayNum, ${month.year}'
          '${isToday ? ', today' : ''}'
          '${hasSchedule ? ', has schedule' : ''}'
          '${hasTask ? ', has task' : ''}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onSelectDate(date),
        child: SizedBox(
          height: 52,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Soft recessed (selected) / raised (today) Neumorphic squircle
              SizedBox(
                width: 38,
                height: 38,
                child: AnimatedSwitcher(
                  duration: animDuration,
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: isSelected
                      ? NeumorphicSurface(
                          key: const ValueKey<String>('selected'),
                          pathBuilder: (size) => NeumorphicPaths.roundedRect(
                            size: size,
                            radius: 14,
                          ),
                          isRecessed: true,
                          shadowIntensity: 0.72,
                          fillColor: neu.accentSoftColor,
                          child: Center(
                            child: Text('$dayNum', style: numeralStyle),
                          ),
                        )
                      : isToday
                      ? NeumorphicSurface(
                          key: const ValueKey<String>('today'),
                          pathBuilder: (size) => NeumorphicPaths.roundedRect(
                            size: size,
                            radius: 14,
                          ),
                          shadowIntensity: 0.65,
                          child: Center(
                            child: Text('$dayNum', style: numeralStyle),
                          ),
                        )
                      : Center(
                          key: const ValueKey<String>('default'),
                          child: Text('$dayNum', style: numeralStyle),
                        ),
                ),
              ),
              const SizedBox(height: 5),
              // Subtle slim pill markers separated evenly beneath each date
              SizedBox(
                height: 4,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (hasSchedule)
                      AnimatedContainer(
                        duration: animDuration,
                        curve: Curves.easeOutCubic,
                        width: hasTask ? 7 : 12,
                        height: 3.5,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? neu.accentColor
                              : neu.accentColor.withValues(alpha: 0.62),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    if (hasSchedule && hasTask) const SizedBox(width: 3),
                    if (hasTask)
                      AnimatedContainer(
                        duration: animDuration,
                        curve: Curves.easeOutCubic,
                        width: hasSchedule ? 7 : 12,
                        height: 3.5,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? colorScheme.onSurface
                              : colorScheme.onSurfaceVariant.withValues(
                                  alpha: 0.58,
                                ),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static const List<String> _monthNamesShort = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
    required this.selectedDate,
    required this.weekStartDay,
    required this.schedules,
    required this.tasks,
    required this.onSelectDate,
  });

  final DateTime selectedDate;
  final int weekStartDay;
  final List<ScheduleEntry> schedules;
  final List<TaskItem> tasks;
  final ValueChanged<DateTime> onSelectDate;

  static const List<String> _shortDays = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  @override
  Widget build(BuildContext context) {
    final neu = NeumorphicTheme.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final diff = (selectedDate.weekday - weekStartDay + 7) % 7;
    final start = selectedDate.subtract(Duration(days: diff));

    return Row(
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Builder(
              builder: (_) {
                final date = start.add(Duration(days: i));
                final isSelected = AppFormatters.isSameDay(date, selectedDate);
                final hasAny =
                    schedules.any((s) => s.occursOn(date)) ||
                    tasks.any(
                      (t) =>
                          t.dueDate != null &&
                          AppFormatters.isSameDay(t.dueDate!, date),
                    );
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onSelectDate(date),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: isSelected
                        ? NeumorphicSurface(
                            pathBuilder: (size) => NeumorphicPaths.roundedRect(
                              size: size,
                              radius: 16,
                            ),
                            isRecessed: true,
                            shadowIntensity: 0.72,
                            fillColor: neu.accentSoftColor,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Column(
                              children: [
                                Text(
                                  _shortDays[date.weekday - 1],
                                  style: textTheme.labelSmall?.copyWith(
                                    color: neu.accentColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${date.day}',
                                  style: textTheme.titleSmall?.copyWith(
                                    color: neu.accentColor,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  width: 5,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: hasAny
                                        ? neu.accentColor
                                        : Colors.transparent,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Column(
                              children: [
                                Text(
                                  _shortDays[date.weekday - 1],
                                  style: textTheme.labelSmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${date.day}',
                                  style: textTheme.titleSmall?.copyWith(
                                    color: colorScheme.onSurface,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  width: 5,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: hasAny
                                        ? neu.accentColor
                                        : Colors.transparent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
