import 'package:flutter/material.dart';
import 'app_tokens.dart';

ThemeData buildStudentTheme() {
  final colorScheme = ColorScheme.fromSeed(
    seedColor: AppColors.healingTeal,
    primary: AppColors.healingTeal,
    onPrimary: Colors.white,
    primaryContainer: AppColors.healingTealSoft,
    onPrimaryContainer: AppColors.healingTealDeep,
    secondary: AppColors.healingPeachAccent,
    secondaryContainer: AppColors.healingPeachSoft,
    surface: AppColors.healingSurface,
    onSurface: AppColors.studentInk,
    onSurfaceVariant: AppColors.studentMuted,
    outlineVariant: AppColors.healingBorder,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: AppColors.healingCanvas,
    appBarTheme: const AppBarTheme(
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      backgroundColor: AppColors.healingCanvas,
      foregroundColor: AppColors.studentInk,
    ),
    cardTheme: CardThemeData(
      color: AppColors.healingSurface,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: const BorderSide(color: AppColors.healingBorder, width: 1.0),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.healingSurface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.healingSurface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.healingMintMist,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.healingBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.healingBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.healingTeal, width: 1.6),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.healingTeal,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.healingTealDeep,
        side: const BorderSide(color: AppColors.healingBorder, width: 1.2),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: AppColors.healingTealSoft,
      elevation: 0,
      height: 66,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.healingWarmSand,
      selectedColor: AppColors.healingTealSoft,
      side: const BorderSide(color: AppColors.healingBorder),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.healingBorder,
      thickness: 1,
      space: 1,
    ),
  );
}