import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Điểm gãy Responsive thống nhất giữa Xiaomi 15T (Mobile) và Chrome (Desktop)
class ResponsiveBreakpoints {
  static const double mobileMax = 720;
  static const double tabletMax = 1180;

  static bool isMobile(BuildContext context) =>
      MediaQuery.sizeOf(context).width < mobileMax;

  static bool isDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= mobileMax;

  static int columnsForWidth(
    double width, {
    int mobile = 1,
    int tablet = 2,
    int wide = 3,
  }) {
    if (width < mobileMax) return mobile;
    if (width < tabletMax) return tablet;
    return wide;
  }

  static EdgeInsets pagePadding(BuildContext context, {bool isPortal = false}) {
    final w = MediaQuery.sizeOf(context).width;
    if (w < mobileMax) {
      return EdgeInsets.symmetric(
        horizontal: isPortal ? 12 : 16,
        vertical: isPortal ? 12 : 14,
      );
    }
    if (w < tabletMax) {
      return EdgeInsets.symmetric(
        horizontal: isPortal ? 20 : 24,
        vertical: isPortal ? 16 : 18,
      );
    }
    return EdgeInsets.symmetric(
      horizontal: isPortal ? 28 : 32,
      vertical: isPortal ? 18 : 22,
    );
  }
}

/// Tinh chỉnh Theme tách 2 bản sắc (4C, 6C):
/// - Sinh viên: Calm pastel thoáng rộng, nút bấm lớn (48px), viền siêu mảnh
/// - Cổng Nhà trường: SaaS Dashboard sắc nét, gọn mật độ, viền 1px rõ khối
class MindCheckUiPolish {
  static const PageTransitionsTheme _fastTransitions = PageTransitionsTheme(
    builders: {
      TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.macOS: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
    },
  );

  static ThemeData enhance(ThemeData base, {required bool isPortal}) {
    final isDark = base.brightness == Brightness.dark;
    final cs = base.colorScheme;

    if (isPortal) {
      final cardBg = isDark ? const Color(0xFF111A2E) : Colors.white;
      final borderColor =
          isDark ? const Color(0xFF1F2D45) : const Color(0xFFE2E8F0);
      final canvasBg =
          isDark ? const Color(0xFF0B1120) : const Color(0xFFF8FAFC);

      return base.copyWith(
        scaffoldBackgroundColor: canvasBg,
        visualDensity: VisualDensity.compact,
        pageTransitionsTheme: _fastTransitions,
        cardTheme: CardThemeData(
          color: cardBg,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: borderColor, width: 1),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(56, 40),
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            textStyle: const TextStyle(
              fontSize: 13.2,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(56, 40),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            side: BorderSide(color: borderColor),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
        inputDecorationTheme: base.inputDecorationTheme.copyWith(
          filled: true,
          fillColor: isDark ? const Color(0xFF162238) : Colors.white,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: borderColor),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: borderColor),
          ),
        ),
        chipTheme: base.chipTheme.copyWith(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          side: BorderSide(color: borderColor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(9),
          ),
        ),
        navigationBarTheme: base.navigationBarTheme.copyWith(
          height: 64,
          backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
          indicatorColor: cs.primary.withValues(alpha: isDark ? 0.24 : 0.12),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        ),
      );
    }

    // Không gian Sinh viên: Pastel Mint & Kem sữa tinh tế kiểu Nhật/Hàn, thoáng rộng, mềm mại
    final studentCanvas =
        isDark ? const Color(0xFF0F191C) : const Color(0xFFFCFBF7);
    final studentCard = isDark ? const Color(0xFF162428) : Colors.white;
    final softBorder =
        isDark ? const Color(0xFF23373D) : const Color(0xFFE5EFEA);

    return base.copyWith(
      scaffoldBackgroundColor: studentCanvas,
      visualDensity: VisualDensity.standard,
      pageTransitionsTheme: _fastTransitions,
      cardTheme: CardThemeData(
        color: studentCard,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        margin: const EdgeInsets.only(bottom: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: softBorder, width: 1.0),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 46),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(64, 46),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 46),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          side: BorderSide(color: softBorder, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        filled: true,
        fillColor: isDark ? const Color(0xFF1B2C31) : const Color(0xFFF3FCF9),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: softBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: softBorder),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        side: BorderSide(color: softBorder),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
        ),
      ),
      navigationBarTheme: base.navigationBarTheme.copyWith(
        height: 66,
        backgroundColor: isDark ? const Color(0xFF152226) : Colors.white,
        indicatorColor: cs.primary.withValues(alpha: isDark ? 0.24 : 0.14),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
    );
  }
}

/// Bọc toàn ứng dụng: Chạm vùng trống ẩn bàn phím (7A), kẹp tỉ lệ chữ chống tràn (3C),
/// đồng bộ màu icon thanh trạng thái trên cả Sáng & Tối.
class KeyboardDismissWrapper extends StatelessWidget {
  final Widget child;
  const KeyboardDismissWrapper({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      ),
      child: MediaQuery(
        data: mq.copyWith(
          textScaler: mq.textScaler.clamp(
            minScaleFactor: 0.90,
            maxScaleFactor: 1.15,
          ),
        ),
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () {
            final focus = FocusManager.instance.primaryFocus;
            if (focus != null && !focus.hasPrimaryFocus) {
              focus.unfocus();
            } else {
              focus?.unfocus();
            }
          },
          child: child,
        ),
      ),
    );
  }
}

/// Giữ NavigationBar dưới đáy trên mọi thiết bị, căn giữa gọn gàng trên Desktop (2C)
class CenteredDesktopNavBar extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const CenteredDesktopNavBar({
    super.key,
    required this.child,
    this.maxWidth = 660,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width < ResponsiveBreakpoints.mobileMax) {
      return child;
    }
    final cs = Theme.of(context).colorScheme;
    final bg = Theme.of(context).navigationBarTheme.backgroundColor ?? cs.surface;
    return Material(
      color: bg,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Divider(
            height: 1,
            thickness: 1,
            color: cs.outlineVariant.withValues(alpha: 0.35),
          ),
          Center(
            heightFactor: 1.0,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

/// Lưới Thẻ Full-Width Responsive (1C, 5C): 1 cột Mobile, 2-3 cột Desktop, chiều cao tự nhiên không tràn chữ
class ResponsiveCardGrid extends StatelessWidget {
  final List<Widget> children;
  final int tabletColumns;
  final int wideColumns;
  final double spacing;
  final double runSpacing;

  const ResponsiveCardGrid({
    super.key,
    required this.children,
    this.tabletColumns = 2,
    this.wideColumns = 3,
    this.spacing = 14,
    this.runSpacing = 14,
  });

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = ResponsiveBreakpoints.columnsForWidth(
          constraints.maxWidth,
          mobile: 1,
          tablet: tabletColumns,
          wide: wideColumns,
        );
        if (cols <= 1) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (int i = 0; i < children.length; i++) ...[
                if (i > 0) SizedBox(height: runSpacing),
                children[i],
              ],
            ],
          );
        }
        final itemWidth =
            ((constraints.maxWidth - spacing * (cols - 1)) / cols)
                .floorToDouble();
        return Wrap(
          spacing: spacing,
          runSpacing: runSpacing,
          children: [
            for (final item in children)
              SizedBox(width: itemWidth, child: item),
          ],
        );
      },
    );
  }
}

/// Dải chip lọc cuộn ngang 1 dòng gọn gàng trên màn hình hẹp (3C)
class HorizontalChipStrip extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  final double spacing;

  const HorizontalChipStrip({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
    this.spacing = 8,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(width: spacing),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Trạng thái trống dịu mắt kiểu Calm/Apple Health (6C)
class SoftCalmEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  const SoftCalmEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cs.primaryContainer.withValues(alpha: 0.45),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 28, color: cs.primary),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: cs.onSurfaceVariant,
              ),
            ),
            if (action != null) ...[
              const SizedBox(height: 14),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}