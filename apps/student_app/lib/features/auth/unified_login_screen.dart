import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_models/models.dart';
import '../../app/state_provider.dart';
import '../../app/theme.dart';
import '../../core/providers/domain_providers.dart';

class UnifiedLoginScreen extends ConsumerStatefulWidget {
  final VoidCallback onOpenContaboConfig;
  final VoidCallback onOpenSafetySupport;

  const UnifiedLoginScreen({
    super.key,
    required this.onOpenContaboConfig,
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
  String _selectedFaculty = 'CNTT';
  String _selectedYear = 'Nam_2';

  static const List<String> _faculties = [
    'CNTT',
    'KINH_TE',
    'NGON_NGU',
    'CO_KHI',
  ];

  static const List<String> _years = ['Nam_1', 'Nam_2', 'Nam_3', 'Nam_4'];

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

  Future<void> _quickDevLogin(String identifier, String password) async {
    _identifierCtrl.text = identifier;
    _passwordCtrl.text = password;
    setState(() => _isSignupMode = false);
    await _submit();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authSessionProvider);
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 920;

    return Scaffold(
      backgroundColor: AppColors.healingCanvas,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(auth),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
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

  Widget _buildTopBar(AuthSessionSlice auth) {
    final envLabel = switch (auth.backendEnv) {
      BackendEnvironment.contaboSingapore => 'Contabo Cloud',
      BackendEnvironment.localFastApi => 'Local FastAPI',
      BackendEnvironment.offlineSimulated => 'Offline',
    };

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(color: AppColors.healingBorder),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.circle,
                    size: 8,
                    color: auth.backendEnv == BackendEnvironment.offlineSimulated
                        ? AppColors.riskMedium
                        : AppColors.riskLow,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    envLabel,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.slateText,
                    ),
                  ),
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: widget.onOpenSafetySupport,
                  icon: const Icon(
                    Icons.emergency_rounded,
                    color: AppColors.riskHigh,
                    size: 17,
                  ),
                  label: const Text(
                    'Hỗ trợ khẩn cấp 115 / 111',
                    style: TextStyle(
                      color: AppColors.riskHigh,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Cấu hình Máy chủ & Gemini AI API',
                  onPressed: widget.onOpenContaboConfig,
                  icon: const Icon(
                    Icons.cloud_done_outlined,
                    color: AppColors.healingTeal,
                    size: 20,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactBrandHeader() {
    return Column(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: AppColors.healingTeal,
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Icon(
            Icons.psychology_alt_rounded,
            color: Colors.white,
            size: 32,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        const Text(
          'MindCheck Campus',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w800,
            color: AppColors.slateText,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Cổng đăng nhập thống nhất cho Sinh viên & Hệ thống hỗ trợ Nhà trường',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: AppColors.portalMutedText),
        ),
      ],
    );
  }

  Widget _buildHeroPanel() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.healingTeal, AppColors.portalNavy],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.psychology_alt_rounded, color: Colors.white, size: 36),
              SizedBox(width: 12),
              Text(
                'MindCheck Campus',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          SizedBox(height: AppSpacing.lg),
          Text(
            'Không gian đồng hành sức khỏe tinh thần học đường an toàn & phân quyền chuẩn RBAC.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              height: 1.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: AppSpacing.xl),
          _HeroFeatureRow(
            icon: Icons.favorite_outline_rounded,
            title: 'Sinh viên (Mobile-first)',
            subtitle:
                'AI Companion định hướng CBT, nhật ký cảm xúc, sàng lọc tự nguyện & đặt lịch tư vấn.',
          ),
          SizedBox(height: AppSpacing.md),
          _HeroFeatureRow(
            icon: Icons.support_agent_rounded,
            title: 'Chuyên viên tư vấn tâm lý',
            subtitle:
                'Tiếp nhận hàng đợi cảnh báo rủi ro cao (Crisis Queue) & quản lý phiên tư vấn.',
          ),
          SizedBox(height: AppSpacing.md),
          _HeroFeatureRow(
            icon: Icons.bar_chart_rounded,
            title: 'Phòng QLSV & Quản trị viên',
            subtitle:
                'Thống kê xu hướng ẩn danh k-Anonymity, tách biệt tuyệt đối với dữ liệu cá nhân.',
          ),
        ],
      ),
    );
  }

  Widget _buildAuthCard() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.healingBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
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
                : 'Đăng nhập hệ thống',
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: AppColors.slateText,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _isSignupMode
                ? 'Sau khi đăng ký, bạn sẽ thiết lập Bạn AI & mức bảo mật cảnh báo.'
                : 'Hệ thống tự động nhận diện vai trò (Sinh viên, Phòng QLSV, Chuyên viên, Admin).',
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.portalMutedText,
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
                  : 'Email sinh viên hoặc Mã nhân sự',
              hintText: _isSignupMode
                  ? 'vd: sv@student.ctuet.edu.vn'
                  : 'vd: sv@student.ctuet.edu.vn hoặc counselor_01',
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
                labelText: 'Tên hiển thị / Biệt danh (tùy chọn)',
                prefixIcon: Icon(Icons.badge_outlined),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: 'Khoa'),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isDense: true,
                        isExpanded: true,
                        value: _selectedFaculty,
                        items: _faculties
                            .map((f) => DropdownMenuItem(
                                  value: f,
                                  child: Text(f),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _selectedFaculty = v);
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: 'Niên khóa'),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isDense: true,
                        isExpanded: true,
                        value: _selectedYear,
                        items: _years
                            .map((y) => DropdownMenuItem(
                                  value: y,
                                  child: Text(y),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _selectedYear = v);
                        },
                      ),
                    ),
                  ),
                ),
              ],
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
              _isSignupMode ? 'Đăng ký & Thiết lập ban đầu' : 'Đăng nhập',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
          ),
          if (!kProductionMode) ...[
            const SizedBox(height: AppSpacing.md),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text(
                'Tài khoản thử nghiệm 4 Actor (Dev/Demo)',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.portalMutedText,
                ),
              ),
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.school_outlined, size: 16),
                      label: const Text('Sinh viên'),
                      onPressed: () => _quickDevLogin(
                        'sv_demo@student.ctuet.edu.vn',
                        'MindCheck@2026',
                      ),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.analytics_outlined, size: 16),
                      label: const Text('Phòng QLSV'),
                      onPressed: () =>
                          _quickDevLogin('ctsv_01', 'MindCheck@2026'),
                    ),
                    ActionChip(
                      avatar:
                          const Icon(Icons.support_agent_outlined, size: 16),
                      label: const Text('Chuyên viên'),
                      onPressed: () =>
                          _quickDevLogin('counselor_01', 'MindCheck@2026'),
                    ),
                    ActionChip(
                      avatar: const Icon(
                        Icons.admin_panel_settings_outlined,
                        size: 16,
                      ),
                      label: const Text('Quản trị viên'),
                      onPressed: () =>
                          _quickDevLogin('admin_01', 'MindCheck@2026'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _HeroFeatureRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _HeroFeatureRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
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