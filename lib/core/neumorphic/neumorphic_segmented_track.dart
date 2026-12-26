import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/neumorphic/neumorphic_containers.dart';
import 'package:student_planner/core/neumorphic/neumorphic_painter.dart';
import 'package:student_planner/core/neumorphic/neumorphic_paths.dart';
import 'package:student_planner/core/neumorphic/neumorphic_tokens.dart';

/// Unified recessed Neumorphic segmented track with a raised active pill.
///
/// Used for mutually exclusive options such as task filters, report periods,
/// and theme mode selection so selected/unselected depth cues are consistent.
class NeumorphicSegmentedTrack extends StatelessWidget {
  const NeumorphicSegmentedTrack({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> labels;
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
        : const Duration(milliseconds: 220);

    return NeumorphicRecessedBox(
      borderRadius: NeumorphicSizes.trackRadius,
      padding: const EdgeInsets.all(6),
      shadowIntensity: 0.78,
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Semantics(
                  button: true,
                  selected: i == selectedIndex,
                  label: labels[i],
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onSelected(i),
                    child: SizedBox(
                      height: 44,
                      child: i == selectedIndex
                          ? NeumorphicSurface(
                              pathBuilder: (size) =>
                                  NeumorphicPaths.roundedRect(
                                    size: size,
                                    radius: size.height / 2,
                                  ),
                              shadowIntensity: 0.65,
                              fillColor: neu.surfaceColor,
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  child: AnimatedDefaultTextStyle(
                                    duration: duration,
                                    style:
                                        (textTheme.labelLarge ??
                                                const TextStyle())
                                            .copyWith(
                                              color: neu.accentColor,
                                              fontWeight: FontWeight.w600,
                                            ),
                                    child: Text(
                                      labels[i],
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                              ),
                            )
                          : Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                child: AnimatedDefaultTextStyle(
                                  duration: duration,
                                  style:
                                      (textTheme.labelLarge ??
                                              const TextStyle())
                                          .copyWith(
                                            color: colorScheme.onSurfaceVariant,
                                            fontWeight: FontWeight.w500,
                                          ),
                                  child: Text(
                                    labels[i],
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
