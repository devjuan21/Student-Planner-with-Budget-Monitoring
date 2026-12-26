import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/constants/app_breakpoints.dart';
import 'package:student_planner/core/neumorphic/neumorphic_buttons.dart';
import 'package:student_planner/core/neumorphic/neumorphic_containers.dart';
import 'package:student_planner/core/neumorphic/neumorphic_paths.dart';
import 'package:student_planner/core/neumorphic/neumorphic_tokens.dart';
import 'package:student_planner/core/router/app_routes.dart';
import 'package:student_planner/core/widgets/empty_state_view.dart';
import 'package:student_planner/core/widgets/responsive_page_container.dart';

class BudgetScreen extends StatelessWidget {
  const BudgetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final neu = NeumorphicTheme.of(context);

    return ResponsiveScrollPage(
      children: [
        NeumorphicSculptedPanel(
          header: Row(
            children: [
              Icon(
                Icons.pie_chart_outline_rounded,
                size: 20,
                color: neu.accentColor,
              ),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  'Budget Summary',
                  style: textTheme.titleMedium?.copyWith(fontSize: 17),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          cornerAction: NeumorphicCircleButton(
            icon: Icons.bar_chart_outlined,
            tooltip: 'Open Reports',
            size: NeumorphicSizes.circleActionSm,
            iconSize: 20,
            iconColor: neu.accentColor,
            onPressed: () => context.go(AppRoutes.reports),
          ),
          child: NeumorphicRecessedBox(
            borderRadius: 20,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Available Budget',
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text('—', style: textTheme.headlineSmall),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const NeumorphicOrganicContainer(
          preset: OrganicRadiusPreset.pebble,
          padding: EdgeInsets.all(24),
          child: EmptyStateView(
            icon: Icons.account_balance_wallet_outlined,
            title: 'No budget records yet',
            description: 'Your allowances, spending limits, and recorded expenses will appear here once added.',
            compact: true,
          ),
        ),
      ],
    );
  }
}
