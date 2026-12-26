import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/constants/app_breakpoints.dart';
import 'package:student_planner/core/neumorphic/neumorphic_containers.dart';
import 'package:student_planner/core/neumorphic/neumorphic_segmented_track.dart';
import 'package:student_planner/core/widgets/empty_state_view.dart';
import 'package:student_planner/core/widgets/responsive_page_container.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  static const List<String> _periods = <String>['Week', 'Month', 'Term'];
  int _selectedPeriod = 1;

  @override
  Widget build(BuildContext context) {
    return ResponsiveScrollPage(
      children: [
        NeumorphicSegmentedTrack(
          labels: _periods,
          selectedIndex: _selectedPeriod,
          onSelected: (index) => setState(() => _selectedPeriod = index),
        ),
        const SizedBox(height: AppSpacing.lg),
        const NeumorphicArchContainer(
          archHeight: 28,
          child: EmptyStateView(
            icon: Icons.bar_chart_outlined,
            title: 'No reports available',
            description: 'Spending breakdowns and academic progress summaries will be generated once you record data.',
            compact: true,
          ),
        ),
      ],
    );
  }
}
