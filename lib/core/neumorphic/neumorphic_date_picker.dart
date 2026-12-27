import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/constants/app_breakpoints.dart';
import 'package:student_planner/core/neumorphic/neumorphic_buttons.dart';
import 'package:student_planner/core/neumorphic/neumorphic_painter.dart';
import 'package:student_planner/core/neumorphic/neumorphic_paths.dart';
import 'package:student_planner/core/neumorphic/neumorphic_surface_system.dart';
import 'package:student_planner/core/neumorphic/neumorphic_tokens.dart';
import 'package:student_planner/core/utils/app_formatters.dart';

/// Shows a custom pink Neumorphic date picker dialog matching the Student
/// Planner design system (light blush-pink and dark deep-plum themes).
Future<DateTime?> showNeumorphicDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  int weekStartDay = DateTime.monday,
  String title = 'Select Date',
}) {
  return showDialog<DateTime>(
    context: context,
    useRootNavigator: true,
    builder: (ctx) => _NeumorphicDatePickerDialog(
      initialDate: AppFormatters.dateOnly(initialDate),
      firstDate: AppFormatters.dateOnly(firstDate),
      lastDate: AppFormatters.dateOnly(lastDate),
      weekStartDay: weekStartDay,
      title: title,
    ),
  );
}

class _NeumorphicDatePickerDialog extends StatefulWidget {
  const _NeumorphicDatePickerDialog({
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
    required this.weekStartDay,
    required this.title,
  });

  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;
  final int weekStartDay;
  final String title;

  @override
  State<_NeumorphicDatePickerDialog> createState() =>
      _NeumorphicDatePickerDialogState();
}

class _NeumorphicDatePickerDialogState
    extends State<_NeumorphicDatePickerDialog> {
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

  static const List<String> _shortMonths = <String>[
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

  static const List<String> _shortWeekdays = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  late DateTime _selectedDate;
  late DateTime _focusedMonth;
  bool _pickingYear = false;

  @override
  void initState() {
    super.initState();
    _selectedDate = _clampDate(widget.initialDate);
    _focusedMonth = DateTime(_selectedDate.year, _selectedDate.month, 1);
  }

  DateTime _clampDate(DateTime date) {
    if (date.isBefore(widget.firstDate)) return widget.firstDate;
    if (date.isAfter(widget.lastDate)) return widget.lastDate;
    return date;
  }

  void _stepMonth(int delta) {
    final next = DateTime(_focusedMonth.year, _focusedMonth.month + delta, 1);
    final minMonth = DateTime(widget.firstDate.year, widget.firstDate.month, 1);
    final maxMonth = DateTime(widget.lastDate.year, widget.lastDate.month, 1);
    if (next.isBefore(minMonth) || next.isAfter(maxMonth)) return;
    setState(() => _focusedMonth = next);
  }

  String _formatHeaderDate(DateTime d) {
    final wd = _shortWeekdays[d.weekday - 1];
    final mon = _shortMonths[d.month - 1];
    return '$wd, $mon ${d.day}, ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final neu = NeumorphicTheme.of(context);

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
          decoration: BoxDecoration(
            color: neu.baseColor,
            borderRadius: BorderRadius.circular(NeumorphicSizes.panelRadius),
            border: Border.all(
              color: neu.borderHighlight.withValues(alpha: 0.45),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.20),
                offset: const Offset(0, 12),
                blurRadius: 28,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header: title + formatted selected date + Today shortcut
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: textTheme.labelMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _formatHeaderDate(_selectedDate),
                          style: textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  NeumorphicFilterPill(
                    label: 'Today',
                    showCheckmark: false,
                    onTap: () {
                      final today = _clampDate(
                        AppFormatters.dateOnly(DateTime.now()),
                      );
                      setState(() {
                        _selectedDate = today;
                        _focusedMonth = DateTime(today.year, today.month, 1);
                        _pickingYear = false;
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              // Month / Year bar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  NeumorphicCircleButton(
                    icon: Icons.chevron_left_rounded,
                    tooltip: 'Previous Month',
                    size: NeumorphicSizes.circleActionSm,
                    onPressed: () => _stepMonth(-1),
                  ),
                  NeumorphicFilterPill(
                    label:
                        '${_monthNames[_focusedMonth.month - 1]} ${_focusedMonth.year}',
                    icon: _pickingYear
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    isSelected: _pickingYear,
                    showCheckmark: false,
                    onTap: () => setState(() => _pickingYear = !_pickingYear),
                  ),
                  NeumorphicCircleButton(
                    icon: Icons.chevron_right_rounded,
                    tooltip: 'Next Month',
                    size: NeumorphicSizes.circleActionSm,
                    onPressed: () => _stepMonth(1),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              // Calendar grid or Year grid
              if (_pickingYear)
                _buildYearGrid(neu, colorScheme, textTheme)
              else
                _buildDayGrid(neu, colorScheme, textTheme),

              const SizedBox(height: AppSpacing.md),

              // Actions
              Row(
                children: [
                  Expanded(
                    child: NeumorphicPillButton(
                      label: 'Cancel',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: FilledButton(
                        onPressed: () =>
                            Navigator.of(context).pop(_selectedDate),
                        child: const Text('Select'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildYearGrid(
    NeumorphicTheme neu,
    ColorScheme colorScheme,
    TextTheme textTheme,
  ) {
    final years = <int>[
      for (var y = widget.firstDate.year; y <= widget.lastDate.year; y++) y,
    ];
    return SecondarySurfaceContainer(
      padding: const EdgeInsets.all(12),
      child: SizedBox(
        height: 236,
        child: GridView.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.1,
          ),
          itemCount: years.length,
          itemBuilder: (_, index) {
            final year = years[index];
            final isSelected = year == _focusedMonth.year;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                setState(() {
                  _focusedMonth = DateTime(year, _focusedMonth.month, 1);
                  _pickingYear = false;
                });
              },
              child: isSelected
                  ? NeumorphicSurface(
                      pathBuilder: (size) =>
                          NeumorphicPaths.roundedRect(size: size, radius: 14),
                      isRecessed: true,
                      shadowIntensity: 0.72,
                      fillColor: neu.accentSoftColor,
                      child: Center(
                        child: Text(
                          '$year',
                          style: textTheme.labelLarge?.copyWith(
                            color: neu.accentColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    )
                  : Center(
                      child: Text(
                        '$year',
                        style: textTheme.labelLarge?.copyWith(
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildDayGrid(
    NeumorphicTheme neu,
    ColorScheme colorScheme,
    TextTheme textTheme,
  ) {
    final headers = widget.weekStartDay == DateTime.sunday
        ? const <String>['S', 'M', 'T', 'W', 'T', 'F', 'S']
        : const <String>['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    final daysInMonth = DateTime(
      _focusedMonth.year,
      _focusedMonth.month + 1,
      0,
    ).day;
    final firstWeekday = DateTime(
      _focusedMonth.year,
      _focusedMonth.month,
      1,
    ).weekday;
    final leadingBlanks = (firstWeekday - widget.weekStartDay + 7) % 7;
    final totalCells = leadingBlanks + daysInMonth;
    final rows = (totalCells / 7).ceil();
    final today = AppFormatters.dateOnly(DateTime.now());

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
        for (var r = 0; r < rows; r++)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                for (var c = 0; c < 7; c++)
                  Expanded(
                    child: _buildDayCell(
                      r * 7 + c - leadingBlanks + 1,
                      daysInMonth,
                      today,
                      neu,
                      colorScheme,
                      textTheme,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildDayCell(
    int dayNum,
    int daysInMonth,
    DateTime today,
    NeumorphicTheme neu,
    ColorScheme colorScheme,
    TextTheme textTheme,
  ) {
    if (dayNum < 1 || dayNum > daysInMonth) {
      return const SizedBox(height: 38);
    }
    final date = DateTime(_focusedMonth.year, _focusedMonth.month, dayNum);
    final isDisabled =
        date.isBefore(widget.firstDate) || date.isAfter(widget.lastDate);
    final isSelected = AppFormatters.isSameDay(date, _selectedDate);
    final isToday = AppFormatters.isSameDay(date, today);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: isDisabled ? null : () => setState(() => _selectedDate = date),
      child: SizedBox(
        height: 38,
        child: Center(
          child: SizedBox(
            width: 36,
            height: 36,
            child: isSelected
                ? NeumorphicSurface(
                    pathBuilder: (size) =>
                        NeumorphicPaths.roundedRect(size: size, radius: 14),
                    isRecessed: true,
                    shadowIntensity: 0.72,
                    fillColor: neu.accentSoftColor,
                    child: Center(
                      child: Text(
                        '$dayNum',
                        style: textTheme.labelMedium?.copyWith(
                          color: neu.accentColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  )
                : isToday
                ? NeumorphicSurface(
                    pathBuilder: (size) =>
                        NeumorphicPaths.roundedRect(size: size, radius: 14),
                    shadowIntensity: 0.65,
                    child: Center(
                      child: Text(
                        '$dayNum',
                        style: textTheme.labelMedium?.copyWith(
                          color: neu.accentColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  )
                : Center(
                    child: Text(
                      '$dayNum',
                      style: textTheme.labelMedium?.copyWith(
                        color: isDisabled
                            ? colorScheme.onSurfaceVariant.withValues(
                                alpha: 0.4,
                              )
                            : colorScheme.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
