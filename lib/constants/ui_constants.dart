import 'package:flutter/material.dart';

class UIConstants {
  // Breakpoints
  static const double tabletBreakpoint = 600.0;

  // Colors
  static const Color primaryGradientStart = Colors.pinkAccent;
  static const Color primaryGradientEnd = Colors.purpleAccent;
  static final Color backgroundDark = Colors.grey.shade900;
  static final Color backgroundMedium = Colors.grey.shade800;
  static final Color surfaceDark = Colors.grey.shade800;
  static final Color textSecondary = Colors.grey.shade400;

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryGradientStart, primaryGradientEnd],
  );

  static final LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Colors.grey.shade900, Colors.grey.shade800, Colors.grey.shade900],
  );

  static final LinearGradient surfaceGradient = LinearGradient(
    colors: [
      Colors.grey.shade800.withOpacity(0.8),
      Colors.grey.shade700.withOpacity(0.6),
    ],
  );

  // Border Radius
  static const double radiusSmall = 8.0;
  static const double radiusMedium = 12.0;
  static const double radiusLarge = 16.0;
  static const double radiusXLarge = 24.0;

  // Spacing
  static const double spacingXSmall = 4.0;
  static const double spacingSmall = 8.0;
  static const double spacingMedium = 16.0;
  static const double spacingLarge = 24.0;
  static const double spacingXLarge = 32.0;

  // Sizes
  static const double buttonHeightMobile = 52.0;
  static const double buttonHeightTablet = 60.0;
  static const double qrSizeMobile = 180.0;
  static const double qrSizeTablet = 220.0;

  // Durations
  static const Duration animationDurationFast = Duration(milliseconds: 300);
  static const Duration animationDurationSlow = Duration(seconds: 2);

  // Shadow
  static List<BoxShadow> get primaryShadow => [
    BoxShadow(
      color: primaryGradientStart.withOpacity(0.3),
      blurRadius: 15,
      offset: const Offset(0, 8),
    ),
  ];

  static List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: primaryGradientStart.withOpacity(0.1),
      blurRadius: 30,
      offset: const Offset(0, 15),
    ),
    BoxShadow(
      color: Colors.black.withOpacity(0.3),
      blurRadius: 20,
      offset: const Offset(0, 10),
    ),
  ];

  // Typography
  static TextStyle titleStyle(bool isTablet) => TextStyle(
    color: Colors.white,
    fontSize: isTablet ? 28 : 24,
    fontWeight: FontWeight.bold,
  );

  static TextStyle buttonTextStyle(bool isTablet) =>
      TextStyle(fontSize: isTablet ? 18 : 16, fontWeight: FontWeight.w600);

  static TextStyle detailLabelStyle(bool isTablet) => TextStyle(
    color: textSecondary,
    fontSize: isTablet ? 14 : 12,
    fontWeight: FontWeight.w500,
  );

  static TextStyle detailValueStyle(bool isTablet) => TextStyle(
    color: Colors.white,
    fontSize: isTablet ? 14 : 12,
    fontWeight: FontWeight.w600,
  );
}
