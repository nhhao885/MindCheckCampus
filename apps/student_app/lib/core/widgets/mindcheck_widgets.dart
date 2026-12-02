import 'package:flutter/material.dart';
import 'package:shared_models/models.dart';
import '../theme/app_tokens.dart';

class RiskLevelBadge extends StatelessWidget {
  final CrisisRiskLevel level;
  const RiskLevelBadge({super.key, required this.level});

  @override
  Widget build(BuildContext context) {
    final (Color fg, Color bg, IconData icon) = switch (level) {
      CrisisRiskLevel.low => (
          AppColors.riskLow,
          AppColors.riskLowBg,
          Icons.check_circle_outline_rounded,
        ),
      CrisisRiskLevel.medium => (
          AppColors.riskMedium,
          AppColors.riskMediumBg,
          Icons.warning_amber_rounded,
        ),
      CrisisRiskLevel.high => (
          AppColors.riskHigh,
          AppColors.riskHighBg,
          Icons.priority_high_rounded,
        ),
      CrisisRiskLevel.critical => (
          AppColors.riskCritical,
          AppColors.riskCriticalBg,
          Icons.emergency_rounded,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: fg.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 4),
          Text(
            level.labelVi,
            style: TextStyle(
              color: fg,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class RoleBadge extends StatelessWidget {
  final ActorRole role;
  const RoleBadge({super.key, required this.role});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = PortalRoleStyle.of(role, isDark: isDark);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: accent.softBg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: accent.accent.withValues(alpha: 0.24)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: accent.accent,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            role.displayNameVi,
            style: TextStyle(
              color: accent.accent,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bản sắc màu nhấn chuyên biệt cho từng phân hệ trong Cổng Nhà trường
class PortalRoleStyle {
  final Color accent;
  final Color softBg;
  final IconData icon;
  final String workspaceLabel;
  final String tagline;

  const PortalRoleStyle({
    required this.accent,
    required this.softBg,
    required this.icon,
    required this.workspaceLabel,
    required this.tagline,
  });

  static PortalRoleStyle of(ActorRole role, {required bool isDark}) {
    return switch (role) {
      ActorRole.ctsv => PortalRoleStyle(
          accent: isDark ? const Color(0xFF60A5FA) : AppColors.portalNavy,
          softBg: isDark ? const Color(0xFF172554) : AppColors.portalNavySoft,
          icon: Icons.insights_rounded,
          workspaceLabel: 'Phòng Quản lý Sinh viên',
          tagline: 'Thống kê xu hướng ẩn danh toàn trường & tài nguyên sinh viên',
        ),
      ActorRole.counselor1 || ActorRole.counselor2 => PortalRoleStyle(
          accent: isDark
              ? const Color(0xFFA78BFA)
              : AppColors.portalCounselorAccent,
          softBg:
              isDark ? const Color(0xFF2E1065) : AppColors.portalCounselorSoft,
          icon: Icons.psychology_rounded,
          workspaceLabel: 'Phòng Tư vấn Tâm lý',
          tagline: 'Tiếp nhận cảnh báo ưu tiên, lịch hẹn 1-1 & khung giờ trực',
        ),
      ActorRole.admin => PortalRoleStyle(
          accent: isDark ? const Color(0xFF94A3B8) : const Color(0xFF334155),
          softBg: isDark ? const Color(0xFF1E293B) : AppColors.portalAdminSoft,
          icon: Icons.admin_panel_settings_rounded,
          workspaceLabel: 'Quản trị Hệ thống',
          tagline: 'Quản lý nhân sự, chính sách ẩn danh, hotline & nhật ký bảo mật',
        ),
      ActorRole.student => const PortalRoleStyle(
          accent: AppColors.healingTeal,
          softBg: AppColors.healingTealSoft,
          icon: Icons.spa_rounded,
          workspaceLabel: 'Sinh viên',
          tagline: 'Không gian đồng hành sức khỏe tinh thần',
        ),
    };
  }
}

/// Thẻ nhận diện phân hệ đặt đầu vùng nội dung (màu nhấn riêng cho từng vai trò)
class PortalRoleHeaderBanner extends StatelessWidget {
  final ActorRole role;
  final String title;
  final String subtitle;
  final Widget? trailing;

  const PortalRoleHeaderBanner({
    super.key,
    required this.role,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cs = Theme.of(context).colorScheme;
    final style = PortalRoleStyle.of(role, isDark: isDark);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF111A2E) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? const Color(0xFF1F2D45) : AppColors.portalBorder,
        ),
        boxShadow: isDark
            ? const []
            : [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.03),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final isNarrow = c.maxWidth < 520;
          final headerRow = Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 4,
                height: 38,
                decoration: BoxDecoration(
                  color: style.accent,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: style.softBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(style.icon, color: style.accent, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: isNarrow ? 15 : 16.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                        color: cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12.2,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null && !isNarrow) ...[
                const SizedBox(width: 12),
                trailing!,
              ],
            ],
          );

          if (trailing != null && isNarrow) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                headerRow,
                const SizedBox(height: 12),
                trailing!,
              ],
            );
          }
          return headerRow;
        },
      ),
    );
  }
}

/// Nhãn trạng thái kiểu SaaS (chấm màu + chữ sắc nét, hỗ trợ Sáng/Tối)
class PortalStatusPill extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;

  const PortalStatusPill({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.18 : 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: isDark ? 0.42 : 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12.5, color: color),
            const SizedBox(width: 4),
          ] else ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11.2,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class PortalKpiCard extends StatelessWidget {
  final String title;
  final String value;
  final String? subtitle;
  final IconData icon;
  final Color accentColor;

  const PortalKpiCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    this.subtitle,
    this.accentColor = AppColors.portalNavy,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cs = Theme.of(context).colorScheme;
    final cardColor = isDark ? const Color(0xFF111A2E) : Colors.white;
    final borderColor =
        isDark ? const Color(0xFF1F2D45) : AppColors.portalBorder;

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
        boxShadow: isDark
            ? const []
            : [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.025),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    color: cs.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: isDark ? 0.18 : 0.10),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, color: accentColor, size: 17),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: cs.onSurface,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: TextStyle(
                fontSize: 11.5,
                color: cs.onSurfaceVariant,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }
}

class HealingCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;

  const HealingCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.healingSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.healingBorder, width: 0.9),
      ),
      padding: padding,
      child: child,
    );
  }
}

class EmptyStateBanner extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  const EmptyStateBanner({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest.withValues(alpha: 0.55),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 28, color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              title,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: cs.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              message,
              style: TextStyle(
                fontSize: 12.8,
                height: 1.45,
                color: cs.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[
              const SizedBox(height: AppSpacing.lg),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}