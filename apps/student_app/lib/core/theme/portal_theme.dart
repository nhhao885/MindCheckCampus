import 'package:flutter/material.dart';
import 'app_tokens.dart';

ThemeData buildPortalTheme() {
  final colorScheme = ColorScheme.fromSeed(
    seedColor: AppColors.portalNavy,
    primary: AppColors.portalNavy,
    onPrimary: Colors.white,
    primaryContainer: AppColors.portalNavySoft,
    onPrimaryContainer: const Color(0xFF1E3A8A),
    secondary: AppColors.riskLow,
    surface: AppColors.portalSurface,
    onSurface: AppColors.portalSlateDark,
    onSurfaceVariant: AppColors.portalMutedText,
    outlineVariant: AppColors.portalBorder,
  );

  return ThemeData(
    useMaterial3: true,
    visualDensity: VisualDensity.compact,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: AppColors.portalCanvas,
    appBarTheme: const AppBarTheme(
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      backgroundColor: AppColors.portalSurface,
      foregroundColor: AppColors.portalSlateDark,
    ),
    cardTheme: CardThemeData(
      color: AppColors.portalSurface,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.portalBorder, width: 1),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.portalSurface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.portalBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.portalBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.portalNavy, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.portalNavy,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.portalSlateDark,
        side: const BorderSide(color: AppColors.portalBorder),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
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