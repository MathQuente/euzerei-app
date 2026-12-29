import 'package:flutter/painting.dart';

/// Mesmos tokens de `tailwind.config.js` do site.
abstract final class AppColors {
  static const primary = Color(0xFF7A38CA);
  static const primaryLight = Color(0xFF9D52E8);
  static const primaryHover = Color(0xFF8B47DB);
  static const link = Color(0xFFB88AF2);
  static const background = Color(0xFF1A1C26);
  static const backgroundLight = Color(0xFF1F2029);
  static const backgroundLighter = Color(0xFF25262F);
  static const backgroundDarker = Color(0xFF0F1117);
  static const card = Color(0xFF181920);
  static const border = Color(0xFF2A2B36);
  static const fieldBorder = Color(0xFF6B6F86);
  static const textMuted = Color(0xFF9CA3AF);
  static const textSoft = Color(0xFFD1D5DB);
  static const error = Color(0xFFF87171);
  static const errorText = Color(0xFFFCA5A5);
  static const errorSurface = Color(0xFF2A1216);
  static const errorBorder = Color(0xFF7F1D1D);
}

abstract final class AppRadius {
  static const badge = 4.0;
  static const control = 6.0;
  static const card = 8.0;
  static const panel = 12.0;
}
