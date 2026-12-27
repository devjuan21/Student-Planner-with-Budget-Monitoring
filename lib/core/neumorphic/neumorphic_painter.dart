import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/neumorphic/neumorphic_paths.dart';
import 'package:student_planner/core/neumorphic/neumorphic_tokens.dart';

/// Paints a Neumorphic raised or recessed surface whose dual shadows follow
/// the exact custom [Path] silhouette without rectangular artifacts.
class NeumorphicPathPainter extends CustomPainter {
  const NeumorphicPathPainter({
    required this.pathBuilder,
    required this.theme,
    this.isRecessed = false,
    this.shadowIntensity = 1.0,
    this.fillColor,
  });

  final SilhouettePathBuilder pathBuilder;
  final NeumorphicTheme theme;
  final bool isRecessed;
  final double shadowIntensity;
  final Color? fillColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final path = pathBuilder(size);
    final sigma = NeumorphicTheme.blurRadiusToSigma(
      NeumorphicTheme.shadowBlurRadius * shadowIntensity,
    );

    if (isRecessed) {
      _paintRecessed(canvas, size, path, sigma);
    } else {
      _paintRaised(canvas, size, path, sigma);
    }
  }

  void _paintRaised(Canvas canvas, Size size, Path path, double sigma) {
    final lightOffset = NeumorphicTheme.lightShadowOffset * shadowIntensity;
    final darkOffset = NeumorphicTheme.darkShadowOffset * shadowIntensity;

    // 1. Light top-left shadow following exact custom silhouette
    final lightPaint = Paint()
      ..color = theme.lightShadow
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma);
    canvas.save();
    canvas.translate(lightOffset.dx, lightOffset.dy);
    canvas.drawPath(path, lightPaint);
    canvas.restore();

    // 2. Dark bottom-right shadow following exact custom silhouette
    final darkPaint = Paint()
      ..color = theme.darkShadow
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma);
    canvas.save();
    canvas.translate(darkOffset.dx, darkOffset.dy);
    canvas.drawPath(path, darkPaint);
    canvas.restore();

    // 3. Soft tonal fill across the silhouette
    final rect = Offset.zero & size;
    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[
          fillColor ?? theme.surfaceColor,
          fillColor ?? theme.baseColor,
        ],
      ).createShader(rect);
    canvas.drawPath(path, fillPaint);

    // 4. Subtle rim highlight along silhouette edge
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = theme.borderHighlight;
    canvas.drawPath(path, rimPaint);
  }

  void _paintRecessed(Canvas canvas, Size size, Path path, double sigma) {
    final lightOffset = NeumorphicTheme.lightShadowOffset * shadowIntensity;
    final darkOffset = NeumorphicTheme.darkShadowOffset * shadowIntensity;

    canvas.save();
    canvas.clipPath(path);

    // 1. Recessed interior fill
    final fillPaint = Paint()..color = fillColor ?? theme.recessedColor;
    canvas.drawPath(path, fillPaint);

    // 2. Tight even-odd hollow ring around the clipped shape to cast soft
    //    inner shadows without expensive SkPathOps Path.combine tessellation
    //    or oversized 9x offscreen blur buffers.
    final inflateMargin = sigma * 3.0 + 12.0;
    final outerBounds = (Offset.zero & size).inflate(inflateMargin);
    final inversePath = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(outerBounds)
      ..addPath(path, Offset.zero);

    // Dark inner shadow from top-left edge
    final darkInnerPaint = Paint()
      ..color = theme.darkShadow
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma * 0.85);
    canvas.save();
    canvas.translate(darkOffset.dx, darkOffset.dy);
    canvas.drawPath(inversePath, darkInnerPaint);
    canvas.restore();

    // Light inner highlight from bottom-right edge
    final lightInnerPaint = Paint()
      ..color = theme.lightShadow
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma * 0.85);
    canvas.save();
    canvas.translate(lightOffset.dx, lightOffset.dy);
    canvas.drawPath(inversePath, lightInnerPaint);
    canvas.restore();

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant NeumorphicPathPainter oldDelegate) {
    return oldDelegate.theme != theme ||
        oldDelegate.isRecessed != isRecessed ||
        oldDelegate.shadowIntensity != shadowIntensity ||
        oldDelegate.fillColor != fillColor;
  }
}

/// Base surface widget that paints a custom [SilhouettePathBuilder] with
/// silhouette-matched Neumorphic shadows without clipping outer shadows.
class NeumorphicSurface extends StatelessWidget {
  const NeumorphicSurface({
    super.key,
    required this.pathBuilder,
    required this.child,
    this.isRecessed = false,
    this.shadowIntensity = 1.0,
    this.fillColor,
    this.padding = EdgeInsets.zero,
  });

  final SilhouettePathBuilder pathBuilder;
  final Widget child;
  final bool isRecessed;
  final double shadowIntensity;
  final Color? fillColor;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final neu = NeumorphicTheme.of(context);

    return RepaintBoundary(
      child: CustomPaint(
        isComplex: true,
        painter: NeumorphicPathPainter(
          pathBuilder: pathBuilder,
          theme: neu,
          isRecessed: isRecessed,
          shadowIntensity: shadowIntensity,
          fillColor: fillColor,
        ),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
