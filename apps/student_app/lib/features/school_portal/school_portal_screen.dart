import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/state_provider.dart';
import '../../app/theme.dart';
import '../../core/widgets/mindcheck_widgets.dart';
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
          label: 'Cảnh báo khẩn',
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
        label: 'Chính sách',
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
    final role = _effectiveRole(appState);
    final staffId = _activeStaffId(role, appState);
    final navItems = _navItemsForRole(role, appState, staffId);
    final safeIndex = _sectionIndex.clamp(0, navItems.length - 1);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;
        final isCompact = constraints.maxWidth < 560;

        return Scaffold(
          backgroundColor: AppColors.portalCanvas,
          appBar: AppBar(
            backgroundColor: AppColors.portalSlateDark,
            foregroundColor: Colors.white,
            titleSpacing: isCompact ? 10 : 16,
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.domain_verification_rounded, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'MindCheck Portal • ${role.displayNameVi}',
                        style: TextStyle(
                          fontSize: isCompact ? 14 : 16,
                          fontWeight: FontWeight.w800,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Phiên nhân sự: $staffId • Bảo vệ RBAC 2 vùng dữ liệu',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.white70,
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
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: RoleBadge(role: role),
                ),
                const SizedBox(width: 8),
              ],
              IconButton(
                tooltip: 'Đồng bộ số liệu từ Máy chủ',
                onPressed: () => _syncServer(role, staffId),
                icon: const Icon(Icons.sync_rounded),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                onPressed: widget.onSwitchToStudentApp,
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: Text(isCompact ? 'Thoát' : 'Đăng xuất'),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: Row(
            children: [
              if (isWide)
                NavigationRail(
                  extended: constraints.maxWidth >= 1220,
                  backgroundColor: Colors.white,
                  selectedIndex: safeIndex,
                  onDestinationSelected: (idx) =>
                      setState(() => _sectionIndex = idx),
                  destinations: navItems.map((item) {
                    Widget buildIcon(IconData ic) {
                      if (item.badgeCount <= 0) return Icon(ic);
                      return Badge(
                        backgroundColor: AppColors.riskHigh,
                        label: Text('${item.badgeCount}'),
                        child: Icon(ic),
                      );
                    }

                    return NavigationRailDestination(
                      icon: buildIcon(item.icon),
                      selectedIcon: buildIcon(item.selectedIcon),
                      label: Text(item.label),
                    );
                  }).toList(),
                ),
              if (isWide) const VerticalDivider(width: 1),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1320),
                    child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: EdgeInsets.all(isCompact ? 12 : 20),
                      children: [
                        if (false)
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
              : NavigationBar(
                  backgroundColor: Colors.white,
                  selectedIndex: safeIndex,
                  onDestinationSelected: (idx) =>
                      setState(() => _sectionIndex = idx),
                  destinations: navItems.map((item) {
                    Widget buildIcon(IconData ic) {
                      if (item.badgeCount <= 0) return Icon(ic);
                      return Badge(
                        backgroundColor: AppColors.riskHigh,
                        label: Text('${item.badgeCount}'),
                        child: Icon(ic),
                      );
                    }

                    return NavigationDestination(
                      icon: buildIcon(item.icon),
                      selectedIcon: buildIcon(item.selectedIcon),
                      label: item.label,
                    );
                  }).toList(),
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