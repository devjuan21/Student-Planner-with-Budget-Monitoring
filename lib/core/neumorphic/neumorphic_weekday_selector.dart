import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/neumorphic/neumorphic_containers.dart';
import 'package:student_planner/core/neumorphic/neumorphic_painter.dart';
import 'package:student_planner/core/neumorphic/neumorphic_paths.dart';
import 'package:student_planner/core/neumorphic/neumorphic_tokens.dart';

/// Responsive, evenly spaced Neumorphic weekday selector (Mon–Sun).
///
/// Adapts circle diameters dynamically to available width so all seven days
/// remain visible with balanced spacing and zero horizontal clipping.
class NeumorphicWeekdaySelector extends StatelessWidget {
  const NeumorphicWeekdaySelector({
    super.key,
    required this.days,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> days;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final neu = NeumorphicTheme.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 200);

    return NeumorphicRecessedBox(
      borderRadius: NeumorphicSizes.trackRadius,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      shadowIntensity: 0.78,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final slotWidth = constraints.maxWidth / days.length;
          final circleDiameter = (slotWidth - 4).clamp(36.0, 44.0);

          return Row(
            children: [
              for (var i = 0; i < days.length; i++)
                Expanded(
                  child: _WeekdayCircleItem(
                    label: days[i],
                    diameter: circleDiameter,
                    isSelected: i == selectedIndex,
                    duration: duration,
                    neu: neu,
                    colorScheme: colorScheme,
                    textTheme: textTheme,
                    onTap: () => onSelected(i),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _WeekdayCircleItem extends StatelessWidget {
  const _WeekdayCircleItem({
    required this.label,
    required this.diameter,
    required this.isSelected,
    required this.duration,
    required this.neu,
    required this.colorScheme,
    required this.textTheme,
    required this.onTap,
  });

  final String label;
  final double diameter;
  final bool isSelected;
  final Duration duration;
  final NeumorphicTheme neu;
  final ColorScheme colorScheme;
  final TextTheme textTheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 48,
          child: Center(
            child: AnimatedScale(
              scale: isSelected ? 1.03 : 1.0,
              duration: duration,
              curve: Curves.easeOutCubic,
              child: SizedBox(
                width: diameter,
                height: diameter,
                child: isSelected
                    ? NeumorphicSurface(
                        pathBuilder: (size) => NeumorphicPaths.roundedRect(
                          size: size,
                          radius: size.shortestSide / 2,
                        ),
                        shadowIntensity: 0.65,
                        fillColor: neu.surfaceColor,
                        child: Center(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: (textTheme.labelMedium ?? const TextStyle())
                                .copyWith(
                                  fontSize: 12,
                                  height: 1.0,
                                  color: neu.accentColor,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                      )
                    : Center(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: (textTheme.labelMedium ?? const TextStyle())
                              .copyWith(
                                fontSize: 12,
                                height: 1.0,
                                color: colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                              ),
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
