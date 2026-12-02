import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/state_provider.dart';
import '../../app/theme.dart';
import '../../core/widgets/ux_components.dart';
import '../../shared/campus_catalog.dart';

class UnifiedLoginScreen extends ConsumerStatefulWidget {
  final VoidCallback? onOpenContaboConfig;
  final VoidCallback onOpenSafetySupport;

  const UnifiedLoginScreen({
    super.key,
    this.onOpenContaboConfig,
    required this.onOpenSafetySupport,
  });

  @override
  ConsumerState<UnifiedLoginScreen> createState() => _UnifiedLoginScreenState();
}

class _UnifiedLoginScreenState extends ConsumerState<UnifiedLoginScreen> {
  bool _isSignupMode = false;
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  String? _errorMessage;

  final _identifierCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _fullNameCtrl = TextEditingController();
  String _selectedFaculty = CampusCatalog.faculties.first.code;
  String _selectedYear = 'Nam_2';

  @override
  void dispose() {
    _identifierCtrl.dispose();
    _passwordCtrl.dispose();
    _fullNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final notifier = ref.read(mindCheckProvider.notifier);
    final UnifiedLoginOutcome outcome;

    if (_isSignupMode) {
      outcome = await notifier.signupStudentForGate(
        email: _identifierCtrl.text,
        password: _passwordCtrl.text,
        fullName: _fullNameCtrl.text,
        faculty: _selectedFaculty,
        academicYear: _selectedYear,
      );
    } else {
      outcome = await notifier.unifiedLogin(
        identifier: _identifierCtrl.text,
        password: _passwordCtrl.text,
      );
    }

    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
      if (!outcome.success) {
        _errorMessage = outcome.message;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 920;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.lg,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: isWide ? 1040 : 460),
                    child: isWide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(flex: 5, child: _buildHeroPanel()),
                              const SizedBox(width: AppSpacing.xxl),
                              Expanded(flex: 5, child: _buildAuthCard()),
                            ],
                          )
                        : Column(
                            children: [
                              _buildCompactBrandHeader(),
                              const SizedBox(height: AppSpacing.lg),
                              _buildAuthCard(),
                            ],
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF1F3E3B)
                        : AppColors.healingTealSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.school_rounded,
                    color: cs.primary,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    CampusCatalog.schoolShortName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            fit: FlexFit.loose,
            child: TextButton.icon(
              style: TextButton.styleFrom(
                backgroundColor: isDark
                    ? const Color(0xFF3E1820)
                    : const Color(0xFFFFEFEF),
                side: BorderSide(
                  color: isDark
                      ? const Color(0xFF7F2936)
                      : const Color(0xFFFECACA),
                ),
                shape: const StadiumBorder(),
                visualDensity: VisualDensity.compact,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              ),
              onPressed: widget.onOpenSafetySupport,
              icon: const Icon(
                Icons.emergency_rounded,
                color: AppColors.riskHigh,
                size: 15,
              ),
              label: const Text(
                'Hỗ trợ khẩn cấp 115 / 111',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.riskHigh,
                  fontWeight: FontWeight.w700,
                  fontSize: 11.8,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactBrandHeader() {
    final cs = Theme.of(context).colorScheme;
    return Column(
      children: [
        const RuriMascotAvatar(size: 78, radius: 24, showBorder: true),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Rù Rì',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: cs.onSurface,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Người bạn đồng hành sức khỏe tinh thần sinh viên & hỗ trợ học đường',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
        ),
      ],
    );
  }

  Widget _buildHeroPanel() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFF1A3636), Color(0xFF152429)]
              : const [AppColors.healingTealSoft, AppColors.healingWarmSand],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(
          color: isDark ? const Color(0xFF284D4C) : const Color(0xFFD0F0E7),
        ),
        boxShadow: AppShadows.softCard(isDark: isDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const RuriMascotAvatar(size: 56, radius: 18, showBorder: true),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Rù Rì',
                    style: TextStyle(
                      color: cs.onSurface,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  Text(
                    'Không gian dịu nhẹ cho sinh viên',
                    style: TextStyle(
                      color: cs.primary,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Không gian đồng hành sức khỏe tinh thần & học tập an toàn dành cho sinh viên và đội ngũ hỗ trợ nhà trường.',
            style: TextStyle(
              color: cs.onSurface,
              fontSize: 15.5,
              height: 1.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          _HeroFeatureRow(
            icon: Icons.favorite_outline_rounded,
            title: 'Dành cho Sinh viên',
            subtitle:
                'Trợ lý AI đa chủ đề, nhật ký cảm xúc hằng ngày, sàng lọc tự nguyện & đặt lịch chuyên gia.',
            isDark: isDark,
          ),
          const SizedBox(height: AppSpacing.md),
          _HeroFeatureRow(
            icon: Icons.support_agent_rounded,
            title: 'Phòng Tư vấn Tâm lý',
            subtitle:
                'Tiếp nhận hỗ trợ khẩn cấp kịp thời, quản lý lịch hẹn 1-1 và khung giờ trực chuyên môn.',
            isDark: isDark,
          ),
          const SizedBox(height: AppSpacing.md),
          _HeroFeatureRow(
            icon: Icons.bar_chart_rounded,
            title: 'Phòng Quản lý Sinh viên & Quản trị',
            subtitle:
                'Báo cáo xu hướng ẩn danh toàn trường, tách biệt hoàn toàn khỏi dữ liệu cá nhân sinh viên.',
            isDark: isDark,
          ),
        ],
      ),
    );
  }

  Widget _buildAuthCard() {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color ?? cs.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: isDark ? const Color(0xFF23373D) : AppColors.healingBorder,
        ),
        boxShadow: AppShadows.softCard(isDark: isDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment<bool>(
                value: false,
                label: Text('Đăng nhập'),
                icon: Icon(Icons.login_rounded, size: 17),
              ),
              ButtonSegment<bool>(
                value: true,
                label: Text('Đăng ký SV'),
                icon: Icon(Icons.person_add_alt_1_rounded, size: 17),
              ),
            ],
            selected: {_isSignupMode},
            onSelectionChanged: (sel) {
              setState(() {
                _isSignupMode = sel.first;
                _errorMessage = null;
              });
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            _isSignupMode
                ? 'Tạo tài khoản Sinh viên mới'
                : 'Đăng nhập Rù Rì',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: cs.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _isSignupMode
                ? 'Sử dụng email sinh viên ${CampusCatalog.studentEmailDomain} để đăng ký.'
                : 'Đăng nhập bằng email sinh viên hoặc mã tài khoản cán bộ nhà trường.',
            style: TextStyle(
              fontSize: 12.5,
              color: cs.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          TextField(
            controller: _identifierCtrl,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: _isSignupMode
                  ? 'Email sinh viên'
                  : 'Email sinh viên hoặc Mã cán bộ',
              hintText: _isSignupMode
                  ? 'vd: minhanh.cntt${CampusCatalog.studentEmailDomain}'
                  : 'vd: minhanh.cntt${CampusCatalog.studentEmailDomain}',
              prefixIcon: const Icon(Icons.person_outline_rounded),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _passwordCtrl,
            obscureText: _obscurePassword,
            textInputAction:
                _isSignupMode ? TextInputAction.next : TextInputAction.done,
            onSubmitted: (_) => _isSignupMode ? null : _submit(),
            decoration: InputDecoration(
              labelText: 'Mật khẩu',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
          ),
          if (_isSignupMode) ...[
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _fullNameCtrl,
              decoration: const InputDecoration(
                labelText: 'Họ và tên (tùy chọn)',
                prefixIcon: Icon(Icons.badge_outlined),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: _selectedFaculty,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Khoa trực thuộc',
                prefixIcon: Icon(Icons.account_balance_outlined),
              ),
              items: CampusCatalog.faculties
                  .map((f) => DropdownMenuItem(
                        value: f.code,
                        child: Text(
                          '${f.name} (${f.code})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _selectedFaculty = v);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: _selectedYear,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Niên khóa',
                prefixIcon: Icon(Icons.calendar_today_outlined),
              ),
              items: CampusCatalog.academicYears
                  .map((y) => DropdownMenuItem(
                        value: y.code,
                        child: Text(y.name),
                      ))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _selectedYear = v);
              },
            ),
          ],
          if (_errorMessage != null) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.riskHighBg,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Text(
                _errorMessage!,
                style: const TextStyle(
                  color: AppColors.riskHigh,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          FilledButton.icon(
            onPressed: _isSubmitting ? null : _submit,
            icon: _isSubmitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Icon(
                    _isSignupMode
                        ? Icons.arrow_forward_rounded
                        : Icons.lock_open_rounded,
                  ),
            label: Text(
              _isSignupMode ? 'Đăng ký tài khoản' : 'Đăng nhập',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(child: Divider(color: cs.outlineVariant)),
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    'hoặc',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: cs.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              Expanded(child: Divider(color: cs.outlineVariant)),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: _isSubmitting
                ? null
                : () {
                    ref
                        .read(mindCheckProvider.notifier)
                        .enterAnonymousGuestOnboarding();
                  },
            icon: const Icon(Icons.visibility_off_outlined),
            label: const Text(
              'Dùng thử ẩn danh ngay',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 16),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroFeatureRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isDark;

  const _HeroFeatureRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.isDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withValues(alpha: 0.12)
                : Colors.white.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: cs.primary, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: cs.onSurface,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  color: cs.onSurfaceVariant,
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}