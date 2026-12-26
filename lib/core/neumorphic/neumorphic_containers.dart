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

/// Folder-inspired sculpted container with an upper-left curved tab and a
/// floating circular action button intentionally overlapping the upper-right
/// boundary of the card.
class NeumorphicSculptedPanel extends StatelessWidget {
  const NeumorphicSculptedPanel({
    super.key,
    required this.header,
    required this.child,
    this.cornerAction,
    this.tabHeight = 20,
    this.tabWidthRatio = 0.42,
    this.actionSize = 48,
    this.contentPadding = const EdgeInsets.fromLTRB(20, 16, 20, 20),
  });

  final Widget header;
  final Widget child;
  final Widget? cornerAction;
  final double tabHeight;
  final double tabWidthRatio;
  final double actionSize;
  final EdgeInsetsGeometry contentPadding;

  @override
  Widget build(BuildContext context) {
    // Center the floating action vertically on the folder's upper-right edge
    // (y = tabHeight) so roughly half protrudes above and half overlaps inside.
    final actionTop = tabHeight - (actionSize / 2);

    return Padding(
      padding: EdgeInsets.only(top: actionTop < 0 ? -actionTop + 2 : 0),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          NeumorphicSurface(
            pathBuilder: (size) => NeumorphicPaths.folder(
              size: size,
              tabPosition: FolderTabPosition.left,
              tabWidthRatio: tabWidthRatio,
              tabHeight: tabHeight,
              cornerRadius: 24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(height: tabHeight),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    16,
                    cornerAction != null ? actionSize + 14 : 20,
                    0,
                  ),
                  child: header,
                ),
                Padding(padding: contentPadding, child: child),
              ],
            ),
          ),
          if (cornerAction != null)
            Positioned(top: actionTop, right: -6, child: cornerAction!),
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
