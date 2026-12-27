import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/utils/startup_perf_tracker.dart';

/// Japanese-stationery-inspired branded Kheyori splash and initialization screen.
///
/// Designed to render standalone on Frame 1 without requiring a throwaway outer
/// `MaterialApp` or `Scaffold`, while remaining compatible when wrapped inside
/// `MaterialApp` in widget tests.
class KheyoriSplashScreen extends StatefulWidget {
  const KheyoriSplashScreen({super.key, this.error, this.onRetry});

  final Object? error;
  final VoidCallback? onRetry;

  static const String tagline = 'Plan today. Bloom tomorrow.';
  static const String logoAssetPath = 'assets/splash/kheyori_mark_wordmark.png';

  // Brand splash palette tokens
  static const Color blushBackground = Color(0xFFF7E5EB);
  static const Color radialGlowCenter = Color(0xFFFDF6F9);
  static const Color secondaryWave = Color(0xFFF2DCE4);
  static const Color deeperWave = Color(0xFFEFCFD9);
  static const Color dustyRoseAccent = Color(0xFFD98FA8);
  static const Color mutedMauveAccent = Color(0xFFA85F7C);
  static const Color deepMauveText = Color(0xFF70485B);

  @override
  State<KheyoriSplashScreen> createState() => _KheyoriSplashScreenState();
}

class _KheyoriSplashScreenState extends State<KheyoriSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _logoScale;
  late final Animation<double> _taglineOpacity;
  late final Animation<Offset> _taglineSlide;
  late final Animation<double> _indicatorOpacity;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
    );

    _logoOpacity = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.0, 0.62, curve: Curves.easeOutCubic),
    );
    _logoScale = Tween<double>(begin: 0.955, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.68, curve: Curves.easeOutCubic),
      ),
    );
    _taglineOpacity = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.26, 0.86, curve: Curves.easeOutCubic),
    );
    _taglineSlide =
        Tween<Offset>(begin: const Offset(0, 0.14), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _entranceController,
            curve: const Interval(0.26, 0.86, curve: Curves.easeOutCubic),
          ),
        );
    _indicatorOpacity = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.45, 1.0, curve: Curves.easeOut),
    );

    _entranceController.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      StartupPerfTracker.markSplashVisible();
    });
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations && !_entranceController.isCompleted) {
      _entranceController.value = 1.0;
    }
    final dpr = MediaQuery.devicePixelRatioOf(context);

    return ColoredBox(
      color: KheyoriSplashScreen.blushBackground,
      child: DefaultTextStyle(
        style: const TextStyle(
          fontSize: 15,
          color: KheyoriSplashScreen.deepMauveText,
          decoration: TextDecoration.none,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  isComplex: true,
                  willChange: false,
                  painter: _KheyoriSplashBackdropPainter(),
                ),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final maxW = constraints.maxWidth;
                  final maxH = constraints.maxHeight;
                  final isLandscape = maxW > maxH;
                  final shortestSide = math.min(maxW, maxH);

                  final double logoWidth = isLandscape
                      ? (maxH * 0.50).clamp(130.0, 250.0)
                      : (maxW * 0.62).clamp(196.0, 320.0);
                  final int targetCacheWidth = (logoWidth * dpr).round().clamp(
                    128,
                    764,
                  );

                  final double taglineFontSize = (shortestSide * 0.041).clamp(
                    14.5,
                    17.5,
                  );
                  final double spacingBelowLogo = isLandscape ? 10.0 : 18.0;
                  final double spacingBelowTagline = isLandscape ? 18.0 : 30.0;

                  return Align(
                    alignment: isLandscape
                        ? Alignment.center
                        : const Alignment(0.0, -0.08),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 16,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FadeTransition(
                            opacity: _logoOpacity,
                            child: ScaleTransition(
                              scale: _logoScale,
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: logoWidth,
                                  maxHeight: isLandscape
                                      ? maxH * 0.52
                                      : maxH * 0.46,
                                ),
                                child: Image.asset(
                                  KheyoriSplashScreen.logoAssetPath,
                                  width: logoWidth,
                                  cacheWidth: targetCacheWidth,
                                  fit: BoxFit.contain,
                                  filterQuality: FilterQuality.medium,
                                  semanticLabel: 'Kheyori logo',
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: spacingBelowLogo),
                          FadeTransition(
                            opacity: _taglineOpacity,
                            child: SlideTransition(
                              position: _taglineSlide,
                              child: Text(
                                KheyoriSplashScreen.tagline,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: taglineFontSize,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: 0.85,
                                  height: 1.35,
                                  color: KheyoriSplashScreen.mutedMauveAccent,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: spacingBelowTagline),
                          if (widget.error != null)
                            _SplashErrorNotice(
                              error: widget.error!,
                              onRetry: widget.onRetry,
                            )
                          else
                            FadeTransition(
                              opacity: _indicatorOpacity,
                              child: RepaintBoundary(
                                child: _KheyoriSlimProgressBar(
                                  animate: !disableAnimations,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Minimal, refined dusty-rose gliding progress bar (no bulky circular spinner).
class _KheyoriSlimProgressBar extends StatefulWidget {
  const _KheyoriSlimProgressBar({required this.animate});

  final bool animate;

  @override
  State<_KheyoriSlimProgressBar> createState() =>
      _KheyoriSlimProgressBarState();
}

class _KheyoriSlimProgressBarState extends State<_KheyoriSlimProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    );
    if (widget.animate) {
      _controller.repeat(reverse: true);
    } else {
      _controller.value = 0.5;
    }
  }

  @override
  void didUpdateWidget(covariant _KheyoriSlimProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.animate && _controller.isAnimating) {
      _controller.stop();
      _controller.value = 0.5;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const double trackWidth = 84.0;
    const double barWidth = 34.0;
    const double height = 3.0;

    return Semantics(
      label: 'Loading planner data',
      child: SizedBox(
        width: trackWidth,
        height: height,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(height),
          child: ColoredBox(
            color: KheyoriSplashScreen.deeperWave,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                final t = Curves.easeInOutSine.transform(_controller.value);
                final dx = t * (trackWidth - barWidth);
                return Align(
                  alignment: Alignment.centerLeft,
                  child: Transform.translate(
                    offset: Offset(dx, 0),
                    child: child,
                  ),
                );
              },
              child: Container(
                width: barWidth,
                height: height,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(height),
                  gradient: const LinearGradient(
                    colors: [
                      KheyoriSplashScreen.dustyRoseAccent,
                      KheyoriSplashScreen.mutedMauveAccent,
                    ],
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

class _SplashErrorNotice extends StatelessWidget {
  const _SplashErrorNotice({required this.error, this.onRetry});

  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Unable to open local planner storage',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: KheyoriSplashScreen.deepMauveText,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$error',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: KheyoriSplashScreen.mutedMauveAccent,
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 14),
            Semantics(
              button: true,
              label: 'Retry',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onRetry,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: KheyoriSplashScreen.deeperWave,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Retry',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: KheyoriSplashScreen.deepMauveText,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Paints the Japanese-inspired blush-pink stationery backdrop:
/// - Soft radial illumination behind the central emblem area
/// - Gentle organic silk waves along the upper-left and lower-right edges
/// - Whisper-subtle notched sakura petal silhouettes confined strictly to the
///   outer corners so the center remains calm and uncluttered.
class _KheyoriSplashBackdropPainter extends CustomPainter {
  const _KheyoriSplashBackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final shortest = math.min(w, h);

    // 1. Base blush-pink paper fill
    final bgPaint = Paint()..color = KheyoriSplashScreen.blushBackground;
    canvas.drawRect(Offset.zero & size, bgPaint);

    // 2. Soft radial illumination behind the central logo composition
    final glowCenter = Offset(w * 0.5, h * 0.45);
    final glowRadius = shortest * 0.68;
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          KheyoriSplashScreen.radialGlowCenter,
          KheyoriSplashScreen.radialGlowCenter.withValues(alpha: 0.55),
          KheyoriSplashScreen.blushBackground.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.48, 1.0],
      ).createShader(Rect.fromCircle(center: glowCenter, radius: glowRadius));
    canvas.drawCircle(glowCenter, glowRadius, glowPaint);

    // 3. Upper-left subtle silk wave (#F2DCE4)
    final topWave = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.64, 0)
      ..cubicTo(w * 0.48, h * 0.06, w * 0.22, h * 0.11, 0, h * 0.19)
      ..close();
    canvas.drawPath(
      topWave,
      Paint()
        ..color = KheyoriSplashScreen.secondaryWave.withValues(alpha: 0.72),
    );

    // 4. Lower-right outer silk wave (#F2DCE4)
    final bottomOuterWave = Path()
      ..moveTo(w * 0.10, h)
      ..cubicTo(w * 0.44, h * 0.96, w * 0.74, h * 0.84, w, h * 0.66)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      bottomOuterWave,
      Paint()
        ..color = KheyoriSplashScreen.secondaryWave.withValues(alpha: 0.88),
    );

    // 5. Lower-right deeper blush wave (#EFCFD9) echoing Kheyori poster motif
    final bottomInnerWave = Path()
      ..moveTo(w * 0.36, h)
      ..cubicTo(w * 0.62, h * 0.97, w * 0.83, h * 0.88, w, h * 0.77)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      bottomInnerWave,
      Paint()..color = KheyoriSplashScreen.deeperWave.withValues(alpha: 0.85),
    );

    // 6. Delicate corner sakura petal silhouettes (strictly along outer margins)
    final petalScale = (shortest / 390.0).clamp(0.8, 1.35);
    _drawSakuraPetal(
      canvas,
      center: Offset(w * 0.14, h * 0.11),
      length: 16.0 * petalScale,
      angleRadians: -0.55,
      opacity: 0.20,
    );
    _drawSakuraPetal(
      canvas,
      center: Offset(w * 0.24, h * 0.07),
      length: 11.0 * petalScale,
      angleRadians: 0.35,
      opacity: 0.14,
    );
    _drawSakuraPetal(
      canvas,
      center: Offset(w * 0.86, h * 0.78),
      length: 17.0 * petalScale,
      angleRadians: -0.78,
      opacity: 0.22,
    );
    _drawSakuraPetal(
      canvas,
      center: Offset(w * 0.76, h * 0.87),
      length: 12.5 * petalScale,
      angleRadians: -0.25,
      opacity: 0.16,
    );
    _drawSakuraPetal(
      canvas,
      center: Offset(w * 0.90, h * 0.90),
      length: 11.0 * petalScale,
      angleRadians: 0.42,
      opacity: 0.15,
    );
  }

  /// Draws an authentic notched cherry-blossom petal silhouette centered at
  /// [center] with total [length] and rotation [angleRadians].
  void _drawSakuraPetal(
    Canvas canvas, {
    required Offset center,
    required double length,
    required double angleRadians,
    required double opacity,
  }) {
    final halfL = length * 0.5;
    final halfW = length * 0.33;

    final petal = Path()
      ..moveTo(0, halfL)
      ..cubicTo(
        -halfW * 0.95,
        halfL * 0.35,
        -halfW * 1.05,
        -halfL * 0.55,
        -halfW * 0.24,
        -halfL,
      )
      ..lineTo(0, -halfL * 0.80)
      ..lineTo(halfW * 0.24, -halfL)
      ..cubicTo(
        halfW * 1.05,
        -halfL * 0.55,
        halfW * 0.95,
        halfL * 0.35,
        0,
        halfL,
      )
      ..close();

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angleRadians);
    canvas.drawPath(
      petal,
      Paint()
        ..color = KheyoriSplashScreen.dustyRoseAccent.withValues(alpha: opacity)
        ..style = PaintingStyle.fill,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
