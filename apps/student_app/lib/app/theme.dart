import 'package:flutter/material.dart';
import '../core/theme/app_tokens.dart';
import '../core/theme/portal_theme.dart';
import '../core/theme/student_theme.dart';

export '../core/theme/app_tokens.dart';
export '../core/theme/portal_theme.dart';
export '../core/theme/student_theme.dart';

class MindCheckTheme {
  // Hằng số tương thích ngược cho các màn hình cũ trong lúc refactor dần
  static const Color sereneIndigo = AppColors.healingTeal;
  static const Color softMint = AppColors.softMint;
  static const Color sereneBackground = AppColors.healingCanvas;
  static const Color slateText = AppColors.slateText;

  /// Theme ấm áp, chữa lành dành cho Actor Sinh viên (Mobile-first)
  static ThemeData get studentTheme => buildStudentTheme();

  /// Theme Dashboard chuyên nghiệp dành cho Phòng QLSV, Chuyên viên & Admin (Web/Desktop-first)
  static ThemeData get portalTheme => buildPortalTheme();

  /// Giữ getter cũ trỏ sang studentTheme để không vỡ các bài test/màn hình hiện hữu
  static ThemeData get lightTheme => studentTheme;

  static const PageTransitionsTheme _snappyTransitions = PageTransitionsTheme(
    builders: {
      TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
    },
  );

  static ThemeData get studentDarkTheme {
    const seed = Color(0xFF4FD5C1);
    final cs = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
      surface: const Color(0xFF152226),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: cs,
      scaffoldBackgroundColor: const Color(0xFF0F191C),
      pageTransitionsTheme: _snappyTransitions,
      cardTheme: CardThemeData(
        color: const Color(0xFF162428),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: Color(0xFF23373D)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xFF162428),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Color(0xFF162428),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF0F191C),
        foregroundColor: Color(0xFFEAF6F4),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF152226),
        indicatorColor: seed.withValues(alpha: 0.22),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF1B2C31),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xFF283E45)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xFF283E45)),
        ),
      ),
    );
  }

  static ThemeData get portalDarkTheme {
    const seed = Color(0xFF60A5FA);
    final cs = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
      surface: const Color(0xFF111827),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: cs,
      scaffoldBackgroundColor: const Color(0xFF0B1120),
      pageTransitionsTheme: _snappyTransitions,
      cardTheme: CardThemeData(
        color: const Color(0xFF111A2E),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFF1E293B)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xFF111A2E),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF0F172A),
        foregroundColor: Color(0xFFF1F5F9),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        isDense: true,
        filled: true,
        fillColor: const Color(0xFF162238),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF24344D)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF24344D)),
        ),
      ),
    );
  }

}