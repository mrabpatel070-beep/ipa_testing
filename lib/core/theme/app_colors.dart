import 'package:flutter/material.dart';

class AppColors {
  // Glass surfaces (adaptive opacity for light/dark)
  static Color glassSurface(BuildContext context) => Color(0x1AFFFFFF).withOpacity(
    Theme.of(context).brightness == Brightness.dark ? 0.10 : 0.15,
  );

  static Color glassSurfaceLight(BuildContext context) => Color(0x26FFFFFF).withOpacity(
    Theme.of(context).brightness == Brightness.dark ? 0.15 : 0.20,
  );

  static Color glassSurfaceDark(BuildContext context) => Color(0x0DFFFFFF).withOpacity(0.05);

  // Background gradients
  static const bgGradientStartDark = Color(0xFF0F172A);
  static const bgGradientEndDark = Color(0xFF1E293B);
  static const bgGradientStartLight = Color(0xFFF8FAFC);
  static const bgGradientEndLight = Color(0xFFE2E8F0);

  static LinearGradient bgGradient(BuildContext context) => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: Theme.of(context).brightness == Brightness.dark
        ? [bgGradientStartDark, bgGradientEndDark]
        : [bgGradientStartLight, bgGradientEndLight],
  );

  // Accents
  static const primaryAccent = Color(0xFF3B82F6);
  static const primaryAccentLight = Color(0xFF60A5FA);
  static const secondaryAccent = Color(0xFF6366F1); // Indigo for variety
  static const successAccent = Color(0xFF10B981);
  static const warningAccent = Color(0xFFF59E0B);
  static const errorAccent = Color(0xFFEF4444);
  static const disabledAccent = Color(0xFF64748B);

  // Text
  static const textPrimary = Color(0xFFF8FAFC);
  static const textSecondary = Color(0xFFCBD5E1);
  static const textTertiary = Color(0xFF94A3B8);

  // Borders
  static const borderGlass = Color(0x1AFFFFFF);
  static const borderFocused = Color(0x40FFFFFF);
}