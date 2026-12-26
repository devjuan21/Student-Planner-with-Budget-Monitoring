import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/neumorphic/neumorphic_tokens.dart';

/// Centralized Material Design 3 color schemes harmonized with the blush-pink
/// light and deep-plum dark Neumorphic Soft UI palettes.
abstract final class AppColorScheme {
  static const Color _seedColor = Color(0xFFD98FA8);

  static final ColorScheme light =
      ColorScheme.fromSeed(
        seedColor: _seedColor,
        brightness: Brightness.light,
      ).copyWith(
        surface: NeumorphicTheme.light.baseColor,
        surfaceContainer: NeumorphicTheme.light.surfaceColor,
        surfaceContainerLow: NeumorphicTheme.light.baseColor,
        surfaceContainerHigh: NeumorphicTheme.light.recessedColor,
        onSurface: const Color(0xFF70485B),
        onSurfaceVariant: const Color(0xFF8C6B79),
        primary: NeumorphicTheme.light.accentColor,
        onPrimary: const Color(0xFFFFF8FA),
        primaryContainer: const Color(0xFFEFCFD9),
        onPrimaryContainer: const Color(0xFF70485B),
        secondary: const Color(0xFFD98FA8),
        onSecondary: const Color(0xFFFFF8FA),
        secondaryContainer: NeumorphicTheme.light.accentSoftColor,
        onSecondaryContainer: const Color(0xFF70485B),
        outline: const Color(0xFFC8A6B5),
        outlineVariant: const Color(0xFFE2C7D2),
      );

  static final ColorScheme dark =
      ColorScheme.fromSeed(
        seedColor: _seedColor,
        brightness: Brightness.dark,
      ).copyWith(
        surface: NeumorphicTheme.dark.baseColor,
        surfaceContainer: NeumorphicTheme.dark.surfaceColor,
        surfaceContainerLow: NeumorphicTheme.dark.baseColor,
        surfaceContainerHigh: NeumorphicTheme.dark.recessedColor,
        onSurface: const Color(0xFFF7E8EE),
        onSurfaceVariant: const Color(0xFFC5A7B4),
        primary: NeumorphicTheme.dark.accentColor,
        onPrimary: const Color(0xFF2B1420),
        primaryContainer: const Color(0xFF472B3B),
        onPrimaryContainer: const Color(0xFFFADCE8),
        secondary: const Color(0xFFD98FA8),
        onSecondary: const Color(0xFF2B1420),
        secondaryContainer: NeumorphicTheme.dark.accentSoftColor,
        onSecondaryContainer: const Color(0xFFF7DCE7),
        outline: const Color(0xFF6B4E5F),
        outlineVariant: const Color(0xFF422D3B),
      );
}
