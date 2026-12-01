import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/state_provider.dart';
import '../../app/theme.dart';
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
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.school_rounded,
                color: AppColors.healingTeal,
                size: 20,
              ),
              SizedBox(width: 6),
              Text(
                CampusCatalog.schoolShortName,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.slateText,
                ),
              ),
            ],
          ),
          const Spacer(),
          TextButton.icon(
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 10),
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
        ],
      ),
    );
  }

  Widget _buildCompactBrandHeader() {
    return Column(
      children: [
        Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            color: AppColors.healingTeal,
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Icon(
            Icons.psychology_alt_rounded,
            color: Colors.white,
            size: 34,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        const Text(
          'MindCheck Campus',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: AppColors.slateText,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Nền tảng đồng hành sức khỏe tinh thần sinh viên & hỗ trợ học đường',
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
            'Không gian đồng hành sức khỏe tinh thần & học tập an toàn dành cho sinh viên và đội ngũ hỗ trợ nhà trường.',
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
            title: 'Dành cho Sinh viên',
            subtitle:
                'Trợ lý AI đa chủ đề, nhật ký cảm xúc hằng ngày, sàng lọc tự nguyện & đặt lịch chuyên gia.',
          ),
          SizedBox(height: AppSpacing.md),
          _HeroFeatureRow(
            icon: Icons.support_agent_rounded,
            title: 'Phòng Tư vấn Tâm lý',
            subtitle:
                'Tiếp nhận hỗ trợ khẩn cấp kịp thời, quản lý lịch hẹn 1-1 và khung giờ trực chuyên môn.',
          ),
          SizedBox(height: AppSpacing.md),
          _HeroFeatureRow(
            icon: Icons.bar_chart_rounded,
            title: 'Phòng Quản lý Sinh viên & Quản trị',
            subtitle:
                'Báo cáo xu hướng ẩn danh toàn trường, tách biệt hoàn toàn khỏi dữ liệu cá nhân sinh viên.',
          ),
        ],
      ),
    );
  }

  Widget _buildAuthCard() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color ?? Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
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
                : 'Đăng nhập MindCheck Campus',
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: AppColors.slateText,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _isSignupMode
                ? 'Sử dụng email sinh viên ${CampusCatalog.studentEmailDomain} để đăng ký.'
                : 'Đăng nhập bằng email sinh viên hoặc mã tài khoản cán bộ nhà trường.',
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