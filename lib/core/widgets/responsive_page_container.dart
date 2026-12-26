import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/constants/app_breakpoints.dart';

/// Constrains page content to a readable width and applies adaptive gutters.
class ResponsivePageContainer extends StatelessWidget {
  const ResponsivePageContainer({
    super.key,
    required this.child,
    this.maxWidth = AppBreakpoints.maxContentWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPadding = AppSpacing.horizontalGutter(screenWidth);

    return SafeArea(
      top: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: AppSpacing.md,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Scrollable responsive page container that places adaptive gutters *inside*
/// the [ListView] so Neumorphic outer shadows are never clipped at edges.
class ResponsiveScrollPage extends StatelessWidget {
  const ResponsiveScrollPage({
    super.key,
    required this.children,
    this.maxWidth = AppBreakpoints.maxContentWidth,
  });

  final List<Widget> children;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPadding = AppSpacing.horizontalGutter(screenWidth);
    final bottomClearance = AppBreakpoints.isCompact(screenWidth)
        ? 118.0
        : AppSpacing.xl;

    return SafeArea(
      top: false,
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              AppSpacing.sm,
              horizontalPadding,
              bottomClearance,
            ),
            children: children,
          ),
        ),
      ),
    );
  }
}
