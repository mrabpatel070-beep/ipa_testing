import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'glass_container.dart';

class GlassTextField extends StatefulWidget {
  final String label;
  final String? hint;
  final TextEditingController? controller;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final bool obscureText;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final int? maxLines;
  final bool autofocus;
  final void Function(String)? onChanged;
  final bool readOnly;
  final VoidCallback? onTap;
  final String? autofillHint;

  const GlassTextField({
    super.key,
    required this.label,
    this.hint,
    this.controller,
    this.validator,
    this.keyboardType,
    this.obscureText = false,
    this.prefixIcon,
    this.suffixIcon,
    this.maxLines = 1,
    this.autofocus = false,
    this.onChanged,
    this.autofillHint,
    this.focusNode,
    this.readOnly = false,
    this.onTap,
  });

  final FocusNode? focusNode;

  @override
  State<GlassTextField> createState() => _GlassTextFieldState();
}

class _GlassTextFieldState extends State<GlassTextField>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  bool _isFocused = false;
  String? _errorText;
  late FocusNode _focusNode;
  bool _isOwnFocusNode = false;

  @override
  void initState() {
    super.initState();
    _focusNode = widget.focusNode ?? FocusNode();
    _isOwnFocusNode = widget.focusNode == null;

    _controller = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.02,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _focusNode.addListener(() {
      setState(() => _isFocused = _focusNode.hasFocus);
      if (_isFocused) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    if (_isOwnFocusNode) {
      _focusNode.dispose();
    }
    super.dispose();
  }

  void _validate(String value) {
    if (widget.validator != null) {
      setState(() => _errorText = widget.validator!(value));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          label: widget.label,
          child: Text(
            widget.label,
            style: AppTypography.labelLarge.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(height: 8),
        ScaleTransition(
          scale: _scaleAnimation,
          child: GlassContainer(
            borderRadius: 16,
            blur: 15,
            padding: EdgeInsets.zero,
            color:
                _isFocused
                    ? AppColors.glassSurfaceLight(context)
                    : AppColors.glassSurface(context),
            shadows:
                _isFocused
                    ? [
                      BoxShadow(
                        color: AppColors.primaryAccent.withValues(alpha: 0.25),
                        blurRadius: 20,
                        offset: const Offset(0, 4),
                      ),
                    ]
                    : null,
            child: TextField(
              focusNode: _focusNode,
              controller: widget.controller,
              keyboardType: widget.keyboardType,
              obscureText: widget.obscureText,
              maxLines: widget.maxLines,
              autofocus: widget.autofocus,
              readOnly: widget.readOnly,
              autofillHints:
                  widget.autofillHint != null ? [widget.autofillHint!] : null,
              style: AppTypography.bodyLarge.copyWith(
                color: AppColors.textPrimary,
              ),
              onChanged: (value) {
                _validate(value);
                widget.onChanged?.call(value);
              },
              onTap: () {
                setState(() => _isFocused = true);
                _controller.forward();
                HapticFeedback.selectionClick();
                widget.onTap?.call();
              },
              onEditingComplete: () {
                setState(() => _isFocused = false);
                _controller.reverse();
              },
              decoration: InputDecoration(
                hintText: widget.hint,
                hintStyle: AppTypography.bodyLarge.copyWith(
                  color: AppColors.textTertiary,
                ),
                prefixIcon: widget.prefixIcon,
                suffixIcon: widget.suffixIcon,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                    color: AppColors.borderGlass,
                    width: 1,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                    color: AppColors.borderFocused,
                    width: 1.5,
                  ),
                ),
                errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                    color: AppColors.errorAccent.withValues(alpha: 0.5),
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
        ),
        if (_errorText != null) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.error_outline, size: 14, color: AppColors.errorAccent),
              const SizedBox(width: 4),
              Text(
                _errorText!,
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.errorAccent,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
