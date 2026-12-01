import 'package:flutter/material.dart';
import 'core/widgets/responsive_layout.dart';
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
      title: 'MindCheck Campus',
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

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Đăng xuất tài khoản'),
        content: const Text(
          'Bạn có chắc muốn đăng xuất khỏi MindCheck Campus?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Ở lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await ref.read(mindCheckProvider.notifier).logoutAnyActor();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authSessionProvider);
    final pages = [
      StudentHomeAndChatScreen(
        onNavigateTab: (idx) => setState(() => _selectedIndex = idx),
      ),
      const DailyAndMoodHubScreen(),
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

        return Scaffold(
          appBar: AppBar(
            backgroundColor: AppColors.healingTeal,
            foregroundColor: Colors.white,
            titleSpacing: isCompactMobile ? 10 : 16,
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.psychology_alt_rounded, size: 20),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'MindCheck • ${auth.companionNickname}',
                        style: TextStyle(
                          fontSize: isUltraCompact ? 14 : 15.5,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        auth.userEmail ?? CampusCatalog.schoolShortName,
                        style: const TextStyle(
                          fontSize: 10.5,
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
              IconButton(
                visualDensity: isCompactMobile
                    ? VisualDensity.compact
                    : VisualDensity.standard,
                constraints: isCompactMobile
                    ? const BoxConstraints(minWidth: 34, minHeight: 34)
                    : null,
                padding: isCompactMobile ? const EdgeInsets.all(6) : null,
                tooltip: 'Cá nhân hóa bạn AI',
                onPressed: () =>
                    showCompanionPersonalizationModal(context, ref),
                icon: const Icon(Icons.tune_rounded, size: 20),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  visualDensity: isCompactMobile
                      ? VisualDensity.compact
                      : VisualDensity.standard,
                  minimumSize: isCompactMobile ? const Size(44, 34) : null,
                  tapTargetSize: isCompactMobile
                      ? MaterialTapTargetSize.shrinkWrap
                      : null,
                  padding:
                      EdgeInsets.symmetric(horizontal: isUltraCompact ? 6 : 10),
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const SafetySupportScreen(),
                  ),
                ),
                icon: const Icon(
                  Icons.emergency_rounded,
                  color: Colors.amberAccent,
                  size: 17,
                ),
                label: Text(
                  isCompactMobile ? 'SOS' : 'Khẩn cấp',
                  style: const TextStyle(
                    color: Colors.amberAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 12.5,
                  ),
                ),
              ),
              IconButton(
                visualDensity: isCompactMobile
                    ? VisualDensity.compact
                    : VisualDensity.standard,
                constraints: isCompactMobile
                    ? const BoxConstraints(minWidth: 34, minHeight: 34)
                    : null,
                padding: isCompactMobile ? const EdgeInsets.all(6) : null,
                tooltip: 'Đăng xuất',
                onPressed: _confirmLogout,
                icon: const Icon(Icons.logout_rounded, size: 20),
              ),
            ],
          ),
          body: useNavigationRail
              ? Row(
                  children: [
                    NavigationRail(
                      backgroundColor: Theme.of(context).colorScheme.surface,
                      selectedIndex: _selectedIndex,
                      onDestinationSelected: (idx) =>
                          setState(() => _selectedIndex = idx),
                      labelType: NavigationRailLabelType.all,
                      leading: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: FloatingActionButton.small(
                          heroTag: 'new_chat_fab',
                          tooltip: 'Tạo cuộc trò chuyện mới',
                          backgroundColor: AppColors.healingTealSoft,
                          foregroundColor: AppColors.healingTeal,
                          elevation: 0,
                          onPressed: () {
                            ref
                                .read(mindCheckProvider.notifier)
                                .createNewChatSession();
                            setState(() => _selectedIndex = 0);
                          },
                          child: const Icon(Icons.add_comment_outlined),
                        ),
                      ),
                      destinations: const [
                        NavigationRailDestination(
                          icon: Icon(Icons.chat_bubble_outline_rounded),
                          selectedIcon: Icon(Icons.chat_bubble_rounded),
                          label: Text('Bạn AI'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.mood_outlined),
                          selectedIcon: Icon(Icons.mood_rounded),
                          label: Text('Cảm xúc'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.assignment_outlined),
                          selectedIcon: Icon(Icons.assignment_rounded),
                          label: Text('Sàng lọc'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.support_agent_outlined),
                          selectedIcon: Icon(Icons.support_agent_rounded),
                          label: Text('Tư vấn'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.memory_outlined),
                          selectedIcon: Icon(Icons.memory_rounded),
                          label: Text('Cài đặt'),
                        ),
                      ],
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(child: pages[_selectedIndex]),
                  ],
                )
              : pages[_selectedIndex],
          bottomNavigationBar: useNavigationRail
              ? null
              : CenteredDesktopNavBar(child: NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (idx) =>
                      setState(() => _selectedIndex = idx),
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.chat_bubble_outline_rounded),
                      selectedIcon: Icon(Icons.chat_bubble_rounded),
                      label: 'Bạn AI',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.mood_outlined),
                      selectedIcon: Icon(Icons.mood_rounded),
                      label: 'Cảm xúc',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.assignment_outlined),
                      selectedIcon: Icon(Icons.assignment_rounded),
                      label: 'Sàng lọc',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.support_agent_outlined),
                      selectedIcon: Icon(Icons.support_agent_rounded),
                      label: 'Tư vấn',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.memory_outlined),
                      selectedIcon: Icon(Icons.memory_rounded),
                      label: 'Cài đặt',
                    ),
                  ],
                )),
        );
      },
    );
  }
}