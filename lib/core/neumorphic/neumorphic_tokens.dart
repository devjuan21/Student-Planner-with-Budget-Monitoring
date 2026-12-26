import 'package:material_ui/material_ui.dart';

/// Centralized dimensions, radii, padding, and shadow intensities for all
/// Neumorphic containers and controls.
abstract final class NeumorphicSizes {
  // Circular action button diameters
  static const double circleActionSm = 48;
  static const double circleActionMd = 52;
  static const double circleActionLg = 56;

  // Icon sizes
  static const double iconSm = 18;
  static const double iconMd = 22;
  static const double iconLg = 24;

  // Unified corner radius scale
  static const double panelRadius = 24;
  static const double secondaryRadius = 18;
  static const double searchRadius = 26;
  static const double trackRadius = 28;
  static const double pillRadius = 24;

  // Unified internal padding
  static const EdgeInsets panelPadding = EdgeInsets.all(20);
  static const EdgeInsets secondaryPadding = EdgeInsets.symmetric(
    horizontal: 16,
    vertical: 14,
  );
  static const EdgeInsets fieldPadding = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 2,
  );

  // Unified shadow intensity tiers
  static const double panelShadowIntensity = 0.92;
  static const double secondaryShadowIntensity = 0.78;
  static const double controlShadowIntensity = 0.75;
}

/// Shared Neumorphic Soft UI tokens supporting blush-pink light and deep-plum
/// dark themes.
///
/// Preserves the dual-shadow language:
/// - Light shadow: Offset(-4, -4), blur 12
/// - Dark shadow:  Offset(4, 4), blur 12
@immutable
class NeumorphicTheme extends ThemeExtension<NeumorphicTheme> {
  const NeumorphicTheme({
    required this.baseColor,
    required this.surfaceColor,
    required this.recessedColor,
    required this.lightShadow,
    required this.darkShadow,
    required this.accentColor,
    required this.accentSoftColor,
    required this.borderHighlight,
  });

  /// Standard Neumorphic light shadow offset.
  static const Offset lightShadowOffset = Offset(-4, -4);

  /// Standard Neumorphic dark shadow offset.
  static const Offset darkShadowOffset = Offset(4, 4);

  /// Standard Neumorphic shadow blur radius.
  static const double shadowBlurRadius = 12;

  /// Converts a Flutter blur radius into the Gaussian sigma used by [MaskFilter].
  static double blurRadiusToSigma(double radius) =>
      radius > 0 ? radius * 0.57735 + 0.5 : 0;

  final Color baseColor;
  final Color surfaceColor;
  final Color recessedColor;
  final Color lightShadow;
  final Color darkShadow;
  final Color accentColor;
  final Color accentSoftColor;
  final Color borderHighlight;

  /// Soft blush-pink Neumorphic light palette.
  static const NeumorphicTheme light = NeumorphicTheme(
    baseColor: Color(0xFFF7E5EB),
    surfaceColor: Color(0xFFF2DCE4),
    recessedColor: Color(0xFFEFCFD9),
    lightShadow: Color(0xFFFFF8FA),
    darkShadow: Color(0xFFD9B6C4),
    accentColor: Color(0xFFB96F8C),
    accentSoftColor: Color(0xFFEFCFD9),
    borderHighlight: Color(0xA6FFF8FA),
  );

  /// Complementary deep-plum and dark dusty-rose Neumorphic dark palette.
  static const NeumorphicTheme dark = NeumorphicTheme(
    baseColor: Color(0xFF23171F),
    surfaceColor: Color(0xFF2C1D27),
    recessedColor: Color(0xFF1B1118),
    lightShadow: Color(0xFF3A2734),
    darkShadow: Color(0xFF130B10),
    accentColor: Color(0xFFE096B1),
    accentSoftColor: Color(0xFF3D2634),
    borderHighlight: Color(0x28FFEBF2),
  );

  /// Standard raised [BoxShadow] pair for circular, oval, or rectangular shapes.
  List<BoxShadow> raisedShadows({double intensity = 1.0}) {
    return <BoxShadow>[
      BoxShadow(
        color: lightShadow,
        offset: lightShadowOffset * intensity,
        blurRadius: shadowBlurRadius * intensity,
      ),
      BoxShadow(
        color: darkShadow,
        offset: darkShadowOffset * intensity,
        blurRadius: shadowBlurRadius * intensity,
      ),
    ];
  }

  static NeumorphicTheme of(BuildContext context) {
    final extension = Theme.of(context).extension<NeumorphicTheme>();
    if (extension != null) return extension;
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }

  @override
  NeumorphicTheme copyWith({
    Color? baseColor,
    Color? surfaceColor,
    Color? recessedColor,
    Color? lightShadow,
    Color? darkShadow,
    Color? accentColor,
    Color? accentSoftColor,
    Color? borderHighlight,
  }) {
    return NeumorphicTheme(
      baseColor: baseColor ?? this.baseColor,
      surfaceColor: surfaceColor ?? this.surfaceColor,
      recessedColor: recessedColor ?? this.recessedColor,
      lightShadow: lightShadow ?? this.lightShadow,
      darkShadow: darkShadow ?? this.darkShadow,
      accentColor: accentColor ?? this.accentColor,
      accentSoftColor: accentSoftColor ?? this.accentSoftColor,
      borderHighlight: borderHighlight ?? this.borderHighlight,
    );
  }

  @override
  NeumorphicTheme lerp(ThemeExtension<NeumorphicTheme>? other, double t) {
    if (other is! NeumorphicTheme) return this;
    return NeumorphicTheme(
      baseColor: Color.lerp(baseColor, other.baseColor, t)!,
      surfaceColor: Color.lerp(surfaceColor, other.surfaceColor, t)!,
      recessedColor: Color.lerp(recessedColor, other.recessedColor, t)!,
      lightShadow: Color.lerp(lightShadow, other.lightShadow, t)!,
      darkShadow: Color.lerp(darkShadow, other.darkShadow, t)!,
      accentColor: Color.lerp(accentColor, other.accentColor, t)!,
      accentSoftColor: Color.lerp(accentSoftColor, other.accentSoftColor, t)!,
      borderHighlight: Color.lerp(borderHighlight, other.borderHighlight, t)!,
    );
  }
}
