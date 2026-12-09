import 'package:flutter/material.dart';

/// Official color tokens for the Hafez (حافظ) visual identity.
abstract final class AppColors {
  // Brand Colors
  static const Color primary = Color(0xFF087F5B);
  static const Color primaryDark = Color(0xFF065F46);
  static const Color primaryLight = Color(0xFFD1FAE5);
  static const Color secondary = Color(0xFF10B981);

  // Dark Theme Surfaces & Text
  static const Color backgroundDark = Color(0xFF101A17);
  static const Color surfaceDark = Color(0xFF1B2924);
  static const Color surfaceVariantDark = Color(0xFF23352F);
  static const Color borderDark = Color(0xFF2D443C);
  static const Color textDark = Color(0xFFFFFFFF);
  static const Color textSecondaryDark = Color(0xFFA7B8B1);

  // Light Theme Surfaces & Text
  static const Color backgroundLight = Color(0xFFF5F8F6);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceVariantLight = Color(0xFFEAF1EE);
  static const Color borderLight = Color(0xFFD9E4DF);
  static const Color textLight = Color(0xFF17231E);
  static const Color textSecondaryLight = Color(0xFF546860);

  // Semantic Colors
  static const Color success = Color(0xFF16A34A);
  static const Color successLight = Color(0xFFDCFCE7);
  static const Color warning = Color(0xFFD97706);
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color error = Color(0xFFDC2626);
  static const Color errorLight = Color(0xFFFEE2E2);
  static const Color info = Color(0xFF0284C7);
  static const Color infoLight = Color(0xFFE0F2FE);

  // Category Palette Choices
  static const List<Color> categoryPalette = <Color>[
    Color(0xFF087F5B),
    Color(0xFF0284C7),
    Color(0xFFD97706),
    Color(0xFF7C3AED),
    Color(0xFFDB2777),
    Color(0xFF0D9488),
    Color(0xFF4F46E5),
    Color(0xFF64748B),
  ];
}
