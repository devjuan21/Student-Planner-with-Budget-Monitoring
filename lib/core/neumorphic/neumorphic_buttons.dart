import 'package:material_ui/material_ui.dart';
import 'package:student_planner/core/neumorphic/neumorphic_painter.dart';
import 'package:student_planner/core/neumorphic/neumorphic_paths.dart';
import 'package:student_planner/core/neumorphic/neumorphic_tokens.dart';

/// Circular raised Neumorphic button with tactile press-in feedback.
///
/// Guarantees at least a 48x48dp touch target for accessibility.
class NeumorphicCircleButton extends StatefulWidget {
  const NeumorphicCircleButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size = 52,
    this.isSelected = false,
    this.iconSize = 22,
    this.iconColor,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final double size;
  final bool isSelected;
  final double iconSize;
  final Color? iconColor;

  @override
  State<NeumorphicCircleButton> createState() => _NeumorphicCircleButtonState();
}

class _NeumorphicCircleButtonState extends State<NeumorphicCircleButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final neu = NeumorphicTheme.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final effectiveSize = widget.size < 48 ? 48.0 : widget.size;
    final recessed = _isPressed || widget.isSelected;

    return Semantics(
      button: true,
      selected: widget.isSelected,
      label: widget.tooltip,
      child: Tooltip(
        message: widget.tooltip,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _isPressed = true),
          onTapUp: (_) => setState(() => _isPressed = false),
          onTapCancel: () => setState(() => _isPressed = false),
          onTap: widget.onPressed,
          child: SizedBox(
            width: effectiveSize,
            height: effectiveSize,
            child: NeumorphicSurface(
              pathBuilder: (size) => NeumorphicPaths.roundedRect(
                size: size,
                radius: size.shortestSide / 2,
              ),
              isRecessed: recessed,
              shadowIntensity: recessed ? 0.75 : 0.9,
              fillColor: widget.isSelected ? neu.accentSoftColor : null,
              child: Center(
                child: Icon(
                  widget.icon,
                  size: widget.iconSize,
                  color:
                      widget.iconColor ??
                      (widget.isSelected
                          ? neu.accentColor
                          : colorScheme.onSurface),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Oval / pill-shaped Neumorphic interactive button that switches smoothly
/// between raised and recessed states.
class NeumorphicPillButton extends StatefulWidget {
  const NeumorphicPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isSelected = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
  });

  final String label;
  final IconData? icon;
  final VoidCallback onPressed;
  final bool isSelected;
  final EdgeInsetsGeometry padding;

  @override
  State<NeumorphicPillButton> createState() => _NeumorphicPillButtonState();
}

class _NeumorphicPillButtonState extends State<NeumorphicPillButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final neu = NeumorphicTheme.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final recessed = _isPressed || widget.isSelected;

    return Semantics(
      button: true,
      selected: widget.isSelected,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        onTap: widget.onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: NeumorphicSurface(
            pathBuilder: (size) => NeumorphicPaths.roundedRect(
              size: size,
              radius: size.height / 2,
            ),
            isRecessed: recessed,
            shadowIntensity: recessed ? 0.75 : 0.85,
            fillColor: widget.isSelected ? neu.accentSoftColor : null,
            padding: widget.padding,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.icon != null) ...[
                  Icon(
                    widget.icon,
                    size: 16,
                    color: widget.isSelected
                        ? neu.accentColor
                        : colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelLarge?.copyWith(
                      color: widget.isSelected
                          ? neu.accentColor
                          : colorScheme.onSurface,
                      fontWeight: widget.isSelected
                          ? FontWeight.w600
                          : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact sculpted Neumorphic filter/sort pill that replaces flat Material
/// [FilterChip] and [Chip] widgets with tactile raised/recessed depth.
class NeumorphicFilterPill extends StatefulWidget {
  const NeumorphicFilterPill({
    super.key,
    required this.label,
    required this.onTap,
    this.isSelected = false,
    this.showCheckmark = true,
    this.icon,
  });

  final String label;
  final VoidCallback? onTap;
  final bool isSelected;
  final bool showCheckmark;
  final IconData? icon;

  @override
  State<NeumorphicFilterPill> createState() => _NeumorphicFilterPillState();
}

class _NeumorphicFilterPillState extends State<NeumorphicFilterPill> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final neu = NeumorphicTheme.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final recessed = _isPressed || widget.isSelected;
    final leadingIcon =
        widget.icon ??
        (widget.isSelected && widget.showCheckmark
            ? Icons.check_rounded
            : null);

    final pill = NeumorphicSurface(
      pathBuilder: (size) =>
          NeumorphicPaths.roundedRect(size: size, radius: size.height / 2),
      isRecessed: recessed,
      shadowIntensity: recessed ? 0.72 : 0.78,
      fillColor: widget.isSelected ? neu.accentSoftColor : null,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leadingIcon != null) ...[
            Icon(
              leadingIcon,
              size: 15,
              color: widget.isSelected
                  ? neu.accentColor
                  : colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 5),
          ],
          Text(
            widget.label,
            style: textTheme.labelMedium?.copyWith(
              color: widget.isSelected
                  ? neu.accentColor
                  : colorScheme.onSurface,
              fontWeight: widget.isSelected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );

    if (widget.onTap == null) {
      return pill;
    }

    return Semantics(
      button: true,
      selected: widget.isSelected,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        onTap: widget.onTap,
        child: pill,
      ),
    );
  }
}
