import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/neumorphic/neumorphic_painter.dart';
import 'package:student_planner/core/neumorphic/neumorphic_paths.dart';

/// Asymmetrically curved organic Neumorphic container.
class NeumorphicOrganicContainer extends StatelessWidget {
  const NeumorphicOrganicContainer({
    super.key,
    required this.child,
    this.preset = OrganicRadiusPreset.editorial,
    this.isRecessed = false,
    this.padding = const EdgeInsets.all(20),
    this.fillColor,
  });

  final Widget child;
  final OrganicRadiusPreset preset;
  final bool isRecessed;
  final EdgeInsetsGeometry padding;
  final Color? fillColor;

  @override
  Widget build(BuildContext context) {
    return NeumorphicSurface(
      pathBuilder: (size) =>
          NeumorphicPaths.organic(size: size, preset: preset),
      isRecessed: isRecessed,
      fillColor: fillColor,
      padding: padding,
      child: child,
    );
  }
}

/// Arch-topped Neumorphic container with a smoothly curved upper crown.
class NeumorphicArchContainer extends StatelessWidget {
  const NeumorphicArchContainer({
    super.key,
    required this.child,
    this.archHeight = 28,
    this.bottomRadius = 24,
    this.padding = const EdgeInsets.fromLTRB(22, 34, 22, 22),
  });

  final Widget child;
  final double archHeight;
  final double bottomRadius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return NeumorphicSurface(
      pathBuilder: (size) => NeumorphicPaths.arch(
        size: size,
        archHeight: archHeight,
        bottomRadius: bottomRadius,
      ),
      padding: padding,
      child: child,
    );
  }
}

/// Sculpted geometric container featuring a curved upper-right shoulder
/// silhouette that naturally frames an aligned header and corner action.
class NeumorphicSculptedPanel extends StatelessWidget {
  const NeumorphicSculptedPanel({
    super.key,
    required this.header,
    required this.child,
    this.cornerAction,
    this.notchWidth = 76,
    this.notchDepth = 58,
    this.contentPadding = const EdgeInsets.fromLTRB(22, 16, 22, 22),
  });

  final Widget header;
  final Widget child;
  final Widget? cornerAction;
  final double notchWidth;
  final double notchDepth;
  final EdgeInsetsGeometry contentPadding;

  @override
  Widget build(BuildContext context) {
    return NeumorphicSurface(
      pathBuilder: (size) => NeumorphicPaths.sculptedShoulder(
        size: size,
        notchWidth: notchWidth,
        notchDepth: notchDepth,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 5, 8, 0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(child: header),
                  if (cornerAction != null) ...[
                    const SizedBox(width: 16),
                    cornerAction!,
                  ],
                ],
              ),
            ),
          ),
          Padding(padding: contentPadding, child: child),
        ],
      ),
    );
  }
}

/// Recessed (inset) Neumorphic compartment for search wells, numeric readouts,
/// activity logs, and grouped option tracks.
class NeumorphicRecessedBox extends StatelessWidget {
  const NeumorphicRecessedBox({
    super.key,
    required this.child,
    this.borderRadius = 20,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    this.shadowIntensity = 0.85,
  });

  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final double shadowIntensity;

  @override
  Widget build(BuildContext context) {
    return NeumorphicSurface(
      pathBuilder: (size) =>
          NeumorphicPaths.roundedRect(size: size, radius: borderRadius),
      isRecessed: true,
      shadowIntensity: shadowIntensity,
      padding: padding,
      child: child,
    );
  }
}
