import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/constants/app_breakpoints.dart';
import 'package:student_planner/core/neumorphic/neumorphic_buttons.dart';
import 'package:student_planner/core/neumorphic/neumorphic_containers.dart';
import 'package:student_planner/core/neumorphic/neumorphic_paths.dart';
import 'package:student_planner/core/widgets/empty_state_view.dart';
import 'package:student_planner/core/widgets/responsive_page_container.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  static const List<String> _filters = <String>['All', 'Pending', 'Completed'];
  int _selectedFilter = 0;

  @override
  Widget build(BuildContext context) {
    return ResponsiveScrollPage(
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (var i = 0; i < _filters.length; i++)
              NeumorphicPillButton(
                label: _filters[i],
                isSelected: _selectedFilter == i,
                onPressed: () => setState(() => _selectedFilter = i),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        const NeumorphicOrganicContainer(
          preset: OrganicRadiusPreset.swoop,
          padding: EdgeInsets.all(24),
          child: EmptyStateView(
            icon: Icons.check_circle_outline,
            title: 'No tasks recorded',
            description: 'Assignments, exams, and personal study tasks will appear here once created.',
            compact: true,
          ),
        ),
      ],
    );
  }
}
