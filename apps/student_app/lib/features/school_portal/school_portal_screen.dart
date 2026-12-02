import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/state_provider.dart';
import '../../app/theme.dart';
import '../../core/widgets/mindcheck_widgets.dart';
import '../../core/widgets/ux_components.dart';
import '../../shared/models.dart';
import '../portal_admin/admin_governance_view.dart';
import '../portal_counselor/counselor_workspace_view.dart';
import '../portal_qlsv/qlsv_dashboard_view.dart';

class _PortalNavItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final int badgeCount;

  const _PortalNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.badgeCount = 0,
  });
}

class SchoolPortalShell extends ConsumerStatefulWidget {
  final VoidCallback onSwitchToStudentApp;
  const SchoolPortalShell({super.key, required this.onSwitchToStudentApp});

  @override
  ConsumerState<SchoolPortalShell> createState() => _SchoolPortalShellState();
}

class _SchoolPortalShellState extends ConsumerState<SchoolPortalShell> {
  ActorRole _fallbackRole = ActorRole.ctsv;
  int _sectionIndex = 0;
  String? _lastStaffId;

  String _facultyFilter = 'ALL';
  String _academicYearFilter = 'ALL';
  String _periodFilter = 'ALL';

  ActorRole _effectiveRole(MindCheckAppState appState) {
    if (!appState.isStaffDemoSwitchEnabled &&
        appState.authenticatedStaffRole != null) {
      return appState.authenticatedStaffRole!;
    }
    return appState.authenticatedStaffRole ?? _fallbackRole;
  }

  String _activeStaffId(ActorRole role, MindCheckAppState appState) {
    if (!appState.isStaffDemoSwitchEnabled &&
        appState.authenticatedStaffId != null) {
      return appState.authenticatedStaffId!;
    }
    return switch (role) {
      ActorRole.ctsv => 'ctsv_01',
      ActorRole.counselor1 => 'counselor_01',
      ActorRole.counselor2 => 'counselor_02',
      ActorRole.admin => 'admin_01',
      ActorRole.student => 'ctsv_01',
    };
  }

  List<_PortalNavItem> _navItemsForRole(
    ActorRole role,
    MindCheckAppState appState,
    String staffId,
  ) {
    if (role.isStudentAffairs) {
      return const [
        _PortalNavItem(
          icon: Icons.bar_chart_outlined,
          selectedIcon: Icons.bar_chart_rounded,
          label: 'Thống kê ẩn danh',
        ),
        _PortalNavItem(
          icon: Icons.menu_book_outlined,
          selectedIcon: Icons.menu_book_rounded,
          label: 'Tài nguyên SV',
        ),
      ];
    }
    if (role.isCounselor) {
      final openCrisis = appState.crisisAlerts
          .where(
            (a) =>
                a.status == CrisisAlertStatus.open &&
                (a.assignedCounselorId == null ||
                    a.assignedCounselorId!.isEmpty ||
                    a.assignedCounselorId == staffId),
          )
          .length;
      final pendingBookings = appState.bookings
          .where((b) => b.counselorId == staffId && b.status == 'pending')
          .length;
      return [
        _PortalNavItem(
          icon: Icons.emergency_outlined,
          selectedIcon: Icons.emergency_rounded,
          label: 'Crisis Queue',
          badgeCount: openCrisis,
        ),
        _PortalNavItem(
          icon: Icons.calendar_month_outlined,
          selectedIcon: Icons.calendar_month_rounded,
          label: 'Lịch hẹn 1-1',
          badgeCount: pendingBookings,
        ),
        const _PortalNavItem(
          icon: Icons.schedule_outlined,
          selectedIcon: Icons.schedule_rounded,
          label: 'Lịch trực & Ca',
        ),
      ];
    }
    return const [
      _PortalNavItem(
        icon: Icons.manage_accounts_outlined,
        selectedIcon: Icons.manage_accounts_rounded,
        label: 'Tài khoản',
      ),
      _PortalNavItem(
        icon: Icons.tune_outlined,
        selectedIcon: Icons.tune_rounded,
        label: 'Policy & Hotline',
      ),
      _PortalNavItem(
        icon: Icons.receipt_long_outlined,
        selectedIcon: Icons.receipt_long_rounded,
        label: 'Nhật ký',
      ),
    ];
  }

  Future<void> _syncServer(ActorRole role, String staffId) async {
    final notifier = ref.read(mindCheckProvider.notifier);
    await notifier.refreshPortalDataFromServer(
      faculty: _facultyFilter,
      academicYear: _academicYearFilter,
      period: _periodFilter,
      activeCounselorId: role.isCounselor ? staffId : null,
    );
    if (role.isCounselor) {
      await notifier.refreshCrisisAlerts(counselorId: staffId);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Đã đồng bộ dữ liệu Cổng Nhà trường từ máy chủ!'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = ref.watch(mindCheckProvider);
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final role = _effectiveRole(appState);
    final roleStyle = PortalRoleStyle.of(role, isDark: isDark);
    final staffId = _activeStaffId(role, appState);
    if (_lastStaffId != null && _lastStaffId != staffId) {
      _sectionIndex = 0;
    }
    _lastStaffId = staffId;
    final navItems = _navItemsForRole(role, appState, staffId);
    final safeIndex = _sectionIndex.clamp(0, navItems.length - 1);
    final borderCol = isDark ? const Color(0xFF1F2D45) : AppColors.portalBorder;
    final surfaceCol = isDark ? const Color(0xFF0F172A) : Colors.white;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;
        final isExtendedSidebar = constraints.maxWidth >= 1180;
        final isCompact = constraints.maxWidth < 560;

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            backgroundColor: surfaceCol,
            foregroundColor: cs.onSurface,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            toolbarHeight: 60,
            titleSpacing: isCompact ? 12 : 18,
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(height: 1, color: borderCol),
            ),
            title: Row(
              children: [
                const RuriMascotAvatar(size: 32, radius: 9),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Rù Rì Portal • ${role.displayNameVi}',
                        style: TextStyle(
                          fontSize: isCompact ? 14 : 15.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                          color: cs.onSurface,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '$staffId • ${navItems[safeIndex].label}',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: cs.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              if (!isCompact) ...[
                Center(child: RoleBadge(role: role)),
                const SizedBox(width: 6),
              ],
              IconButton(
                visualDensity: isCompact
                    ? VisualDensity.compact
                    : VisualDensity.standard,
                constraints: isCompact
                    ? const BoxConstraints(minWidth: 34, minHeight: 34)
                    : null,
                padding: isCompact ? const EdgeInsets.all(6) : null,
                tooltip: isDark
                    ? 'Chuyển sang giao diện Sáng'
                    : 'Chuyển sang giao diện Tối',
                style: IconButton.styleFrom(
                  foregroundColor: cs.onSurfaceVariant,
                ),
                onPressed: () {
                  ref.read(mindCheckProvider.notifier).setThemeMode(
                        isDark ? ThemeMode.light : ThemeMode.dark,
                      );
                },
                icon: Icon(
                  isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                  size: 19,
                ),
              ),
              IconButton(
                visualDensity: isCompact
                    ? VisualDensity.compact
                    : VisualDensity.standard,
                constraints: isCompact
                    ? const BoxConstraints(minWidth: 34, minHeight: 34)
                    : null,
                padding: isCompact ? const EdgeInsets.all(6) : null,
                tooltip: 'Đồng bộ số liệu từ Máy chủ',
                style: IconButton.styleFrom(
                  foregroundColor: cs.onSurfaceVariant,
                ),
                onPressed: () => _syncServer(role, staffId),
                icon: const Icon(Icons.sync_rounded, size: 19),
              ),
              const SizedBox(width: 4),
              Padding(
                padding: EdgeInsets.only(right: isCompact ? 8 : 16),
                child: isCompact
                    ? IconButton(
                        visualDensity: VisualDensity.compact,
                        constraints:
                            const BoxConstraints(minWidth: 34, minHeight: 34),
                        padding: const EdgeInsets.all(6),
                        tooltip: 'Đăng xuất',
                        style: IconButton.styleFrom(
                          foregroundColor: cs.onSurface,
                          side: BorderSide(color: borderCol),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(9),
                          ),
                        ),
                        onPressed: widget.onSwitchToStudentApp,
                        icon: const Icon(Icons.logout_rounded, size: 18),
                      )
                    : OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          minimumSize: const Size(92, 34),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          foregroundColor: cs.onSurface,
                          side: BorderSide(color: borderCol),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: widget.onSwitchToStudentApp,
                        icon: const Icon(Icons.logout_rounded, size: 16),
                        label: const Text(
                          'Đăng xuất',
                          style: TextStyle(
                            fontSize: 12.2,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
              ),
            ],
          ),
          body: Row(
            children: [
              if (isWide)
                Container(
                  width: isExtendedSidebar ? 248 : 82,
                  decoration: BoxDecoration(
                    color: surfaceCol,
                    border: Border(right: BorderSide(color: borderCol)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (isExtendedSidebar)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 16, 14, 10),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: roleStyle.softBg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: roleStyle.accent.withValues(alpha: 0.22),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  roleStyle.icon,
                                  color: roleStyle.accent,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        roleStyle.workspaceLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                          color: roleStyle.accent,
                                        ),
                                      ),
                                      Text(
                                        'Tài khoản: $staffId',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: cs.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        const SizedBox(height: 12),
                      if (isExtendedSidebar)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                          child: Text(
                            'DANH MỤC',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ),
                      Expanded(
                        child: ListView.builder(
                          padding: EdgeInsets.symmetric(
                            horizontal: isExtendedSidebar ? 10 : 8,
                            vertical: 4,
                          ),
                          itemCount: navItems.length,
                          itemBuilder: (context, idx) {
                            final item = navItems[idx];
                            final selected = safeIndex == idx;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Material(
                                color: selected
                                    ? roleStyle.softBg
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: () =>
                                      setState(() => _sectionIndex = idx),
                                  child: Tooltip(
                                    message: isExtendedSidebar ? '' : item.label,
                                    child: Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: isExtendedSidebar ? 12 : 8,
                                        vertical: 11,
                                      ),
                                      child: isExtendedSidebar
                                          ? Row(
                                              children: [
                                                Icon(
                                                  selected
                                                      ? item.selectedIcon
                                                      : item.icon,
                                                  size: 19,
                                                  color: selected
                                                      ? roleStyle.accent
                                                      : cs.onSurfaceVariant,
                                                ),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Text(
                                                    item.label,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 13.2,
                                                      fontWeight: selected
                                                          ? FontWeight.w700
                                                          : FontWeight.w500,
                                                      color: selected
                                                          ? roleStyle.accent
                                                          : cs.onSurface,
                                                    ),
                                                  ),
                                                ),
                                                if (item.badgeCount > 0)
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 7,
                                                      vertical: 2,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: AppColors.riskHigh,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        999,
                                                      ),
                                                    ),
                                                    child: Text(
                                                      '${item.badgeCount}',
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            )
                                          : Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                item.badgeCount > 0
                                                    ? Badge(
                                                        backgroundColor:
                                                            AppColors.riskHigh,
                                                        label: Text(
                                                          '${item.badgeCount}',
                                                        ),
                                                        child: Icon(
                                                          selected
                                                              ? item
                                                                  .selectedIcon
                                                              : item.icon,
                                                          size: 20,
                                                          color: selected
                                                              ? roleStyle.accent
                                                              : cs
                                                                  .onSurfaceVariant,
                                                        ),
                                                      )
                                                    : Icon(
                                                        selected
                                                            ? item.selectedIcon
                                                            : item.icon,
                                                        size: 20,
                                                        color: selected
                                                            ? roleStyle.accent
                                                            : cs
                                                                .onSurfaceVariant,
                                                      ),
                                                const SizedBox(height: 3),
                                                Text(
                                                  item.label,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  textAlign: TextAlign.center,
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: selected
                                                        ? FontWeight.w700
                                                        : FontWeight.w500,
                                                    color: selected
                                                        ? roleStyle.accent
                                                        : cs.onSurfaceVariant,
                                                  ),
                                                ),
                                              ],
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      if (isExtendedSidebar)
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: cs.surfaceContainerHighest
                                  .withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: borderCol),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.verified_user_outlined,
                                  size: 16,
                                  color: cs.onSurfaceVariant,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Phân quyền tách biệt dữ liệu sinh viên',
                                    style: TextStyle(
                                      fontSize: 11,
                                      height: 1.35,
                                      color: cs.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1320),
                    child: ListView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: EdgeInsets.all(isCompact ? 12 : 20),
                      children: [
                        if (false)
                          // ignore: dead_code
                          _buildDevRoleSwitcherBar(role),
                        if (role.isStudentAffairs)
                          QlsvDashboardView(
                            activeStaffId: staffId,
                            activeSection: safeIndex,
                            facultyFilter: _facultyFilter,
                            academicYearFilter: _academicYearFilter,
                            periodFilter: _periodFilter,
                            onFacultyChanged: (v) {
                              setState(() => _facultyFilter = v);
                              _syncServer(role, staffId);
                            },
                            onYearChanged: (v) {
                              setState(() => _academicYearFilter = v);
                              _syncServer(role, staffId);
                            },
                            onPeriodChanged: (v) {
                              setState(() => _periodFilter = v);
                              _syncServer(role, staffId);
                            },
                          )
                        else if (role.isCounselor)
                          CounselorWorkspaceView(
                            effectiveRole: role,
                            currentStaffId: staffId,
                            activeSection: safeIndex,
                          )
                        else
                          AdminGovernanceView(
                            activeStaffId: staffId,
                            activeSection: safeIndex,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: isWide
              ? null
              : DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: borderCol)),
                  ),
                  child: NavigationBar(
                    backgroundColor: surfaceCol,
                    indicatorColor: roleStyle.softBg,
                    selectedIndex: safeIndex,
                    onDestinationSelected: (idx) =>
                        setState(() => _sectionIndex = idx),
                    destinations: navItems.map((item) {
                      Widget buildIcon(IconData ic, {bool active = false}) {
                        final iconWidget = Icon(
                          ic,
                          color:
                              active ? roleStyle.accent : cs.onSurfaceVariant,
                        );
                        if (item.badgeCount <= 0) return iconWidget;
                        return Badge(
                          backgroundColor: AppColors.riskHigh,
                          label: Text('${item.badgeCount}'),
                          child: iconWidget,
                        );
                      }

                      return NavigationDestination(
                        icon: buildIcon(item.icon),
                        selectedIcon:
                            buildIcon(item.selectedIcon, active: true),
                        label: item.label,
                      );
                    }).toList(),
                  ),
                ),
        );
      },
    );
  }

  Widget _buildDevRoleSwitcherBar(ActorRole activeRole) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Card(
        color: const Color(0xFFEFF6FF),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Chuyển nhanh vai trò (Dev):',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
              ),
              ChoiceChip(
                label: const Text('Phòng QLSV'),
                selected: activeRole == ActorRole.ctsv,
                onSelected: (_) => setState(() {
                  _fallbackRole = ActorRole.ctsv;
                  _sectionIndex = 0;
                }),
              ),
              ChoiceChip(
                label: const Text('Chuyên viên 1'),
                selected: activeRole == ActorRole.counselor1,
                onSelected: (_) => setState(() {
                  _fallbackRole = ActorRole.counselor1;
                  _sectionIndex = 0;
                }),
              ),
              ChoiceChip(
                label: const Text('Chuyên viên 2 (T25)'),
                selected: activeRole == ActorRole.counselor2,
                onSelected: (_) => setState(() {
                  _fallbackRole = ActorRole.counselor2;
                  _sectionIndex = 0;
                }),
              ),
              ChoiceChip(
                label: const Text('Quản trị viên'),
                selected: activeRole == ActorRole.admin,
                onSelected: (_) => setState(() {
                  _fallbackRole = ActorRole.admin;
                  _sectionIndex = 0;
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}