/// Responsive layout breakpoints aligned with Material 3 window size classes.
abstract final class AppBreakpoints {
  /// Compact window width threshold (phones in portrait).
  static const double compactMax = 600;

  /// Medium window width threshold (tablets in portrait, phones in landscape).
  static const double mediumMax = 840;

  /// Maximum readable content width on expanded viewports.
  static const double maxContentWidth = 840;

  static bool isCompact(double width) => width < compactMax;
  static bool isMedium(double width) =>
      width >= compactMax && width < mediumMax;
  static bool isExpanded(double width) => width >= mediumMax;
}

/// Consistent 4/8dp spacing scale used across layouts and components.
abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;

  static double horizontalGutter(double width) {
    if (AppBreakpoints.isExpanded(width)) return xl;
    if (AppBreakpoints.isMedium(width)) return lg;
    return md;
  }
}
