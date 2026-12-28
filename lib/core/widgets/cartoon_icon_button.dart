import 'package:flutter/material.dart';

import '../constants/app_durations.dart';
import '../constants/app_sizes.dart';
import '../theme/app_colors.dart';
import '../utils/haptic_utils.dart';

/// Circular 56 dp flat icon button with thick `#14213D` outline, hard bottom
/// shadow, and physical press-down feedback.
class CartoonIconButton extends StatefulWidget {
  const CartoonIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.backgroundColor = AppColors.surface,
    this.iconColor = AppColors.textDark,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final Color backgroundColor;
  final Color iconColor;

  @override
  State<CartoonIconButton> createState() => _CartoonIconButtonState();
}

class _CartoonIconButtonState extends State<CartoonIconButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.tooltip,
      child: Tooltip(
        message: widget.tooltip,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _setPressed(true),
          onTapUp: (_) => _setPressed(false),
          onTapCancel: () => _setPressed(false),
          onTap: () {
            HapticUtils.lightTap();
            widget.onPressed();
          },
          child: AnimatedContainer(
            duration: AppDurations.buttonPress,
            curve: Curves.easeOut,
            transform: Matrix4.translationValues(0, _pressed ? 4.0 : 0.0, 0),
            width: AppSizes.iconButtonSize,
            height: AppSizes.iconButtonSize,
            decoration: BoxDecoration(
              color: widget.backgroundColor,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.outline,
                width: AppSizes.outlineWidth,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.buttonShadow,
                  offset: Offset(0, _pressed ? 1.0 : 5.0),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Icon(
              widget.icon,
              color: widget.iconColor,
              size: 28,
            ),
          ),
        ),
      ),
    );
  }
}
