import 'package:flutter/material.dart';

import 'app_colors.dart';

const _displayFont = 'JetBrainsMono';

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    brightness: Brightness.dark,
  ).copyWith(
    primary: AppColors.primary,
    onPrimary: Colors.white,
    secondary: AppColors.primaryLight,
    surface: AppColors.background,
    surfaceContainer: AppColors.card,
    error: AppColors.error,
    outline: AppColors.fieldBorder,
    outlineVariant: AppColors.border,
  );
  final base = ThemeData(colorScheme: scheme, useMaterial3: true);
  final controlShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadius.control),
  );
  TextStyle? display(TextStyle? style) =>
      style?.copyWith(fontFamily: _displayFont, fontWeight: FontWeight.w800);
  OutlineInputBorder field(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        borderSide: BorderSide(color: color),
      );

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.background,
    textTheme: base.textTheme.copyWith(
      headlineLarge: display(base.textTheme.headlineLarge),
      headlineMedium: display(base.textTheme.headlineMedium),
      headlineSmall: display(base.textTheme.headlineSmall),
      titleLarge: display(base.textTheme.titleLarge),
    ),
    appBarTheme: const AppBarTheme(backgroundColor: AppColors.background),
    cardTheme: CardThemeData(
      color: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.panel),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: controlShape,
        minimumSize: const Size(48, 48),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.link,
        shape: controlShape,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.backgroundDarker,
      errorStyle: const TextStyle(fontSize: 14, color: AppColors.error),
      errorMaxLines: 2,
      enabledBorder: field(AppColors.fieldBorder),
      focusedBorder: field(AppColors.primaryLight),
      errorBorder: field(scheme.error),
      focusedErrorBorder: field(scheme.error),
    ),
  );
}
