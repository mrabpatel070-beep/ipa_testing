import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'glass_container.dart';

enum ButtonVariant { primary, secondary, ghost, danger }

class GlassButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final ButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final double? width;

  const GlassButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = ButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.width,
  });

  @override
  State<GlassButton> createState() => _GlassButtonState();
}

class _GlassButtonState extends State<GlassButton> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: const Duration(milliseconds: 100), vsync: this);
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.96).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _getBackgroundColor() {
    switch (widget.variant) {
      case ButtonVariant.primary:
        return AppColors.primaryAccent;
      case ButtonVariant.danger:
        return AppColors.errorAccent;
      case ButtonVariant.secondary:
      case ButtonVariant.ghost:
        return AppColors.glassSurface(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: widget.onPressed != null
          ? (_) {
        setState(() => _isPressed = true);
        _controller.forward();
        HapticFeedback.mediumImpact();
      }
          : null,
      onTapUp: (_) {
        setState(() => _isPressed = false);
        _controller.reverse();
      },
      onTapCancel: () {
        setState(() => _isPressed = false);
        _controller.reverse();
      },
      onTap: widget.isLoading ? null : widget.onPressed,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          splashColor: AppColors.primaryAccent.withOpacity(0.2),
          onTap: widget.isLoading ? null : widget.onPressed,
          child: GlassContainer(
            width: widget.width,
            borderRadius: 16,
            blur: widget.variant == ButtonVariant.ghost ? 10 : 0,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            color: widget.onPressed == null ? AppColors.glassSurfaceDark(context) : _getBackgroundColor(),
            shadows: widget.variant == ButtonVariant.primary || widget.variant == ButtonVariant.danger
                ? [
              BoxShadow(
                color: _getBackgroundColor().withOpacity(0.3),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ]
                : null,
            child: widget.isLoading
                ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation(AppColors.textPrimary),
              ),
            )
                : Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.icon != null) ...[
                  Icon(widget.icon, size: 20, color: AppColors.textPrimary),
                  const SizedBox(width: 8),
                ],
                Text(
                  widget.label,
                  style: AppTypography.labelLarge.copyWith(color: AppColors.textPrimary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}