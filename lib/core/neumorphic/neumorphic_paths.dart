import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Placement of the integrated tab along the top edge of a folder container.
enum FolderTabPosition { left, center, right }

/// Curated asymmetrical corner radius presets for organic Soft UI containers.
enum OrganicRadiusPreset {
  /// Generous top-left and bottom-right curves for editorial panels.
  editorial,

  /// Soft pebble-like balance with gentler opposite corners.
  pebble,

  /// Sweeping top-right and bottom-left emphasis.
  swoop,

  /// Leaf-inspired silhouette with strong diagonal contrast.
  leaf,
}

/// Callback signature that produces a closed [Path] for a given [Size].
typedef SilhouettePathBuilder = Path Function(Size size);

/// Reusable [CustomClipper] driven by a [SilhouettePathBuilder].
class SilhouetteClipper extends CustomClipper<Path> {
  const SilhouetteClipper(this.pathBuilder);

  final SilhouettePathBuilder pathBuilder;

  @override
  Path getClip(Size size) => pathBuilder(size);

  @override
  bool shouldReclip(covariant SilhouetteClipper oldClipper) =>
      oldClipper.pathBuilder != pathBuilder;
}

/// Collection of mathematically smooth custom [Path] builders for Neumorphic
/// containers. Every silhouette is a single continuous closed path so shadows
/// follow the exact outer or inner contour.
abstract final class NeumorphicPaths {
  /// Builds a unified folder silhouette where the upper tab sweeps smoothly
  /// into the main body via cubic Bezier transitions.
  static Path folder({
    required Size size,
    required FolderTabPosition tabPosition,
    double tabWidthRatio = 0.44,
    double tabHeight = 34,
    double cornerRadius = 24,
  }) {
    final w = size.width;
    final h = size.height;
    final r = math.min(cornerRadius, math.min(w, h - tabHeight) / 3);
    final tabH = math.min(tabHeight, h * 0.35);
    final tabW = (w * tabWidthRatio).clamp(112.0, math.max(112.0, w - r * 2.4));
    const slope = 22.0;

    final path = Path();

    switch (tabPosition) {
      case FolderTabPosition.left:
        final tabEnd = math.min(tabW, w - r - slope);
        path.moveTo(0, r);
        // Top-left corner of the tab
        path.quadraticBezierTo(0, 0, r, 0);
        // Tab top edge
        path.lineTo(tabEnd - r * 0.6, 0);
        // Smooth S-curve descending from tab into main body top edge
        path.cubicTo(
          tabEnd + slope * 0.25,
          0,
          tabEnd + slope * 0.25,
          tabH,
          tabEnd + slope,
          tabH,
        );
        // Main body top-right edge
        path.lineTo(w - r, tabH);
        path.quadraticBezierTo(w, tabH, w, tabH + r);
        // Right edge & bottom-right corner
        path.lineTo(w, h - r);
        path.quadraticBezierTo(w, h, w - r, h);
        // Bottom edge & bottom-left corner
        path.lineTo(r, h);
        path.quadraticBezierTo(0, h, 0, h - r);
        path.close();

      case FolderTabPosition.right:
        final tabStart = math.max(w - tabW, r + slope);
        path.moveTo(0, tabH + r);
        // Top-left corner of main body
        path.quadraticBezierTo(0, tabH, r, tabH);
        // Main body top edge leading to tab
        path.lineTo(tabStart - slope, tabH);
        // Smooth S-curve ascending into right-aligned tab
        path.cubicTo(
          tabStart - slope * 0.25,
          tabH,
          tabStart - slope * 0.25,
          0,
          tabStart + r * 0.6,
          0,
        );
        // Tab top edge & top-right corner
        path.lineTo(w - r, 0);
        path.quadraticBezierTo(w, 0, w, r);
        // Right edge & bottom-right corner
        path.lineTo(w, h - r);
        path.quadraticBezierTo(w, h, w - r, h);
        // Bottom edge & bottom-left corner
        path.lineTo(r, h);
        path.quadraticBezierTo(0, h, 0, h - r);
        path.close();

      case FolderTabPosition.center:
        final tabStart = ((w - tabW) / 2).clamp(r + slope, w - r - slope);
        final tabEnd = (tabStart + tabW).clamp(tabStart + 40, w - r - slope);
        path.moveTo(0, tabH + r);
        path.quadraticBezierTo(0, tabH, r, tabH);
        path.lineTo(tabStart - slope, tabH);
        path.cubicTo(
          tabStart - slope * 0.25,
          tabH,
          tabStart - slope * 0.25,
          0,
          tabStart + r * 0.5,
          0,
        );
        path.lineTo(tabEnd - r * 0.5, 0);
        path.cubicTo(
          tabEnd + slope * 0.25,
          0,
          tabEnd + slope * 0.25,
          tabH,
          tabEnd + slope,
          tabH,
        );
        path.lineTo(w - r, tabH);
        path.quadraticBezierTo(w, tabH, w, tabH + r);
        path.lineTo(w, h - r);
        path.quadraticBezierTo(w, h, w - r, h);
        path.lineTo(r, h);
        path.quadraticBezierTo(0, h, 0, h - r);
        path.close();
    }

    return path;
  }

  /// Returns an asymmetric [BorderRadius] for an [OrganicRadiusPreset].
  static BorderRadius organicBorderRadius(OrganicRadiusPreset preset) {
    return switch (preset) {
      OrganicRadiusPreset.editorial => const BorderRadius.only(
        topLeft: Radius.circular(32),
        topRight: Radius.circular(14),
        bottomRight: Radius.circular(32),
        bottomLeft: Radius.circular(16),
      ),
      OrganicRadiusPreset.pebble => const BorderRadius.only(
        topLeft: Radius.circular(28),
        topRight: Radius.circular(20),
        bottomRight: Radius.circular(34),
        bottomLeft: Radius.circular(22),
      ),
      OrganicRadiusPreset.swoop => const BorderRadius.only(
        topLeft: Radius.circular(14),
        topRight: Radius.circular(36),
        bottomRight: Radius.circular(16),
        bottomLeft: Radius.circular(32),
      ),
      OrganicRadiusPreset.leaf => const BorderRadius.only(
        topLeft: Radius.circular(38),
        topRight: Radius.circular(12),
        bottomRight: Radius.circular(38),
        bottomLeft: Radius.circular(12),
      ),
    };
  }

  /// Builds an organic asymmetrically rounded [Path].
  static Path organic({
    required Size size,
    required OrganicRadiusPreset preset,
  }) {
    final radius = organicBorderRadius(preset);
    return Path()..addRRect(radius.toRRect(Offset.zero & size));
  }

  /// Builds an arch-topped container where the upper edge rises smoothly
  /// into a gentle architectural curve.
  static Path arch({
    required Size size,
    double archHeight = 28,
    double bottomRadius = 24,
  }) {
    final w = size.width;
    final h = size.height;
    final archH = math.min(archHeight, h * 0.28);
    final br = math.min(bottomRadius, math.min(w, h - archH) / 3);
    final sideStartY = archH;

    return Path()
      ..moveTo(0, sideStartY)
      ..cubicTo(w * 0.16, -archH * 0.12, w * 0.84, -archH * 0.12, w, sideStartY)
      ..lineTo(w, h - br)
      ..quadraticBezierTo(w, h, w - br, h)
      ..lineTo(br, h)
      ..quadraticBezierTo(0, h, 0, h - br)
      ..close();
  }

  /// Builds a sculpted geometric panel with a true G1-continuous concentric
  /// circular pocket at the top-right corner, designed to cradle a circular
  /// button of diameter [actionSize] positioned at `(top: 0, right: 0)`.
  ///
  /// The concave pocket arc shares the exact center `(w - actionSize/2,
  /// actionSize/2)` with the circular button, maintaining a uniform [gap]
  /// along the entire curved transition into the top and right edges.
  static Path cornerPocket({
    required Size size,
    double actionSize = 52,
    double gap = 8,
    double filletRadius = 16,
    double cornerRadius = 24,
  }) {
    final w = size.width;
    final h = size.height;
    final r = math.min(cornerRadius, math.min(w, h) / 3);
    final btnR = actionSize / 2;
    final pocketR = btnR + gap;
    final filletR = math.min(filletRadius, btnR - 2);

    final cx = w - btnR;
    final cy = btnR;

    final dist = pocketR + filletR;
    final dy = cy - filletR;
    final dx = math.sqrt(math.max(0, dist * dist - dy * dy));
    final t = filletR / dist;

    // Top fillet: tangent to y = 0 at (fx, 0), meets pocket arc at P1.
    final fx = cx - dx;
    final p1x = fx + t * dx;
    final p1y = filletR + t * dy;

    // Right fillet: symmetric mirror, meets pocket arc at P2 and x = w at (w, fy).
    final fy = cy + dx;
    final p2x = (w - filletR) - t * dy;
    final p2y = fy - t * dx;

    return Path()
      ..moveTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..lineTo(fx, 0)
      ..arcToPoint(
        Offset(p1x, p1y),
        radius: Radius.circular(filletR),
        clockwise: true,
      )
      ..arcToPoint(
        Offset(p2x, p2y),
        radius: Radius.circular(pocketR),
        clockwise: false,
      )
      ..arcToPoint(
        Offset(w, fy),
        radius: Radius.circular(filletR),
        clockwise: true,
      )
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..close();
  }

  /// Builds a sculpted geometric panel with a subtle curved cutout/shoulder
  /// at the top-right corner, suitable for primary overview sections.
  static Path sculptedShoulder({
    required Size size,
    double cornerRadius = 28,
    double notchWidth = 68,
    double notchDepth = 44,
  }) {
    final w = size.width;
    final h = size.height;
    final r = math.min(cornerRadius, math.min(w, h) / 3);
    final nw = math.min(notchWidth, w * 0.34);
    final nd = math.min(notchDepth, h * 0.35);

    return Path()
      ..moveTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..lineTo(w - nw - 18, 0)
      // Smooth concave shoulder curving inward to make room for an inset badge/action
      ..cubicTo(w - nw + 6, 0, w - nw + 2, nd, w - nw + 28, nd)
      ..lineTo(w - r * 0.65, nd)
      ..quadraticBezierTo(w, nd, w, nd + r * 0.65)
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..close();
  }

  /// Builds the shared S-curve seam path connecting an inverted top folder
  /// (bottom-left tab) to a normal bottom folder (top-right tab).
  static Path interlockingSeam({
    required double width,
    required double seamTop,
    required double tabHeight,
    double splitRatio = 0.5,
    double slope = 28,
  }) {
    final seamBottom = seamTop + tabHeight;
    final splitX = (width * splitRatio)
        .clamp(slope + 24.0, math.max(slope + 24.0, width - slope - 24.0))
        .toDouble();
    final leftKnee = splitX - slope / 2;
    final rightKnee = splitX + slope / 2;

    return Path()
      ..moveTo(0, seamBottom)
      ..lineTo(leftKnee, seamBottom)
      ..cubicTo(splitX, seamBottom, splitX, seamTop, rightKnee, seamTop)
      ..lineTo(width, seamTop);
  }

  /// Builds the top inverted folder silhouette whose tab sits on the bottom-left
  /// edge and meets [connectedBottomFolder] along the exact shared S-curve seam.
  static Path invertedTopFolder({
    required Size size,
    required double seamTop,
    required double tabHeight,
    double splitRatio = 0.5,
    double slope = 28,
    double cornerRadius = 24,
  }) {
    final w = size.width;
    final r = math.min(cornerRadius, math.min(w, seamTop) / 2);
    final seamBottom = seamTop + tabHeight;
    final splitX = (w * splitRatio)
        .clamp(slope + 24.0, math.max(slope + 24.0, w - slope - 24.0))
        .toDouble();
    final leftKnee = splitX - slope / 2;
    final rightKnee = splitX + slope / 2;

    return Path()
      ..moveTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..lineTo(w - r, 0)
      ..quadraticBezierTo(w, 0, w, r)
      ..lineTo(w, seamTop)
      ..lineTo(rightKnee, seamTop)
      ..cubicTo(splitX, seamTop, splitX, seamBottom, leftKnee, seamBottom)
      ..lineTo(0, seamBottom)
      ..close();
  }

  /// Builds the bottom normal folder silhouette whose tab sits on the top-right
  /// edge and interlocks flush with [invertedTopFolder] along the shared seam.
  static Path connectedBottomFolder({
    required Size size,
    required double seamTop,
    required double tabHeight,
    double splitRatio = 0.5,
    double slope = 28,
    double cornerRadius = 24,
  }) {
    final w = size.width;
    final h = size.height;
    final seamBottom = seamTop + tabHeight;
    final r = math.min(cornerRadius, math.min(w, h - seamBottom) / 2);
    final splitX = (w * splitRatio)
        .clamp(slope + 24.0, math.max(slope + 24.0, w - slope - 24.0))
        .toDouble();
    final leftKnee = splitX - slope / 2;
    final rightKnee = splitX + slope / 2;

    return Path()
      ..moveTo(0, seamBottom)
      ..lineTo(leftKnee, seamBottom)
      ..cubicTo(splitX, seamBottom, splitX, seamTop, rightKnee, seamTop)
      ..lineTo(w, seamTop)
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..close();
  }

  /// Builds a rounded rectangle or pill [Path].
  static Path roundedRect({required Size size, required double radius}) {
    final clamped = math.min(radius, math.min(size.width, size.height) / 2);
    return Path()..addRRect(
      RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(clamped)),
    );
  }

  /// Builds a floating sculpted dock silhouette whose upper edge rises into a
  /// smooth organic crest centered over [activeCenterX].
  static Path floatingDock({
    required Size size,
    required double activeCenterX,
    double crestHeight = 12,
    double crestHalfWidth = 40,
    double cornerRadius = 28,
  }) {
    final w = size.width;
    final h = size.height;
    final baseTop = crestHeight;
    final r = math.min(cornerRadius, (h - baseTop) / 2);

    final minCx = r + crestHalfWidth * 0.52;
    final maxCx = w - r - crestHalfWidth * 0.52;
    final cx = activeCenterX.clamp(minCx, math.max(minCx, maxCx)).toDouble();

    final leftStart = math.max(r, cx - crestHalfWidth);
    final rightEnd = math.min(w - r, cx + crestHalfWidth);
    final leftSpan = cx - leftStart;
    final rightSpan = rightEnd - cx;

    return Path()
      ..moveTo(0, baseTop + r)
      ..quadraticBezierTo(0, baseTop, r, baseTop)
      ..lineTo(leftStart, baseTop)
      ..cubicTo(
        leftStart + leftSpan * 0.45,
        baseTop,
        cx - leftSpan * 0.42,
        0,
        cx,
        0,
      )
      ..cubicTo(
        cx + rightSpan * 0.42,
        0,
        rightEnd - rightSpan * 0.45,
        baseTop,
        rightEnd,
        baseTop,
      )
      ..lineTo(w - r, baseTop)
      ..quadraticBezierTo(w, baseTop, w, baseTop + r)
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..close();
  }
}
