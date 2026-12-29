import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/constants/app_breakpoints.dart';
import 'package:student_planner/core/neumorphic/neumorphic_buttons.dart';
import 'package:student_planner/core/neumorphic/neumorphic_containers.dart';
import 'package:student_planner/core/neumorphic/neumorphic_segmented_track.dart';
import 'package:student_planner/core/neumorphic/neumorphic_surface_system.dart';
import 'package:student_planner/core/neumorphic/neumorphic_tokens.dart';
import 'package:student_planner/core/neumorphic/neumorphic_weekday_selector.dart';
import 'package:student_planner/core/providers/app_providers.dart';
import 'package:student_planner/core/utils/app_formatters.dart';
import 'package:student_planner/core/widgets/empty_state_view.dart';
import 'package:student_planner/core/widgets/responsive_page_container.dart';
import 'package:student_planner/features/schedule/models/schedule_entry.dart';
import 'package:student_planner/features/schedule/presentation/schedule_form_sheet.dart';
import 'package:student_planner/features/schedule/services/schedule_service.dart';
import 'package:student_planner/features/settings/models/app_settings.dart';

class ScheduleScreen extends ConsumerStatefulWidget {
  const ScheduleScreen({super.key});

  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen> {
  static const List<String> _days = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  int _selectedDayIndex = DateTime.now().weekday - 1;
  int _viewModeIndex = 0; // 0 = Daily, 1 = Weekly
  ScheduleCategory? _categoryFilter;
  String _searchQuery = '';

  DateTime _dateForSelectedDay() {
    final now = AppFormatters.dateOnly(DateTime.now());
    final monday = now.subtract(Duration(days: now.weekday - 1));
    return monday.add(Duration(days: _selectedDayIndex));
  }

  List<ScheduleEntry> _applyFilters(List<ScheduleEntry> entries) {
    final q = _searchQuery.trim().toLowerCase();
    return entries
        .where((e) {
          if (_categoryFilter != null && e.category != _categoryFilter) {
            return false;
          }
          if (q.isNotEmpty) {
            final matchTitle = e.title.toLowerCase().contains(q);
            final matchSub = (e.subject ?? '').toLowerCase().contains(q);
            final matchLoc = (e.location ?? '').toLowerCase().contains(q);
            final matchInst = (e.instructor ?? '').toLowerCase().contains(q);
            if (!matchTitle && !matchSub && !matchLoc && !matchInst) {
              return false;
            }
          }
          return true;
        })
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final schedulesAsync = ref.watch(schedulesProvider);
    final settings = ref.watch(settingsProvider).value ?? const AppSettings();
    final textTheme = Theme.of(context).textTheme;
    final neu = NeumorphicTheme.of(context);
    final selectedDate = _dateForSelectedDay();

    return ResponsiveScrollPage(
      children: [
        // Search + Add action row
        Row(
          children: [
            Expanded(
              child: NeumorphicSearchField(
                hintText: 'Search schedules...',
                onChanged: (v) => setState(() => _searchQuery = v),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            NeumorphicCircleButton(
              icon: Icons.add_rounded,
              tooltip: 'Add Schedule',
              size: NeumorphicSizes.circleActionSm,
              iconColor: neu.accentColor,
              onPressed: () =>
                  showScheduleFormSheet(context, initialDate: selectedDate),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        // Daily / Weekly view mode toggle
        NeumorphicSegmentedTrack(
          labels: const <String>['Daily', 'Weekly'],
          selectedIndex: _viewModeIndex,
          onSelected: (index) => setState(() => _viewModeIndex = index),
        ),
        const SizedBox(height: AppSpacing.md),

        // Category filter pills (Neumorphic raised/recessed)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: NeumorphicFilterPill(
                  label: 'All',
                  isSelected: _categoryFilter == null,
                  onTap: () => setState(() => _categoryFilter = null),
                ),
              ),
              for (final cat in ScheduleCategory.values)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: NeumorphicFilterPill(
                    label: cat.label,
                    isSelected: _categoryFilter == cat,
                    onTap: () => setState(
                      () =>
                          _categoryFilter = _categoryFilter == cat ? null : cat,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        if (_viewModeIndex == 0) ...[
          NeumorphicWeekdaySelector(
            days: _days,
            selectedIndex: _selectedDayIndex,
            onSelected: (index) => setState(() => _selectedDayIndex = index),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],

        schedulesAsync.when(
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: CircularProgressIndicator(),
            ),
          ),
          error: (err, _) => SecondarySurfaceContainer(
            child: Text('Could not load schedules: $err'),
          ),
          data: (allEntries) {
            final filtered = _applyFilters(allEntries);
            if (_viewModeIndex == 0) {
              final occurrences = ScheduleLogic.occurrencesForDate(
                filtered,
                selectedDate,
              );
              return NeumorphicSculptedPanel(
                header: Row(
                  children: [
                    Icon(
                      Icons.view_week_outlined,
                      size: 20,
                      color: neu.accentColor,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: Text(
                        '${_days[_selectedDayIndex]} Timetable',
                        style: textTheme.titleMedium?.copyWith(fontSize: 17),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                cornerAction: NeumorphicCircleButton(
                  icon: Icons.add_rounded,
                  tooltip: 'Add Schedule',
                  size: NeumorphicSizes.circleActionMd,
                  iconSize: NeumorphicSizes.iconMd,
                  iconColor: neu.accentColor,
                  onPressed: () =>
                      showScheduleFormSheet(context, initialDate: selectedDate),
                ),
                child: occurrences.isEmpty
                    ? EmptyStateView(
                        icon: Icons.view_week_outlined,
                        title: 'No schedule entries',
                        description: 'Your weekly class timetable and study blocks will appear here once added.',
                        compact: true,
                        action: NeumorphicPillButton(
                          label: 'Add Schedule',
                          icon: Icons.add_rounded,
                          onPressed: () => showScheduleFormSheet(
                            context,
                            initialDate: selectedDate,
                          ),
                        ),
                      )
                    : Column(
                        children: [
                          for (var i = 0; i < occurrences.length; i++) ...[
                            if (i > 0) const Divider(height: 16),
                            _ScheduleOccurrenceTile(
                              occurrence: occurrences[i],
                              settings: settings,
                              onTap: () => showScheduleDetailSheet(
                                context,
                                ref,
                                occurrences[i],
                              ),
                            ),
                          ],
                        ],
                      ),
              );
            }

            // Weekly view: show all 7 days of the current week.
            final now = AppFormatters.dateOnly(DateTime.now());
            final monday = now.subtract(Duration(days: now.weekday - 1));
            var totalWeekCount = 0;
            final dayWidgets = <Widget>[];
            for (var d = 0; d < 7; d++) {
              final date = monday.add(Duration(days: d));
              final occs = ScheduleLogic.occurrencesForDate(filtered, date);
              if (occs.isEmpty) continue;
              totalWeekCount += occs.length;
              dayWidgets.add(
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_days[d]} • ${AppFormatters.formatDate(date, settings)}',
                        style: textTheme.labelLarge?.copyWith(
                          color: neu.accentColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      for (final occ in occs)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _ScheduleOccurrenceTile(
                            occurrence: occ,
                            settings: settings,
                            onTap: () =>
                                showScheduleDetailSheet(context, ref, occ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }

            return NeumorphicSculptedPanel(
              header: Row(
                children: [
                  Icon(
                    Icons.view_week_outlined,
                    size: 20,
                    color: neu.accentColor,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      'Weekly Schedule',
                      style: textTheme.titleMedium?.copyWith(fontSize: 17),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              cornerAction: NeumorphicCircleButton(
                icon: Icons.add_rounded,
                tooltip: 'Add Schedule',
                size: NeumorphicSizes.circleActionMd,
                iconSize: NeumorphicSizes.iconMd,
                iconColor: neu.accentColor,
                onPressed: () => showScheduleFormSheet(context),
              ),
              child: totalWeekCount == 0
                  ? EmptyStateView(
                      icon: Icons.view_week_outlined,
                      title: 'No schedules this week',
                      description: 'Add classes, study blocks, or exams to build your weekly timetable.',
                      compact: true,
                      action: NeumorphicPillButton(
                        label: 'Add Schedule',
                        icon: Icons.add_rounded,
                        onPressed: () => showScheduleFormSheet(context),
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: dayWidgets,
                    ),
            );
          },
        ),
      ],
    );
  }
}

class _ScheduleOccurrenceTile extends StatelessWidget {
  const _ScheduleOccurrenceTile({
    required this.occurrence,
    required this.settings,
    required this.onTap,
  });

  final ScheduleOccurrence occurrence;
  final AppSettings settings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final entry = occurrence.entry;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final neu = NeumorphicTheme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 44,
              decoration: BoxDecoration(
                color: neu.accentColor,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.title,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (entry.subject != null &&
                      entry.subject!.isNotEmpty &&
                      entry.subject!.toLowerCase() !=
                          entry.title.toLowerCase()) ...[
                    const SizedBox(height: 1),
                    Text(
                      entry.subject!,
                      style: textTheme.labelSmall?.copyWith(
                        color: neu.accentColor,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 2),
                  Text(
                    AppFormatters.formatTimeRange(
                      entry.startMinutes,
                      entry.endMinutes,
                      use24Hour: settings.use24HourTime,
                    ),
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (entry.location != null && entry.location!.isNotEmpty)
                    Text(
                      entry.location!,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              entry.category.label,
              style: textTheme.labelSmall?.copyWith(color: neu.accentColor),
            ),
          ],
        ),
      ),
    );
  }
}
