import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/neumorphic/neumorphic_tokens.dart';
import 'package:student_planner/core/theme/app_color_scheme.dart';
import 'package:student_planner/core/theme/app_typography.dart';

/// Application-wide Material Design 3 + Pink Neumorphic Soft UI themes.
abstract final class AppTheme {
  static final ThemeData lightTheme = _buildTheme(
    AppColorScheme.light,
    NeumorphicTheme.light,
  );

  static final ThemeData darkTheme = _buildTheme(
    AppColorScheme.dark,
    NeumorphicTheme.dark,
  );

  static ThemeData _buildTheme(
    ColorScheme colorScheme,
    NeumorphicTheme neumorphic,
  ) {
    final textTheme = AppTypography.buildTextTheme(colorScheme);

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: neumorphic.baseColor,
      extensions: <ThemeExtension<dynamic>>[neumorphic],
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: neumorphic.baseColor,
        foregroundColor: colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: neumorphic.surfaceColor,
        surfaceTintColor: Colors.transparent,
        indicatorColor: neumorphic.accentSoftColor,
        indicatorShape: const StadiumBorder(),
        elevation: 0,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: neumorphic.accentColor);
          }
          return IconThemeData(color: colorScheme.onSurfaceVariant);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return textTheme.labelSmall?.copyWith(
            color: isSelected
                ? neumorphic.accentColor
                : colorScheme.onSurfaceVariant,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: neumorphic.baseColor,
        indicatorColor: neumorphic.accentSoftColor,
        indicatorShape: const StadiumBorder(),
        selectedIconTheme: IconThemeData(color: neumorphic.accentColor),
        unselectedIconTheme: IconThemeData(color: colorScheme.onSurfaceVariant),
        selectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: neumorphic.accentColor,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: neumorphic.surfaceColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: neumorphic.baseColor,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(NeumorphicSizes.trackRadius),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: neumorphic.surfaceColor,
        selectedColor: neumorphic.accentSoftColor,
        side: BorderSide(color: neumorphic.borderHighlight, width: 1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NeumorphicSizes.pillRadius),
        ),
        labelStyle: textTheme.labelMedium?.copyWith(
          color: colorScheme.onSurface,
        ),
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: neumorphic.accentColor,
          fontWeight: FontWeight.w600,
        ),
        checkmarkColor: neumorphic.accentColor,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: neumorphic.accentColor,
        linearTrackColor: neumorphic.recessedColor,
        circularTrackColor: neumorphic.recessedColor,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: neumorphic.accentColor,
        selectionHandleColor: neumorphic.accentColor,
        selectionColor: colorScheme.secondary.withValues(alpha: 0.3),
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: const ListTileThemeData(minVerticalPadding: 12),
      inputDecorationTheme: InputDecorationTheme(
        border: InputBorder.none,
        filled: false,
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
