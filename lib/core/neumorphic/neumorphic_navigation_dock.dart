import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/neumorphic/neumorphic_painter.dart';
import 'package:student_planner/core/neumorphic/neumorphic_paths.dart';
import 'package:student_planner/core/neumorphic/neumorphic_tokens.dart';
import 'package:student_planner/core/router/app_routes.dart';

/// A floating, sculpted Neumorphic bottom navigation dock with a concentric,
/// symmetrically proportioned sliding active indicator.
///
/// The active capsule's width and position are derived directly from the
/// available dock width and destination count, maintaining equal breathing room
/// at every position including the first (Dashboard) and last (Budget) tabs.
class NeumorphicNavigationDock extends StatelessWidget {
  const NeumorphicNavigationDock({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final List<AppDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  static const double _dockHeight = 76;
  static const double _dockOuterRadius = 30;
  static const double _horizontalInset = 10;
  static const double _verticalInset = 8;
  static const double _indicatorRadius = _dockOuterRadius - _verticalInset;

  @override
  Widget build(BuildContext context) {
    final neu = NeumorphicTheme.of(context);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final animDuration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 250);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            neu.baseColor.withValues(alpha: 0),
            neu.baseColor.withValues(alpha: 0.92),
            neu.baseColor,
          ],
          stops: const <double>[0.0, 0.35, 0.72],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
          child: Center(
            heightFactor: 1.0,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: SizedBox(
                height: _dockHeight,
                child: NeumorphicSurface(
                  pathBuilder: (size) => NeumorphicPaths.roundedRect(
                    size: size,
                    radius: _dockOuterRadius,
                  ),
                  shadowIntensity: 0.88,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final dockWidth = constraints.maxWidth;
                      final itemCount = destinations.length;
                      final usableWidth = dockWidth - _horizontalInset * 2;
                      final slotWidth = usableWidth / itemCount;
                      final indicatorWidth = (slotWidth - 4).clamp(54.0, 72.0);
                      final indicatorHeight = _dockHeight - _verticalInset * 2;
                      final targetLeft =
                          _horizontalInset +
                          selectedIndex * slotWidth +
                          (slotWidth - indicatorWidth) / 2;

                      return Stack(
                        children: [
                          // Smoothly gliding concentric recessed Neumorphic capsule
                          TweenAnimationBuilder<double>(
                            tween: Tween<double>(end: targetLeft),
                            duration: animDuration,
                            curve: Curves.easeOutCubic,
                            builder: (context, animatedLeft, child) {
                              return Positioned(
                                left: animatedLeft,
                                top: _verticalInset,
                                width: indicatorWidth,
                                height: indicatorHeight,
                                child: child!,
                              );
                            },
                            child: NeumorphicSurface(
                              pathBuilder: (size) =>
                                  NeumorphicPaths.roundedRect(
                                    size: size,
                                    radius: _indicatorRadius,
                                  ),
                              isRecessed: true,
                              shadowIntensity: 0.72,
                              fillColor: neu.recessedColor,
                              child: const SizedBox.expand(),
                            ),
                          ),
                          // Destination items aligned cleanly over their slots
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: _horizontalInset,
                            ),
                            child: Row(
                              children: [
                                for (var i = 0; i < itemCount; i++)
                                  Expanded(
                                    child: _DockDestinationItem(
                                      destination: destinations[i],
                                      isSelected: i == selectedIndex,
                                      animationDuration: animDuration,
                                      onTap: () => onDestinationSelected(i),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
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

class _DockDestinationItem extends StatelessWidget {
  const _DockDestinationItem({
    required this.destination,
    required this.isSelected,
    required this.animationDuration,
    required this.onTap,
  });

  final AppDestination destination;
  final bool isSelected;
  final Duration animationDuration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final neu = NeumorphicTheme.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final foregroundColor = isSelected
        ? neu.accentColor
        : colorScheme.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: isSelected,
      label: destination.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: NeumorphicNavigationDock._dockHeight,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: isSelected ? 1.06 : 1.0,
                duration: animationDuration,
                curve: Curves.easeOutCubic,
                child: Icon(
                  isSelected ? destination.selectedIcon : destination.icon,
                  size: 22,
                  color: foregroundColor,
                ),
              ),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: AnimatedDefaultTextStyle(
                  duration: animationDuration,
                  curve: Curves.easeOutCubic,
                  style: (textTheme.labelSmall ?? const TextStyle(fontSize: 11))
                      .copyWith(
                        fontSize: 11,
                        height: 1.15,
                        color: foregroundColor,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                  child: Text(
                    destination.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
