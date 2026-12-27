import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/constants/app_breakpoints.dart';
import 'package:student_planner/core/neumorphic/neumorphic_paths.dart';
import 'package:student_planner/core/neumorphic/neumorphic_tokens.dart';

/// Two vertically connected, oppositely oriented folder containers rendered as
/// one continuous Neumorphic composition.
///
/// - **Top folder (inverted)**: main upright content on top, integrated folder
///   tab along its bottom-left edge.
/// - **Bottom folder (normal)**: integrated folder tab along its top-right
///   edge, main upright content below.
///
/// Both folders interlock flush along a shared S-curve seam with zero gap and
/// unified outer Neumorphic dual shadows.
class NeumorphicConnectedFolders extends StatelessWidget {
  const NeumorphicConnectedFolders({
    super.key,
    required this.topTabLabel,
    required this.topChild,
    required this.bottomTabLabel,
    required this.bottomChild,
    this.topTabIcon,
    this.bottomTabIcon,
    this.tabHeight = 40,
    this.cornerRadius = 24,
  });

  final String topTabLabel;
  final IconData? topTabIcon;
  final Widget topChild;
  final String bottomTabLabel;
  final IconData? bottomTabIcon;
  final Widget bottomChild;
  final double tabHeight;
  final double cornerRadius;

  @override
  Widget build(BuildContext context) {
    final neu = NeumorphicTheme.of(context);
    final textTheme = Theme.of(context).textTheme;

    return _ConnectedFoldersSurface(
      theme: neu,
      tabHeight: tabHeight,
      cornerRadius: cornerRadius,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. Top inverted folder upright content area
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
            child: topChild,
          ),
          // 2. Shared interlocking tab band (top folder's bottom-left tab +
          //    bottom folder's top-right tab)
          SizedBox(
            height: tabHeight,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: _FolderTabLabel(
                          label: topTabLabel,
                          icon: topTabIcon,
                          accentColor: neu.accentColor,
                          textTheme: textTheme,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 12),
                        child: _FolderTabLabel(
                          label: bottomTabLabel,
                          icon: bottomTabIcon,
                          accentColor: neu.accentColor,
                          textTheme: textTheme,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // 3. Bottom normal folder upright content area
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: bottomChild,
          ),
        ],
      ),
    );
  }
}

class _FolderTabLabel extends StatelessWidget {
  const _FolderTabLabel({
    required this.label,
    required this.accentColor,
    required this.textTheme,
    this.icon,
  });

  final String label;
  final IconData? icon;
  final Color accentColor;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 16, color: accentColor),
          const SizedBox(width: AppSpacing.xs),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelLarge?.copyWith(
              color: accentColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _ConnectedFoldersSurface extends SingleChildRenderObjectWidget {
  const _ConnectedFoldersSurface({
    required this.theme,
    required this.tabHeight,
    required this.cornerRadius,
    required super.child,
  });

  final NeumorphicTheme theme;
  final double tabHeight;
  final double cornerRadius;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _RenderConnectedFoldersSurface(theme, tabHeight, cornerRadius);
  }

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderConnectedFoldersSurface renderObject,
  ) {
    renderObject
      ..theme = theme
      ..tabHeight = tabHeight
      ..cornerRadius = cornerRadius;
  }
}

class _RenderConnectedFoldersSurface extends RenderProxyBox {
  _RenderConnectedFoldersSurface(
    this._theme,
    this._tabHeight,
    this._cornerRadius,
  );

  @override
  bool get isRepaintBoundary => true;

  NeumorphicTheme _theme;
  NeumorphicTheme get theme => _theme;
  set theme(NeumorphicTheme value) {
    if (_theme == value) return;
    _theme = value;
    markNeedsPaint();
  }

  double _tabHeight;
  double get tabHeight => _tabHeight;
  set tabHeight(double value) {
    if (_tabHeight == value) return;
    _tabHeight = value;
    markNeedsPaint();
  }

  double _cornerRadius;
  double get cornerRadius => _cornerRadius;
  set cornerRadius(double value) {
    if (_cornerRadius == value) return;
    _cornerRadius = value;
    markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (size.isEmpty) {
      super.paint(context, offset);
      return;
    }

    // Measure the exact laid-out height of the top content section so the
    // interlocking S-curve aligns precisely with the shared tab band.
    var seamTop = (size.height - tabHeight) / 2;
    if (child is RenderFlex) {
      final first = (child! as RenderFlex).firstChild;
      if (first != null) {
        seamTop = first.size.height;
      }
    }

    final canvas = context.canvas;
    canvas.save();
    canvas.translate(offset.dx, offset.dy);

    final outerPath = NeumorphicPaths.roundedRect(
      size: size,
      radius: cornerRadius,
    );
    final topFolderPath = NeumorphicPaths.invertedTopFolder(
      size: size,
      seamTop: seamTop,
      tabHeight: tabHeight,
      cornerRadius: cornerRadius,
    );
    final bottomFolderPath = NeumorphicPaths.connectedBottomFolder(
      size: size,
      seamTop: seamTop,
      tabHeight: tabHeight,
      cornerRadius: cornerRadius,
    );
    final seamPath = NeumorphicPaths.interlockingSeam(
      width: size.width,
      seamTop: seamTop,
      tabHeight: tabHeight,
    );

    final sigma = NeumorphicTheme.blurRadiusToSigma(
      NeumorphicTheme.shadowBlurRadius,
    );

    // 1. Unified outer Neumorphic dual shadows (no harsh gap shadow in middle)
    final lightShadowPaint = Paint()
      ..color = theme.lightShadow
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma);
    canvas.save();
    canvas.translate(
      NeumorphicTheme.lightShadowOffset.dx,
      NeumorphicTheme.lightShadowOffset.dy,
    );
    canvas.drawPath(outerPath, lightShadowPaint);
    canvas.restore();

    final darkShadowPaint = Paint()
      ..color = theme.darkShadow
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma);
    canvas.save();
    canvas.translate(
      NeumorphicTheme.darkShadowOffset.dx,
      NeumorphicTheme.darkShadowOffset.dy,
    );
    canvas.drawPath(outerPath, darkShadowPaint);
    canvas.restore();

    // 2. Top inverted folder tonal fill
    final topFill = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[theme.surfaceColor, theme.baseColor],
      ).createShader(Rect.fromLTWH(0, 0, size.width, seamTop + tabHeight));
    canvas.drawPath(topFolderPath, topFill);

    // 3. Bottom normal folder subtly differentiated tonal fill so both
    //    interlocking silhouettes read clearly while feeling physically joined
    final bottomTint = Color.lerp(
      theme.surfaceColor,
      theme.recessedColor,
      0.36,
    )!;
    final bottomFill = Paint()
      ..shader =
          LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[bottomTint, theme.surfaceColor],
          ).createShader(
            Rect.fromLTWH(0, seamTop, size.width, size.height - seamTop),
          );
    canvas.drawPath(bottomFolderPath, bottomFill);

    // 4. Tactile Neumorphic bevel along the shared interlocking S-curve seam
    canvas.save();
    canvas.clipPath(outerPath);
    final seamDarkPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = theme.darkShadow.withValues(alpha: 0.55);
    canvas.save();
    canvas.translate(0, -0.7);
    canvas.drawPath(seamPath, seamDarkPaint);
    canvas.restore();

    final seamLightPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = theme.lightShadow.withValues(alpha: 0.85);
    canvas.save();
    canvas.translate(0, 0.8);
    canvas.drawPath(seamPath, seamLightPaint);
    canvas.restore();
    canvas.restore();

    // 5. Crisp subtle rim highlight around the unified outer silhouette
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = theme.borderHighlight;
    canvas.drawPath(outerPath, rimPaint);

    canvas.restore();

    // 6. Paint upright child widgets cleanly above the sculpted surfaces
    super.paint(context, offset);
  }
}
