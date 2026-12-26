import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/constants/app_breakpoints.dart';
import 'package:student_planner/core/neumorphic/neumorphic_connected_folders.dart';
import 'package:student_planner/core/neumorphic/neumorphic_containers.dart';
import 'package:student_planner/core/neumorphic/neumorphic_folder_panel.dart';
import 'package:student_planner/core/neumorphic/neumorphic_painter.dart';
import 'package:student_planner/core/neumorphic/neumorphic_paths.dart';
import 'package:student_planner/core/neumorphic/neumorphic_tokens.dart';

/// Canonical aliases for the standardized container family.
typedef FolderContainer = NeumorphicFolderPanel;
typedef ConnectedFolderContainer = NeumorphicConnectedFolders;

/// Primary raised Neumorphic container for major screen sections.
///
/// Uses unified [NeumorphicSizes.panelRadius] (`24dp`),
/// [NeumorphicSizes.panelPadding] (`20dp`), and
/// [NeumorphicSizes.panelShadowIntensity].
class MainSurfaceContainer extends StatelessWidget {
  const MainSurfaceContainer({
    super.key,
    required this.child,
    this.organicPreset,
    this.padding = NeumorphicSizes.panelPadding,
  });

  final Widget child;
  final OrganicRadiusPreset? organicPreset;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return NeumorphicSurface(
      pathBuilder: (size) => organicPreset != null
          ? NeumorphicPaths.organic(size: size, preset: organicPreset!)
          : NeumorphicPaths.roundedRect(
              size: size,
              radius: NeumorphicSizes.panelRadius,
            ),
      shadowIntensity: NeumorphicSizes.panelShadowIntensity,
      padding: padding,
      child: child,
    );
  }
}

/// Secondary recessed or softly raised compartment used inside or alongside
/// primary containers (e.g. balance wells, activity boxes, metric summaries,
/// and grouped settings rows).
class SecondarySurfaceContainer extends StatelessWidget {
  const SecondarySurfaceContainer({
    super.key,
    required this.child,
    this.isRecessed = true,
    this.padding = NeumorphicSizes.secondaryPadding,
  });

  final Widget child;
  final bool isRecessed;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return NeumorphicSurface(
      pathBuilder: (size) => NeumorphicPaths.roundedRect(
        size: size,
        radius: NeumorphicSizes.secondaryRadius,
      ),
      isRecessed: isRecessed,
      shadowIntensity: NeumorphicSizes.secondaryShadowIntensity,
      padding: padding,
      child: child,
    );
  }
}

/// Standardized recessed Neumorphic field container for both text inputs and
/// dropdown selectors inside forms and modal sheets.
class NeumorphicFieldBox extends StatelessWidget {
  const NeumorphicFieldBox({
    super.key,
    required this.child,
    this.padding = NeumorphicSizes.fieldPadding,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return NeumorphicRecessedBox(
      borderRadius: NeumorphicSizes.secondaryRadius,
      padding: padding,
      shadowIntensity: NeumorphicSizes.secondaryShadowIntensity,
      child: child,
    );
  }
}

/// Standardized recessed Neumorphic search input shared across Dashboard,
/// Schedule, Tasks, and Budget.
class NeumorphicSearchField extends StatelessWidget {
  const NeumorphicSearchField({
    super.key,
    required this.hintText,
    required this.onChanged,
  });

  final String hintText;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return NeumorphicRecessedBox(
      borderRadius: NeumorphicSizes.searchRadius,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      shadowIntensity: NeumorphicSizes.secondaryShadowIntensity,
      child: Row(
        children: [
          Icon(
            Icons.search_rounded,
            size: 20,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: TextField(
              onChanged: onChanged,
              decoration: InputDecoration(
                hintText: hintText,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 11),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Standardized modal bottom-sheet chrome with a subtle drag handle pill,
/// consistent padding, and keyboard inset handling.
class NeumorphicSheetWrapper extends StatelessWidget {
  const NeumorphicSheetWrapper({
    super.key,
    required this.child,
    this.scrollable = true,
  });

  final Widget child;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: AppSpacing.md),
            decoration: BoxDecoration(
              color: colorScheme.outlineVariant,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        child,
      ],
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, bottomInset + 22),
      child: scrollable ? SingleChildScrollView(child: content) : content,
    );
  }
}
