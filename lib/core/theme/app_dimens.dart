import 'package:flutter/material.dart';
import '../responsiveness/screen_utils.dart';

class AppDimens {
  // Padding
  static double paddingS(BuildContext context) =>
      ScreenUtils.isMobile(context) ? 8.0 : 12.0;
  static double paddingM(BuildContext context) =>
      ScreenUtils.isMobile(context) ? 16.0 : 24.0;
  static double paddingL(BuildContext context) =>
      ScreenUtils.isMobile(context) ? 24.0 : 32.0;
  static double paddingXL(BuildContext context) =>
      ScreenUtils.isMobile(context) ? 32.0 : 48.0;

  // Border Radius
  static const double radiusS = 8.0;
  static const double radiusM = 16.0;
  static const double radiusL = 24.0;
  static const double radiusXL = 32.0;

  // Font Scales
  static double titleScale(BuildContext context) =>
      ScreenUtils.isMobile(context) ? 1.0 : 1.25;
  static double bodyScale(BuildContext context) =>
      ScreenUtils.isMobile(context) ? 1.0 : 1.1;

  // Grid Counts
  static int gridCount(BuildContext context) {
    if (ScreenUtils.isDesktop(context)) return 4;
    if (ScreenUtils.isTablet(context)) return 3;
    return 2;
  }

  // Max Widths for constrained containers
  static const double maxContentWidth = 1200.0;
  static const double maxFormWidth = 600.0;
}
