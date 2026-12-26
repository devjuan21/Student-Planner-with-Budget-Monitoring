import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/constants/app_breakpoints.dart';
import 'package:student_planner/core/neumorphic/neumorphic_painter.dart';
import 'package:student_planner/core/neumorphic/neumorphic_paths.dart';
import 'package:student_planner/core/neumorphic/neumorphic_tokens.dart';

/// A folder-shaped Neumorphic container with an integrated curved upper tab.
///
/// The tab is part of the continuous container [Path], so both light and dark
/// shadows wrap naturally around the tab and body silhouette.
class NeumorphicFolderPanel extends StatelessWidget {
  const NeumorphicFolderPanel({
    super.key,
    required this.tabLabel,
    required this.child,
    this.tabIcon,
    this.tabPosition = FolderTabPosition.left,
    this.tabWidthRatio = 0.46,
    this.tabHeight = 36,
    this.trailing,
    this.contentPadding = const EdgeInsets.fromLTRB(20, 16, 20, 20),
  });

  final String tabLabel;
  final IconData? tabIcon;
  final FolderTabPosition tabPosition;
  final double tabWidthRatio;
  final double tabHeight;
  final Widget? trailing;
  final EdgeInsetsGeometry contentPadding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final neu = NeumorphicTheme.of(context);
    final textTheme = Theme.of(context).textTheme;

    final tabAlignment = switch (tabPosition) {
      FolderTabPosition.left => Alignment.centerLeft,
      FolderTabPosition.center => Alignment.center,
      FolderTabPosition.right => Alignment.centerRight,
    };

    return NeumorphicSurface(
      pathBuilder: (size) => NeumorphicPaths.folder(
        size: size,
        tabPosition: tabPosition,
        tabWidthRatio: tabWidthRatio,
        tabHeight: tabHeight,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: tabHeight + 4,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Align(
                alignment: tabAlignment,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (tabIcon != null) ...[
                      Icon(tabIcon, size: 16, color: neu.accentColor),
                      const SizedBox(width: AppSpacing.xs),
                    ],
                    Flexible(
                      child: Text(
                        tabLabel,
                        style: textTheme.labelLarge?.copyWith(
                          color: neu.accentColor,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: contentPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (trailing != null) ...[
                  Align(alignment: Alignment.centerRight, child: trailing),
                  const SizedBox(height: AppSpacing.xs),
                ],
                child,
              ],
            ),
          ),
        ],
      ),
    );
  }
}
