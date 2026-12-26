import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/neumorphic/neumorphic_painter.dart';
import 'package:student_planner/core/neumorphic/neumorphic_paths.dart';
import 'package:student_planner/core/neumorphic/neumorphic_tokens.dart';
import 'package:student_planner/core/router/app_routes.dart';

/// A floating, sculpted Neumorphic bottom navigation dock.
///
/// Features:
/// - A continuous organic capsule silhouette with a smoothly animated upper
///   crest that glides above the active destination.
/// - Dual Neumorphic shadows (`(-4, -4, blur 12)` light and `(4, 4, blur 12)`
///   dark) following the exact custom path contour.
/// - An active destination combining a soft recessed socket with a raised
///   circular medallion and accent-blue icon/label treatment.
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

  static const double _crestHeight = 12;
  static const double _dockHeight = 82;

  @override
  Widget build(BuildContext context) {
    final neu = NeumorphicTheme.of(context);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final animDuration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 260);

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
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Center(
            heightFactor: 1.0,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final dockWidth = constraints.maxWidth;
                  final itemCount = destinations.length;
                  const horizontalInset = 10.0;
                  final usableWidth = dockWidth - horizontalInset * 2;
                  final slotWidth = usableWidth / itemCount;
                  final targetCenterX =
                      horizontalInset + slotWidth * (selectedIndex + 0.5);

                  return TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: targetCenterX),
                    duration: animDuration,
                    curve: Curves.easeOutCubic,
                    builder: (context, animatedCenterX, child) {
                      return SizedBox(
                        height: _dockHeight,
                        child: CustomPaint(
                          painter: _DockNeumorphicPainter(
                            activeCenterX: animatedCenterX,
                            crestHeight: _crestHeight,
                            theme: neu,
                          ),
                          child: child,
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: horizontalInset,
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
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DockNeumorphicPainter extends CustomPainter {
  const _DockNeumorphicPainter({
    required this.activeCenterX,
    required this.crestHeight,
    required this.theme,
  });

  final double activeCenterX;
  final double crestHeight;
  final NeumorphicTheme theme;

  @override
  void paint(Canvas canvas, Size size) {
    final painter = NeumorphicPathPainter(
      pathBuilder: (s) => NeumorphicPaths.floatingDock(
        size: s,
        activeCenterX: activeCenterX,
        crestHeight: crestHeight,
        crestHalfWidth: 40,
        cornerRadius: 28,
      ),
      theme: theme,
      shadowIntensity: 0.88,
    );
    painter.paint(canvas, size);
  }

  @override
  bool shouldRepaint(covariant _DockNeumorphicPainter oldDelegate) {
    return oldDelegate.activeCenterX != activeCenterX ||
        oldDelegate.crestHeight != crestHeight ||
        oldDelegate.theme != theme;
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

    final iconColor = isSelected
        ? neu.accentColor
        : colorScheme.onSurfaceVariant;
    final labelColor = isSelected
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
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // Sculpted circular medallion lifted gently into the dock crest
              AnimatedContainer(
                duration: animationDuration,
                curve: Curves.easeOutCubic,
                transform: Matrix4.translationValues(0, isSelected ? -3 : 2, 0),
                width: 44,
                height: 44,
                child: isSelected
                    ? NeumorphicSurface(
                        pathBuilder: (s) => NeumorphicPaths.roundedRect(
                          size: s,
                          radius: s.shortestSide / 2,
                        ),
                        isRecessed: true,
                        shadowIntensity: 0.65,
                        padding: const EdgeInsets.all(4),
                        child: NeumorphicSurface(
                          pathBuilder: (s) => NeumorphicPaths.roundedRect(
                            size: s,
                            radius: s.shortestSide / 2,
                          ),
                          shadowIntensity: 0.55,
                          fillColor: neu.surfaceColor,
                          child: Center(
                            child: Icon(
                              destination.selectedIcon,
                              size: 21,
                              color: iconColor,
                            ),
                          ),
                        ),
                      )
                    : Center(
                        child: Icon(
                          destination.icon,
                          size: 21,
                          color: iconColor,
                        ),
                      ),
              ),
              const SizedBox(height: 2),
              Padding(
                padding: const EdgeInsets.only(bottom: 9, left: 2, right: 2),
                child: AnimatedDefaultTextStyle(
                  duration: animationDuration,
                  curve: Curves.easeOutCubic,
                  style: (textTheme.labelSmall ?? const TextStyle(fontSize: 11))
                      .copyWith(
                        fontSize: 11,
                        height: 1.15,
                        color: labelColor,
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
