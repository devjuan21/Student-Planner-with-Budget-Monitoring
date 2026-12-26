import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/constants/app_breakpoints.dart';
import 'package:student_planner/core/neumorphic/neumorphic_painter.dart';
import 'package:student_planner/core/neumorphic/neumorphic_paths.dart';
import 'package:student_planner/core/neumorphic/neumorphic_tokens.dart';

/// Reusable Neumorphic empty-state layout with a circular raised icon
/// medallion and restrained typography.
class EmptyStateView extends StatelessWidget {
  const EmptyStateView({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.action,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String description;
  final Widget? action;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final neu = NeumorphicTheme.of(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: EdgeInsets.symmetric(
            vertical: compact ? AppSpacing.sm : AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(
                child: SizedBox(
                  width: compact ? 48 : 60,
                  height: compact ? 48 : 60,
                  child: NeumorphicSurface(
                    pathBuilder: (size) => NeumorphicPaths.roundedRect(
                      size: size,
                      radius: size.shortestSide / 2,
                    ),
                    shadowIntensity: 0.85,
                    child: Center(
                      child: Icon(
                        icon,
                        size: compact ? 22 : 26,
                        color: neu.accentColor,
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(height: compact ? AppSpacing.sm : AppSpacing.md),
              Text(
                title,
                style: compact ? textTheme.titleMedium : textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                description,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              if (action != null) ...[
                const SizedBox(height: AppSpacing.md),
                action!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
