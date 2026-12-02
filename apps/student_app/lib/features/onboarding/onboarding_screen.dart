import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/state_provider.dart';
import '../../app/theme.dart';
import '../../core/widgets/ruri_stickers.dart';
import '../../shared/api_service.dart';
import '../../shared/models.dart';
import '../support/support_booking_screen.dart';

void showCompanionPersonalizationModal(BuildContext context, WidgetRef ref) {
  final pref = ref.read(mindCheckProvider).companionPref;
  final nameCtrl = TextEditingController(text: pref.nickname);
  String pronoun = '${pref.userPronoun} - ${pref.aiPronoun}';
  if (pronoun != 'bạn - mình' && pronoun != 'em - mình') {
    pronoun = 'bạn - mình';
  }
  String tone = pref.tone;

  showDialog(
    context: context,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.tune_rounded, color: AppColors.healingTeal),
                SizedBox(width: 8),
                Expanded(child: Text('Cá nhân hóa người bạn AI')),
              ],
            ),
            content: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Tên gọi của AI',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: pronoun,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Cách xưng hô',
                      prefixIcon: Icon(Icons.record_voice_over_outlined),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'bạn - mình',
                        child: Text('Gọi "bạn" — Xưng "mình"'),
                      ),
                      DropdownMenuItem(
                        value: 'em - mình',
                        child: Text('Gọi "em" — Xưng "mình"'),
                      ),
                    ],
                    onChanged: (v) => setModalState(() => pronoun = v!),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: tone,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Phong cách trò chuyện',
                      prefixIcon: Icon(Icons.auto_awesome_outlined),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'ấm áp, gần gũi',
                        child: Text('Ấm áp, gần gũi'),
                      ),
                      DropdownMenuItem(
                        value: 'nhẹ nhàng, khích lệ',
                        child: Text('Nhẹ nhàng, khích lệ'),
                      ),
                    ],
                    onChanged: (v) => setModalState(() => tone = v!),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Hủy'),
              ),
              FilledButton(
                onPressed: () {
                  final parts = pronoun.split(' - ');
                  ref
                      .read(mindCheckProvider.notifier)
                      .updateCompanionPreference(
                        CompanionPreference(
                          nickname: nameCtrl.text.trim().isEmpty
                              ? 'Rù Rì'
                              : nameCtrl.text.trim(),
                          userPronoun: parts[0],
                          aiPronoun: parts[1],
                          tone: tone,
                        ),
                      );
                  Navigator.pop(ctx);
                },
                child: const Text('Lưu thay đổi'),
              ),
            ],
          );
        },
      );
    },
  );
}

class OnboardingFlowScreen extends ConsumerStatefulWidget {
  final VoidCallback onOpenSchoolPortal;
  final VoidCallback? onOpenContaboConfig;

  const OnboardingFlowScreen({
    super.key,
    required this.onOpenSchoolPortal,
    this.onOpenContaboConfig,
  });

  @override
  ConsumerState<OnboardingFlowScreen> createState() =>
      _OnboardingFlowScreenState();
}

class _OnboardingFlowScreenState extends ConsumerState<OnboardingFlowScreen> {
  int _step = 0;
  // R2 & T02: Tuyệt đối không tích sẵn
  bool _policyChecked = false;
  bool _isFinishing = false;
  String? _stepError;

  EmergencyShareMode _shareMode = EmergencyShareMode.anonymousCode;
  final TextEditingController _emergencyContactCtrl = TextEditingController();
  final TextEditingController _nicknameCtrl =
      TextEditingController(text: 'Rù Rì');
  String _selectedPronoun = 'bạn - mình';
  String _selectedTone = 'ấm áp, gần gũi';

  @override
  void initState() {
    super.initState();
    final snap = ref.read(mindCheckProvider);
    _shareMode = snap.emergencyShareMode;
    final defaultContact = snap.emergencyContactInfo.isNotEmpty
        ? snap.emergencyContactInfo
        : (snap.userEmail ?? '');
    _emergencyContactCtrl.text = defaultContact;
    _nicknameCtrl.text = snap.companionPref.nickname;
    final p = '${snap.companionPref.userPronoun} - ${snap.companionPref.aiPronoun}';
    if (p == 'bạn - mình' || p == 'em - mình') {
      _selectedPronoun = p;
    }
    if (snap.companionPref.tone == 'ấm áp, gần gũi' ||
        snap.companionPref.tone == 'nhẹ nhàng, khích lệ') {
      _selectedTone = snap.companionPref.tone;
    }
  }

  @override
  void dispose() {
    _emergencyContactCtrl.dispose();
    _nicknameCtrl.dispose();
    super.dispose();
  }

  bool _validatePrivacyAndEmergencyStep() {
    if (!_policyChecked) {
      setState(() {
        _stepError =
            'Vui lòng xác nhận đã đọc và đồng ý Chính sách quyền riêng tư.';
      });
      return false;
    }
    if (_shareMode == EmergencyShareMode.identifiedEmergency) {
      final contact = _emergencyContactCtrl.text.trim();
      if (!MindCheckApiService.isValidContactInfo(contact)) {
        setState(() {
          _stepError =
              'Chế độ Định danh khẩn cấp cần SĐT hoặc Email hợp lệ để chuyên viên có thể liên hệ khi nguy cấp.';
        });
        return false;
      }
    }
    setState(() => _stepError = null);
    return true;
  }

  Future<void> _finishOnboarding() async {
    setState(() => _isFinishing = true);
    final parts = _selectedPronoun.split(' - ');
    final notifier = ref.read(mindCheckProvider.notifier);

    await notifier.completeStudentOnboarding(
      emergencyShareMode: _shareMode,
      emergencyContact: _emergencyContactCtrl.text.trim(),
    );

    notifier.updateCompanionPreference(
      CompanionPreference(
        nickname: _nicknameCtrl.text.trim().isEmpty
            ? 'Rù Rì'
            : _nicknameCtrl.text.trim(),
        userPronoun: parts[0],
        aiPronoun: parts[1],
        tone: _selectedTone,
      ),
    );

    if (mounted) {
      setState(() => _isFinishing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final userEmail = ref.watch(mindCheckProvider.select((s) => s.userEmail));

    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;
        final isCompact = screenWidth < 520;
        final isUltraCompact = screenWidth < 375;

        final isDark = Theme.of(context).brightness == Brightness.dark;
        final cs = Theme.of(context).colorScheme;

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            foregroundColor: cs.onSurface,
            surfaceTintColor: Colors.transparent,
            titleSpacing: isUltraCompact ? 8 : (isCompact ? 12 : 18),
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!isUltraCompact) ...[
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF1F3E3B)
                          : AppColors.healingTealSoft,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      Icons.spa_rounded,
                      color: cs.primary,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    'Thiết lập không gian Sinh viên',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: isUltraCompact ? 14 : 16,
                      color: cs.onSurface,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton.icon(
                style: TextButton.styleFrom(
                  backgroundColor: isDark
                      ? const Color(0xFF3E1820)
                      : const Color(0xFFFFEFEF),
                  shape: const StadiumBorder(),
                  padding: EdgeInsets.symmetric(
                    horizontal: isUltraCompact ? 8 : 10,
                    vertical: 5,
                  ),
                  minimumSize: const Size(44, 34),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const SafetySupportScreen(),
                  ),
                ),
                icon: const Icon(
                  Icons.emergency_rounded,
                  color: AppColors.riskHigh,
                  size: 16,
                ),
                label: Text(
                  isUltraCompact ? 'SOS' : 'Khẩn cấp 115',
                  style: TextStyle(
                    color: AppColors.riskHigh,
                    fontWeight: FontWeight.bold,
                    fontSize: isUltraCompact ? 11.8 : 12.5,
                  ),
                ),
              ),
              if (widget.onOpenContaboConfig != null)
                IconButton(
                  visualDensity: isCompact ? VisualDensity.compact : null,
                  tooltip: 'Cấu hình Máy chủ & AI API',
                  onPressed: widget.onOpenContaboConfig,
                  icon: Icon(
                    Icons.cloud_done_outlined,
                    color: cs.primary,
                    size: 20,
                  ),
                ),
              IconButton(
                visualDensity: isCompact ? VisualDensity.compact : null,
                tooltip: 'Quay lại Cổng đăng nhập',
                onPressed: widget.onOpenSchoolPortal,
                icon: const Icon(Icons.logout_rounded, size: 20),
              ),
            ],
          ),
          body: Center(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.all(isCompact ? 16 : 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  children: [
                    if (userEmail != null && userEmail.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF1F3E3B)
                              : AppColors.healingTealSoft,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          'Tài khoản: $userEmail • Bước ${_step + 1}/4',
                          style: TextStyle(
                            color: cs.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Row(
                      children: List.generate(4, (idx) {
                        final active = idx <= _step;
                        return Expanded(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            height: 6,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              color: active
                                  ? cs.primary
                                  : (isDark
                                      ? const Color(0xFF23373D)
                                      : AppColors.healingBorder),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF162428) : Colors.white,
                        borderRadius: BorderRadius.circular(AppRadius.xl),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF23373D)
                              : AppColors.healingBorder,
                        ),
                        boxShadow: AppShadows.softCard(isDark: isDark),
                      ),
                      padding: EdgeInsets.all(isCompact ? 20 : 28),
                      child: _buildStepBody(context),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStepBody(BuildContext context) {
    if (_step == 0) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RuriStickerView.byId('nhay_mat', size: 96, radius: 24),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.healingTealSoft,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: const Text(
              'Không gian chăm sóc sức khỏe tinh thần sinh viên',
              style: TextStyle(
                color: AppColors.healingTeal,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Chào mừng bạn đến với không gian đồng hành ấm áp & riêng tư',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: AppColors.slateText,
              height: 1.3,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          const Text(
            'Trò chuyện nhẹ nhàng theo liệu pháp nhận thức hành vi (CBT), theo dõi cảm xúc mỗi ngày, tự nguyện sàng lọc (PHQ-9, GAD-7, DASS-21) và đặt lịch cùng chuyên gia tâm lý của trường khi bạn cần.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.portalMutedText,
              height: 1.5,
              fontSize: 13.8,
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => setState(() => _step = 1),
              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
              label: const Text(
                'Bắt đầu thiết lập quyền riêng tư',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      );
    }

    if (_step == 1) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(child: RuriStickerView.byId('nham_nhi_tra', size: 74, radius: 20)),
          const SizedBox(height: 12),
          const Text(
            'Nguyên tắc đồng hành & Giới hạn của AI',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: AppColors.slateText,
            ),
          ),
          const SizedBox(height: 14),
          _buildInfoTile(
            Icons.chat_bubble_outline_rounded,
            'Lắng nghe CBT — Không chẩn đoán bệnh lý',
            'Bạn AI đồng hành không phán xét, giúp bạn bóc tách áp lực học tập và thi cử. AI không thay thế bác sĩ hay đưa ra chẩn đoán y khoa.',
          ),
          _buildInfoTile(
            Icons.memory_rounded,
            'Bạn toàn quyền kiểm soát trí nhớ AI',
            'AI chỉ ghi nhớ thông tin khi bạn bấm đồng ý từng mục. Bạn có thể sửa hoặc xóa sạch dữ liệu cá nhân bất cứ lúc nào.',
          ),
          _buildInfoTile(
            Icons.shield_outlined,
            'Tách biệt ranh giới dữ liệu Nhà trường',
            'Phòng QLSV chỉ xem thống kê ẩn danh toàn trường (k-Anonymity), tuyệt đối không đọc được đoạn chat hay kết quả sàng lọc của bạn.',
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: () => setState(() => _step = 0),
                child: const Text('Quay lại'),
              ),
              FilledButton(
                onPressed: () => setState(() => _step = 2),
                child: const Text('Tiếp tục: Quyền riêng tư'),
              ),
            ],
          ),
        ],
      );
    }

    if (_step == 2) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(child: RuriStickerView.byId('che_o', size: 74, radius: 20)),
          const SizedBox(height: 12),
          const Text(
            'Quyền riêng tư & Cơ chế bảo vệ khi khẩn cấp',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: AppColors.slateText,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Khi AI Chat hoặc bài Sàng lọc phát hiện dấu hiệu rủi ro cao, hệ thống luôn mở ngay màn hình hỗ trợ khẩn cấp (115 / 111) cho bạn và gửi cảnh báo đến Chuyên viên tâm lý trực ca theo chế độ bạn chọn bên dưới:',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.portalMutedText,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          _buildShareModeOption(
            mode: EmergencyShareMode.anonymousCode,
            icon: Icons.visibility_off_outlined,
            title: 'Chế độ Ẩn danh có mã ca (Khuyên dùng)',
            subtitle:
                'Chuyên viên tâm lý chỉ nhận mã ca (VD: CR-8A2F) và mức độ rủi ro, KHÔNG thấy tên, email hay SĐT của bạn.',
          ),
          const SizedBox(height: 10),
          _buildShareModeOption(
            mode: EmergencyShareMode.identifiedEmergency,
            icon: Icons.contact_phone_outlined,
            title: 'Chế độ Định danh khẩn cấp',
            subtitle:
                'Cho phép Chuyên viên tâm lý trực ca nhìn thấy SĐT/Email liên hệ để chủ động gọi hỗ trợ khi có tín hiệu nguy cấp.',
          ),
          if (_shareMode == EmergencyShareMode.identifiedEmergency) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _emergencyContactCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'SĐT hoặc Email liên hệ khi khẩn cấp',
                hintText: 'VD: 0912345678 hoặc sv@student.ctuet.edu.vn',
                prefixIcon: Icon(Icons.phone_in_talk_outlined),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
              color: AppColors.healingWarmSand,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.healingBorder),
            ),
            child: Material(
              color: Colors.transparent,
              child: CheckboxListTile(
                value: _policyChecked,
                onChanged: (v) {
                  setState(() {
                    _policyChecked = v ?? false;
                    if (_policyChecked) _stepError = null;
                  });
                },
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text(
                  'Tôi đã hiểu giới hạn của AI, đồng ý Chính sách quyền riêng tư và lựa chọn cơ chế bảo vệ khẩn cấp ở trên.',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: AppColors.slateText,
                  ),
                ),
              ),
            ),
          ),
          if (_stepError != null) ...[
            const SizedBox(height: 10),
            Text(
              _stepError!,
              style: const TextStyle(
                color: AppColors.riskHigh,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: () => setState(() {
                  _stepError = null;
                  _step = 1;
                }),
                child: const Text('Quay lại'),
              ),
              FilledButton(
                onPressed: () {
                  if (_validatePrivacyAndEmergencyStep()) {
                    setState(() => _step = 3);
                  }
                },
                child: const Text('Tiếp tục: Cá nhân hóa AI'),
              ),
            ],
          ),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(child: RuriStickerView.byId('lai_ten_lua', size: 74, radius: 20)),
        const SizedBox(height: 12),
        const Text(
          'Cá nhân hóa người bạn đồng hành AI',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: AppColors.slateText,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Bạn có thể đổi lại tên gọi và cách xưng hô này bất cứ lúc nào trên thanh công cụ.',
          style: TextStyle(fontSize: 12.5, color: AppColors.portalMutedText),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _nicknameCtrl,
          decoration: const InputDecoration(
            labelText: 'Đặt tên cho người bạn AI của bạn',
            prefixIcon: Icon(Icons.badge_outlined),
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _selectedPronoun,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Cách xưng hô bạn thấy thoải mái',
            prefixIcon: Icon(Icons.record_voice_over_outlined),
          ),
          items: const [
            DropdownMenuItem(
              value: 'bạn - mình',
              child: Text('Gọi "bạn" — Xưng "mình"'),
            ),
            DropdownMenuItem(
              value: 'em - mình',
              child: Text('Gọi "em" — Xưng "mình"'),
            ),
          ],
          onChanged: (v) => setState(() => _selectedPronoun = v!),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _selectedTone,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Phong cách lắng nghe',
            prefixIcon: Icon(Icons.auto_awesome_outlined),
          ),
          items: const [
            DropdownMenuItem(
              value: 'ấm áp, gần gũi',
              child: Text('Ấm áp, gần gũi'),
            ),
            DropdownMenuItem(
              value: 'nhẹ nhàng, khích lệ',
              child: Text('Nhẹ nhàng, khích lệ'),
            ),
          ],
          onChanged: (v) => setState(() => _selectedTone = v!),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.healingTealSoft,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.verified_user_rounded,
                color: AppColors.healingTeal,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Chế độ bảo vệ khẩn cấp đã chọn: ${_shareMode.displayLabel}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.healingTeal,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            TextButton(
              onPressed: _isFinishing ? null : () => setState(() => _step = 2),
              child: const Text('Quay lại'),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton.icon(
                onPressed: _isFinishing ? null : _finishOnboarding,
                icon: _isFinishing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check_circle_outline_rounded),
                label: const Text(
                  'Hoàn tất & Vào trò chuyện',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildShareModeOption({
    required EmergencyShareMode mode,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final selected = _shareMode == mode;
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.md),
      onTap: () => setState(() {
        _shareMode = mode;
        _stepError = null;
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? AppColors.healingTealSoft : Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: selected ? AppColors.healingTeal : AppColors.healingBorder,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: selected
                  ? AppColors.healingTeal
                  : AppColors.portalMutedText,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        icon,
                        size: 16,
                        color: selected
                            ? AppColors.healingTeal
                            : AppColors.slateText,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            color: selected
                                ? AppColors.healingTeal
                                : AppColors.slateText,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12.2,
                      color: AppColors.portalMutedText,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoTile(IconData icon, String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: AppColors.healingTealSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.healingTeal, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.slateText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12.8,
                    color: AppColors.portalMutedText,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}