import 'package:flutter/material.dart';
import 'core/widgets/responsive_layout.dart';
import 'core/widgets/ux_components.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/state_provider.dart';
import 'app/theme.dart';
import 'core/providers/domain_providers.dart';
import 'features/auth/unified_login_screen.dart';
import 'features/chat/chat_companion_screen.dart';
import 'features/mood_daily/mood_daily_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/school_portal/school_portal_screen.dart';
import 'features/screening/screening_screen.dart';
import 'features/settings/memory_settings_screen.dart';
import 'features/support/support_booking_screen.dart';
import 'shared/campus_catalog.dart';

export 'features/auth/unified_login_screen.dart';
export 'features/chat/chat_companion_screen.dart';
export 'features/mood_daily/mood_daily_screen.dart';
export 'features/onboarding/onboarding_screen.dart';
export 'features/school_portal/school_portal_screen.dart';
export 'features/screening/screening_screen.dart';
export 'features/settings/memory_settings_screen.dart';
export 'features/support/support_booking_screen.dart';

void main() {
  runApp(const ProviderScope(child: MindCheckCampusApp()));
}

class MindCheckCampusApp extends ConsumerWidget {
  const MindCheckCampusApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPortal = ref.watch(
      authSessionProvider.select((a) => a.isStaffAuthenticated),
    );
    final themeMode = ref.watch(
      mindCheckProvider.select((s) => s.themeMode),
    );

    return MaterialApp(
      builder: (context, child) => KeyboardDismissWrapper(
        child: child ?? const SizedBox.shrink(),
      ),
      title: 'Rù Rì',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: MindCheckUiPolish.enhance(
        isPortal ? MindCheckTheme.portalTheme : MindCheckTheme.studentTheme,
        isPortal: isPortal,
      ),
      darkTheme: MindCheckUiPolish.enhance(
        isPortal ? MindCheckTheme.portalDarkTheme : MindCheckTheme.studentDarkTheme,
        isPortal: isPortal,
      ),
      home: const RootWorkspaceSwitcher(),
      onGenerateRoute: (_) => MaterialPageRoute(
        builder: (_) => const RootWorkspaceSwitcher(),
      ),
      onUnknownRoute: (_) => MaterialPageRoute(
        builder: (_) => const RootWorkspaceSwitcher(),
      ),
    );
  }
}

class RootWorkspaceSwitcher extends ConsumerWidget {
  const RootWorkspaceSwitcher({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authSessionProvider);

    if (auth.isStaffAuthenticated) {
      return SchoolPortalShell(
        onSwitchToStudentApp: () {
          ref.read(mindCheckProvider.notifier).logoutAnyActor();
        },
      );
    }

    if (!auth.isStudentAuthenticated) {
      return UnifiedLoginScreen(
        onOpenSafetySupport: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const SafetySupportScreen()),
        ),
      );
    }

    if (!auth.hasAcceptedPrivacy) {
      return OnboardingFlowScreen(
        onOpenSchoolPortal: () {
          ref.read(mindCheckProvider.notifier).logoutAnyActor();
        },
      );
    }

    return StudentMainShell(
      onOpenSchoolPortal: () {
        ref.read(mindCheckProvider.notifier).logoutAnyActor();
      },
    );
  }
}

class StudentMainShell extends ConsumerStatefulWidget {
  final VoidCallback? onOpenSchoolPortal;
  const StudentMainShell({super.key, this.onOpenSchoolPortal});

  @override
  ConsumerState<StudentMainShell> createState() => _StudentMainShellState();
}

class _StudentMainShellState extends ConsumerState<StudentMainShell> {
  int _selectedIndex = 0;

  static const _navItems = [
    (
      label: 'Bạn AI',
      icon: Icons.chat_bubble_outline_rounded,
      activeIcon: Icons.chat_bubble_rounded,
    ),
    (
      label: 'Cảm xúc',
      icon: Icons.favorite_border_rounded,
      activeIcon: Icons.favorite_rounded,
    ),
    (
      label: 'Sàng lọc',
      icon: Icons.assignment_outlined,
      activeIcon: Icons.assignment_rounded,
    ),
    (
      label: 'Tư vấn',
      icon: Icons.support_agent_outlined,
      activeIcon: Icons.support_agent_rounded,
    ),
    (
      label: 'Cài đặt',
      icon: Icons.tune_outlined,
      activeIcon: Icons.tune_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authSessionProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cs = Theme.of(context).colorScheme;
    final pages = [
      StudentHomeAndChatScreen(
        onNavigateTab: (idx) => setState(() => _selectedIndex = idx),
      ),
      DailyAndMoodHubScreen(
        onOpenScreeningTab: () => setState(() => _selectedIndex = 2),
      ),
      VoluntaryScreeningHubScreen(
        onNavigateToBooking: () => setState(() => _selectedIndex = 3),
      ),
      const SupportAndCounselingHubScreen(),
      const KnowledgeMemorySettingsHubScreen(),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final useNavigationRail =
            !MindCheckBreakpoints.isMobile(constraints.maxWidth);
        final isCompactMobile = constraints.maxWidth < 460;
        final isUltraCompact = constraints.maxWidth < 375;
        final headerBg = isDark ? const Color(0xFF0F191C) : AppColors.healingCanvas;
        final borderCol = isDark ? const Color(0xFF23373D) : AppColors.healingBorder;

        return Scaffold(
          appBar: AppBar(
            backgroundColor: headerBg,
            foregroundColor: cs.onSurface,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            toolbarHeight: isCompactMobile ? 60 : 64,
            titleSpacing: isCompactMobile ? 14 : 20,
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(
                height: 1,
                color: borderCol.withValues(alpha: 0.7),
              ),
            ),
            title: Row(
              children: [
                const RuriMascotAvatar(
                  size: 38,
                  radius: 13,
                  showBorder: true,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        auth.companionNickname.trim() == 'Rù Rì'
                            ? 'Rù Rì • Đồng hành'
                            : 'Rù Rì • ${auth.companionNickname}',
                        style: TextStyle(
                          fontSize: isUltraCompact ? 14.5 : 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                          color: cs.onSurface,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 1),
                      Text(
                        auth.userEmail ?? CampusCatalog.schoolShortName,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: cs.onSurfaceVariant,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: IconButton(
                  style: IconButton.styleFrom(
                    backgroundColor: isDark
                        ? const Color(0xFF1A2D32)
                        : AppColors.healingTealSoft,
                    foregroundColor: isDark
                        ? const Color(0xFF5CE1CA)
                        : AppColors.healingTealDeep,
                    minimumSize: const Size(36, 36),
                    padding: const EdgeInsets.all(7),
                  ),
                  tooltip: 'Cá nhân hóa bạn AI',
                  onPressed: () =>
                      showCompanionPersonalizationModal(context, ref),
                  icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                ),
              ),
              Padding(
                padding: EdgeInsets.only(right: isCompactMobile ? 12 : 18),
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    backgroundColor: isDark
                        ? const Color(0xFF3E1820)
                        : const Color(0xFFFFEFEF),
                    foregroundColor: isDark
                        ? const Color(0xFFFFB4B4)
                        : AppColors.riskHigh,
                    side: BorderSide(
                      color: isDark
                          ? const Color(0xFF7F2936)
                          : const Color(0xFFFECACA),
                      width: 1,
                    ),
                    shape: const StadiumBorder(),
                    visualDensity: VisualDensity.compact,
                    minimumSize: Size(isCompactMobile ? 54 : 88, 36),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: EdgeInsets.symmetric(
                      horizontal: isUltraCompact ? 10 : 12,
                      vertical: 6,
                    ),
                  ),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SafetySupportScreen(),
                    ),
                  ),
                  icon: Icon(
                    Icons.emergency_rounded,
                    color: isDark
                        ? const Color(0xFFFF9B9B)
                        : AppColors.riskHigh,
                    size: 16,
                  ),
                  label: Text(
                    isCompactMobile ? 'SOS' : 'Khẩn cấp',
                    style: TextStyle(
                      color: isDark
                          ? const Color(0xFFFFB4B4)
                          : AppColors.riskHigh,
                      fontWeight: FontWeight.w800,
                      fontSize: 12.2,
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: useNavigationRail
              ? Row(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF142125)
                            : Colors.white,
                        border: Border(
                          right: BorderSide(color: borderCol, width: 1),
                        ),
                      ),
                      child: NavigationRail(
                        backgroundColor: Colors.transparent,
                        indicatorColor: isDark
                            ? const Color(0xFF21423F)
                            : AppColors.healingTealSoft,
                        selectedIconTheme: IconThemeData(
                          color: isDark
                              ? const Color(0xFF5CE1CA)
                              : AppColors.healingTealDeep,
                        ),
                        selectedLabelTextStyle: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: isDark
                              ? const Color(0xFF5CE1CA)
                              : AppColors.healingTealDeep,
                        ),
                        unselectedLabelTextStyle: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: cs.onSurfaceVariant,
                        ),
                        selectedIndex: _selectedIndex,
                        onDestinationSelected: (idx) =>
                            setState(() => _selectedIndex = idx),
                        labelType: NavigationRailLabelType.all,
                        leading: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          child: FloatingActionButton.small(
                            heroTag: 'new_chat_fab',
                            tooltip: 'Tạo cuộc trò chuyện mới',
                            backgroundColor: isDark
                                ? const Color(0xFF21423F)
                                : AppColors.healingTealSoft,
                            foregroundColor: isDark
                                ? const Color(0xFF5CE1CA)
                                : AppColors.healingTealDeep,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            onPressed: () {
                              ref
                                  .read(mindCheckProvider.notifier)
                                  .createNewChatSession();
                              setState(() => _selectedIndex = 0);
                            },
                            child: const Icon(Icons.add_comment_rounded, size: 19),
                          ),
                        ),
                        destinations: [
                          for (final item in _navItems)
                            NavigationRailDestination(
                              icon: Icon(item.icon),
                              selectedIcon: Icon(item.activeIcon),
                              label: Text(item.label),
                            ),
                        ],
                      ),
                    ),
                    Expanded(child: pages[_selectedIndex]),
                  ],
                )
              : pages[_selectedIndex],
          bottomNavigationBar: useNavigationRail
              ? null
              : _StudentFloatingPillNavBar(
                  selectedIndex: _selectedIndex,
                  onSelect: (idx) => setState(() => _selectedIndex = idx),
                  items: _navItems,
                ),
        );
      },
    );
  }
}

class _StudentFloatingPillNavBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final List<({String label, IconData icon, IconData activeIcon})> items;

  const _StudentFloatingPillNavBar({
    required this.selectedIndex,
    required this.onSelect,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cs = Theme.of(context).colorScheme;
    final bg = isDark ? const Color(0xFF162529) : Colors.white;
    final border = isDark ? const Color(0xFF263B42) : AppColors.healingBorder;
    final activePill = isDark
        ? const Color(0xFF20413E)
        : AppColors.healingTealSoft;
    final activeFg = isDark
        ? const Color(0xFF63E6D1)
        : AppColors.healingTealDeep;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
        child: Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: border, width: 1),
            boxShadow: AppShadows.floatingNav(isDark: isDark),
          ),
          child: Row(
            children: [
              for (int i = 0; i < items.length; i++)
                Expanded(
                  child: _FloatingNavTabItem(
                    label: items[i].label,
                    icon: items[i].icon,
                    activeIcon: items[i].activeIcon,
                    selected: selectedIndex == i,
                    activePillColor: activePill,
                    activeForeground: activeFg,
                    inactiveForeground: cs.onSurfaceVariant,
                    onTap: () => onSelect(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FloatingNavTabItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool selected;
  final Color activePillColor;
  final Color activeForeground;
  final Color inactiveForeground;
  final VoidCallback onTap;

  const _FloatingNavTabItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.selected,
    required this.activePillColor,
    required this.activeForeground,
    required this.inactiveForeground,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
          decoration: BoxDecoration(
            color: selected ? activePillColor : Colors.transparent,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                selected ? activeIcon : icon,
                size: 20,
                color: selected ? activeForeground : inactiveForeground,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                  color: selected ? activeForeground : inactiveForeground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}