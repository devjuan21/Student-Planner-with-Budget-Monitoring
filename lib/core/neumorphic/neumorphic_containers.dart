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

/// Sculpted folder-inspired container whose upper-right contour forms a true
/// concentric circular pocket around its paired circular action button.
///
/// The card path and circular button share the exact center
/// `(width - actionSize/2, actionSize/2)` so both shapes read as one
/// coordinated Neumorphic composition.
class NeumorphicSculptedPanel extends StatelessWidget {
  const NeumorphicSculptedPanel({
    super.key,
    required this.header,
    required this.child,
    this.cornerAction,
    this.actionSize = 52,
    this.pocketGap = 8,
    this.contentPadding = const EdgeInsets.fromLTRB(20, 18, 20, 20),
  });

  final Widget header;
  final Widget child;
  final Widget? cornerAction;
  final double actionSize;
  final double pocketGap;
  final EdgeInsetsGeometry contentPadding;

  @override
  Widget build(BuildContext context) {
    final headerRightClearance = cornerAction != null
        ? actionSize + pocketGap + 24
        : 20.0;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        NeumorphicSurface(
          pathBuilder: (size) => NeumorphicPaths.cornerPocket(
            size: size,
            actionSize: actionSize,
            gap: pocketGap,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(20, 20, headerRightClearance, 0),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: actionSize - 16),
                  child: Align(alignment: Alignment.centerLeft, child: header),
                ),
              ),
              Padding(padding: contentPadding, child: child),
            ],
          ),
        ),
        if (cornerAction != null)
          Positioned(
            top: 0,
            right: 0,
            width: actionSize,
            height: actionSize,
            child: cornerAction!,
          ),
      ],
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
