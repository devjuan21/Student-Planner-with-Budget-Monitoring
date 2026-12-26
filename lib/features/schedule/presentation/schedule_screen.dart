import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/constants/app_breakpoints.dart';
import 'package:student_planner/core/neumorphic/neumorphic_buttons.dart';
import 'package:student_planner/core/neumorphic/neumorphic_containers.dart';
import 'package:student_planner/core/neumorphic/neumorphic_folder_panel.dart';
import 'package:student_planner/core/neumorphic/neumorphic_paths.dart';
import 'package:student_planner/core/widgets/empty_state_view.dart';
import 'package:student_planner/core/widgets/responsive_page_container.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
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

  @override
  Widget build(BuildContext context) {
    return ResponsiveScrollPage(
      children: [
        NeumorphicRecessedBox(
          borderRadius: 26,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < _days.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: NeumorphicPillButton(
                      label: _days[i],
                      isSelected: _selectedDayIndex == i,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      onPressed: () => setState(() => _selectedDayIndex = i),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        NeumorphicFolderPanel(
          tabLabel: '${_days[_selectedDayIndex]} Timetable',
          tabIcon: Icons.view_week_outlined,
          tabPosition: FolderTabPosition.left,
          tabWidthRatio: 0.52,
          child: const EmptyStateView(
            icon: Icons.view_week_outlined,
            title: 'No schedule entries',
            description: 'Your weekly class timetable and study blocks will appear here once added.',
            compact: true,
          ),
        ),
      ],
    );
  }
}
