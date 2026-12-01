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
    const seed = Color(0xFF3FB8AD);
    final cs = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
      surface: const Color(0xFF141E22),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: cs,
      scaffoldBackgroundColor: const Color(0xFF0E161A),
      pageTransitionsTheme: _snappyTransitions,
      cardTheme: CardThemeData(
        color: const Color(0xFF172328),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFF23343B)),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF14272B),
        foregroundColor: Color(0xFFEAF6F4),
        elevation: 0,
        centerTitle: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF141E22),
        indicatorColor: seed.withValues(alpha: 0.22),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF1B2A30),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF293C44)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF293C44)),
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
      scaffoldBackgroundColor: const Color(0xFF0B111D),
      pageTransitionsTheme: _snappyTransitions,
      cardTheme: CardThemeData(
        color: const Color(0xFF162033),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF24324B)),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF111B2E),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF1B273D),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF2B3B57)),
        ),
      ),
    );
  }

}