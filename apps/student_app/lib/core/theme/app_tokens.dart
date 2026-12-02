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
  static const double sm = 12;
  static const double md = 18;
  static const double lg = 24;
  static const double xl = 28;
  static const double pill = 999;
}

class AppShadows {
  static List<BoxShadow> softCard({bool isDark = false}) => isDark
      ? const []
      : [
          BoxShadow(
            color: const Color(0xFF289D8F).withValues(alpha: 0.055),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ];

  static List<BoxShadow> floatingNav({bool isDark = false}) => [
        BoxShadow(
          color: (isDark ? Colors.black : const Color(0xFF1E4D47))
              .withValues(alpha: isDark ? 0.34 : 0.10),
          blurRadius: 24,
          offset: const Offset(0, 8),
        ),
      ];
}

class AppColors {
  // --- Student Pastel Mint & Creamy Milk Palette (Rù Rì) ---
  static const Color healingTeal = Color(0xFF289D8F);
  static const Color healingTealDeep = Color(0xFF1F7F74);
  static const Color healingTealSoft = Color(0xFFE7F9F4);
  static const Color healingMintMist = Color(0xFFF3FCF9);
  static const Color healingCanvas = Color(0xFFFCFBF7);
  static const Color healingSurface = Color(0xFFFFFFFF);
  static const Color healingWarmSand = Color(0xFFF6F2E8);
  static const Color healingPeachSoft = Color(0xFFFFEFE6);
  static const Color healingPeachAccent = Color(0xFFE5865E);
  static const Color healingBorder = Color(0xFFE5EFEA);
  static const Color healingAccentAmber = Color(0xFFE59A4B);
  static const Color studentInk = Color(0xFF24373B);
  static const Color studentMuted = Color(0xFF6D8287);

  // --- School Portal Pro Palette (Stripe / Linear SaaS) ---
  static const Color portalNavy = Color(0xFF1D4ED8);
  static const Color portalNavySoft = Color(0xFFEFF6FF);
  static const Color portalCounselorAccent = Color(0xFF6D28D9);
  static const Color portalCounselorSoft = Color(0xFFF5F3FF);
  static const Color portalAdminAccent = Color(0xFF334155);
  static const Color portalAdminSoft = Color(0xFFF1F5F9);
  static const Color portalSlateDark = Color(0xFF0F172A);
  static const Color portalCanvas = Color(0xFFF8FAFC);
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