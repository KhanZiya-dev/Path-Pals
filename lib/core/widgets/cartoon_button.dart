import 'package:flutter/material.dart';

import '../constants/app_durations.dart';
import '../constants/app_sizes.dart';
import '../theme/app_colors.dart';
import '../utils/haptic_utils.dart';

/// Shared press-down wrapper matching CSS `button:active { translate: 0 4px }`:
/// translates down by [pressOffset] on tap while shrinking the hard bottom shadow.
class CartoonPressable extends StatefulWidget {
  const CartoonPressable({
    super.key,
    required this.child,
    this.onTap,
    this.pressOffset = 4.0,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double pressOffset;

  @override
  State<CartoonPressable> createState() => _CartoonPressableState();
}

class _CartoonPressableState extends State<CartoonPressable> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.onTap != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: active ? (_) => _setPressed(true) : null,
      onTapUp: active ? (_) => _setPressed(false) : null,
      onTapCancel: active ? () => _setPressed(false) : null,
      onTap: active
          ? () {
              HapticUtils.lightTap();
              widget.onTap?.call();
            }
          : null,
      child: AnimatedContainer(
        duration: AppDurations.buttonPress,
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(
          0,
          _pressed ? widget.pressOffset : 0,
          0,
        ),
        child: widget.child,
      ),
    );
  }
}

/// Primary flat cartoon button with thick `#14213D` outline, hard bottom shadow,
/// and physical press-down feedback (shadow shrinks from 6px to 2px when pressed).
class CartoonButton extends StatefulWidget {
  const CartoonButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.backgroundColor = AppColors.accent,
    this.foregroundColor = AppColors.textDark,
    this.minHeight = AppSizes.minTouchTarget,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSizes.spaceLg,
      vertical: AppSizes.spaceSm,
    ),
    this.textStyle,
    this.expandWidth = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final double minHeight;
  final EdgeInsetsGeometry padding;
  final TextStyle? textStyle;
  final bool expandWidth;

  @override
  State<CartoonButton> createState() => _CartoonButtonState();
}

class _CartoonButtonState extends State<CartoonButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final baseStyle = widget.textStyle ?? Theme.of(context).textTheme.labelLarge;
    final enabled = widget.onPressed != null;
    final isDown = enabled && _pressed;

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => _setPressed(true) : null,
        onTapUp: enabled ? (_) => _setPressed(false) : null,
        onTapCancel: enabled ? () => _setPressed(false) : null,
        onTap: enabled
            ? () {
                HapticUtils.lightTap();
                widget.onPressed?.call();
              }
            : null,
        child: AnimatedContainer(
          duration: AppDurations.buttonPress,
          curve: Curves.easeOut,
          transform: Matrix4.translationValues(0, isDown ? 4.0 : 0.0, 0),
          constraints: BoxConstraints(
            minHeight: widget.minHeight,
            minWidth:
                widget.expandWidth ? double.infinity : AppSizes.minTouchTarget,
          ),
          padding: widget.padding,
          decoration: BoxDecoration(
            color: enabled ? widget.backgroundColor : AppColors.lockedSurface,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(18),
              topRight: Radius.circular(24),
              bottomRight: Radius.circular(20),
              bottomLeft: Radius.circular(22),
            ),
            border: Border.all(
              color: AppColors.outline,
              width: AppSizes.outlineWidth,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.buttonShadow,
                offset: Offset(0, isDown ? 2.0 : 6.0),
                blurRadius: 0,
              ),
            ],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize:
                  widget.expandWidth ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.icon != null) ...[
                  Icon(widget.icon, color: widget.foregroundColor, size: 26),
                  const SizedBox(width: AppSizes.spaceXs),
                ],
                Text(
                  widget.label,
                  style: baseStyle?.copyWith(color: widget.foregroundColor),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
