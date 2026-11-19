import 'package:flutter/material.dart';

class MindCheckBreakpoints {
  static const double mobile = 768.0;
  static const double desktop = 1050.0;

  static bool isMobile(double width) => width < mobile;
  static bool isTablet(double width) => width >= mobile && width < desktop;
  static bool isDesktop(double width) => width >= desktop;
}

class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

class AppRadius {
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 26;
  static const double pill = 999;
}

class AppColors {
  // --- Student Warm & Healing Palette ---
  static const Color healingTeal = Color(0xFF237A74);
  static const Color healingTealSoft = Color(0xFFE6F4F1);
  static const Color healingCanvas = Color(0xFFFAF8F4);
  static const Color healingSurface = Color(0xFFFFFFFF);
  static const Color healingWarmSand = Color(0xFFF3EEE6);
  static const Color healingBorder = Color(0xFFE7E2D8);
  static const Color healingAccentAmber = Color(0xFFD98A3B);

  // --- School Portal Pro Palette ---
  static const Color portalNavy = Color(0xFF1E3A8A);
  static const Color portalSlateDark = Color(0xFF0F172A);
  static const Color portalCanvas = Color(0xFFF1F5F9);
  static const Color portalSurface = Color(0xFFFFFFFF);
  static const Color portalBorder = Color(0xFFE2E8F0);
  static const Color portalMutedText = Color(0xFF64748B);

  // --- Shared Semantic / Risk Colors ---
  static const Color slateText = Color(0xFF1E293B);
  static const Color riskLow = Color(0xFF0CA678);
  static const Color riskLowBg = Color(0xFFE6FCF5);
  static const Color riskMedium = Color(0xFFD97706);
  static const Color riskMediumBg = Color(0xFFFEF3C7);
  static const Color riskHigh = Color(0xFFDC2626);
  static const Color riskHighBg = Color(0xFFFEE2E2);
  static const Color riskCritical = Color(0xFF991B1B);
  static const Color riskCriticalBg = Color(0xFFFECACA);

  // --- Legacy Constants (giữ tương thích ngược) ---
  static const Color sereneIndigo = Color(0xFF3B5BDB);
  static const Color softMint = Color(0xFF0CA678);
  static const Color sereneBackground = Color(0xFFF4F7FE);
}