import 'package:flutter/material.dart';
import 'app_tokens.dart';

ThemeData buildPortalTheme() {
  final colorScheme = ColorScheme.fromSeed(
    seedColor: AppColors.portalNavy,
    primary: AppColors.portalNavy,
    secondary: AppColors.riskLow,
    surface: AppColors.portalSurface,
    onSurface: AppColors.portalSlateDark,
  );

  return ThemeData(
    useMaterial3: true,
    visualDensity: VisualDensity.compact,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: AppColors.portalCanvas,
    appBarTheme: const AppBarTheme(
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 1,
      backgroundColor: AppColors.portalSlateDark,
      foregroundColor: Colors.white,
    ),
    cardTheme: CardThemeData(
      color: AppColors.portalSurface,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm + 2),
        side: const BorderSide(color: AppColors.portalBorder),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        borderSide: const BorderSide(color: AppColors.portalBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        borderSide: const BorderSide(color: AppColors.portalBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        borderSide: const BorderSide(color: AppColors.portalNavy, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.portalNavy,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.portalSlateDark,
        side: const BorderSide(color: AppColors.portalBorder),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.portalBorder,
      thickness: 1,
      space: 1,
    ),
  );
}