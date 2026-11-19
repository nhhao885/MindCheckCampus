import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/state_provider.dart';
import '../../app/theme.dart';
import '../../shared/api_service.dart';
import '../../shared/models.dart';

class KnowledgeMemorySettingsHubScreen extends ConsumerStatefulWidget {
  const KnowledgeMemorySettingsHubScreen({super.key});

  @override
  ConsumerState<KnowledgeMemorySettingsHubScreen> createState() =>
      _KnowledgeMemorySettingsHubScreenState();
}

class _KnowledgeMemorySettingsHubScreenState
    extends ConsumerState<KnowledgeMemorySettingsHubScreen> {
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();
  final TextEditingController _newMemoryCtrl = TextEditingController();
  final TextEditingController _searchMemoryCtrl = TextEditingController();
  final TextEditingController _emergencyContactCtrl = TextEditingController();

  String _searchQuery = '';
  String _articleCategoryFilter = 'ALL';
  String _selectedFaculty = 'CNTT';
  String _selectedYear = 'Nam_2';
  String _accountMode = 'LINK'; // 'LINK' hoặc 'LOGIN'
  EmergencyShareMode _draftShareMode = EmergencyShareMode.anonymousCode;

  // R2 & T02: Tuyệt đối không mặc định tích sẵn (pre-checked)
  bool _consentManualMemory = false;
  bool _consentLinkGuest = false;

  @override
  void initState() {
    super.initState();
    final snap = ref.read(mindCheckProvider);
    _draftShareMode = snap.emergencyShareMode;
    _emergencyContactCtrl.text = snap.emergencyContactInfo.isNotEmpty
        ? snap.emergencyContactInfo
        : (snap.userEmail ?? '');
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _newMemoryCtrl.dispose();
    _searchMemoryCtrl.dispose();
    _emergencyContactCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveEmergencySettings() async {
    final contact = _emergencyContactCtrl.text.trim();
    if (_draftShareMode == EmergencyShareMode.identifiedEmergency &&
        !MindCheckApiService.isValidContactInfo(contact)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Vui lòng nhập SĐT hoặc Email liên hệ hợp lệ khi bật chế độ Định danh khẩn cấp.',
          ),
        ),
      );
      return;
    }
    await ref.read(mindCheckProvider.notifier).updateEmergencyPreference(
          shareMode: _draftShareMode,
          emergencyContact: contact,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Đã cập nhật cơ chế bảo vệ khẩn cấp: ${_draftShareMode.displayLabel}.',
        ),
      ),
    );
  }

  Future<void> _pickReminderTime(
    BuildContext context,
    NotificationPreference currentPref,
  ) async {
    final parts = currentPref.reminderTime.split(':');
    final initHour = parts.isNotEmpty ? (int.tryParse(parts[0]) ?? 20) : 20;
    final initMin = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initHour, minute: initMin),
      helpText: 'Chọn giờ nhắc check-in cảm xúc hằng ngày',
    );
    if (picked == null || !mounted) return;
    final hh = picked.hour.toString().padLeft(2, '0');
    final mm = picked.minute.toString().padLeft(2, '0');
    ref.read(mindCheckProvider.notifier).updateNotificationPreference(
          currentPref.copyWith(reminderTime: '$hh:$mm'),
        );
  }

  void _showConfirmEraseDataDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppColors.riskHigh),
            SizedBox(width: 8),
            Expanded(
              child: Text('Xác nhận xóa toàn bộ dữ liệu cá nhân (F06)'),
            ),
          ],
        ),
        content: const Text(
          'Hành động này sẽ thu hồi toàn bộ sự đồng ý trước đây và xóa vĩnh viễn lịch sử trò chuyện AI, trí nhớ đã duyệt, nhật ký cảm xúc và kết quả sàng lọc của bạn trên cả thiết bị và máy chủ.\n\nBạn có chắc chắn muốn tiếp tục không?',
          style: TextStyle(height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: AppColors.riskHigh),
            onPressed: () {
              Navigator.pop(ctx);
              ref
                  .read(mindCheckProvider.notifier)
                  .revokeConsentOrRequestDataAction(
                    'Yêu cầu xóa toàn bộ dữ liệu cá nhân',
                  );
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Đã xóa sạch dữ liệu cá nhân & thu hồi đồng ý (F06, T32).',
                  ),
                ),
              );
            },
            icon: const Icon(Icons.delete_forever_rounded, size: 18),
            label: const Text('Xác nhận xóa vĩnh viễn'),
          ),
        ],
      ),
    );
  }

  void _submitManualMemory() {
    final raw = _newMemoryCtrl.text.trim();
    if (raw.isEmpty) return;
    if (!_consentManualMemory) {
      ref
          .read(mindCheckProvider.notifier)
          .addManualApprovedMemory(raw, consentAccepted: false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Vui lòng tích chọn đồng ý cho phép AI ghi nhớ thông tin trước khi lưu (R2, F10).',
          ),
        ),
      );
      return;
    }
    final saved = ref
        .read(mindCheckProvider.notifier)
        .addManualApprovedMemory(raw, consentAccepted: true);
    if (saved) {
      _newMemoryCtrl.clear();
      setState(() => _consentManualMemory = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã thêm mục trí nhớ mới vào hồ sơ đồng hành AI.'),
        ),
      );
    }
  }

  void _showEditMemoryDialog(ApprovedMemory memory) {
    final editCtrl = TextEditingController(text: memory.text);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Chỉnh sửa nội dung Trí nhớ AI'),
        content: TextField(
          controller: editCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Nội dung AI sẽ ghi nhớ',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () {
              ref
                  .read(mindCheckProvider.notifier)
                  .editApprovedMemory(memory.memoryId, editCtrl.text);
              Navigator.pop(ctx);
            },
            child: const Text('Lưu cập nhật'),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$d/$m • $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final appState = ref.watch(mindCheckProvider);
    final filteredMemories = appState.memories
        .where(
          (m) =>
              _searchQuery.isEmpty ||
              m.text.toLowerCase().contains(_searchQuery.toLowerCase()),
        )
        .toList();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // 1. Quản lý Trí nhớ AI (S28)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.healingTealSoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.memory_rounded,
                            color: AppColors.healingTeal,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Trí nhớ AI đã được bạn chấp thuận (S28)',
                            style: TextStyle(
                              fontSize: 17.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.slateText,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.healingTealSoft,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text(
                            '${appState.memories.length} mục',
                            style: const TextStyle(
                              color: AppColors.healingTeal,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Bạn có toàn quyền thêm thủ công, tìm kiếm, chỉnh sửa hoặc xóa bất kỳ thông tin nào Bạn AI đang ghi nhớ.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.portalMutedText,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _newMemoryCtrl,
                            decoration: const InputDecoration(
                              hintText:
                                  'Thêm ghi nhớ mới (VD: Đang ôn thi Giải tích)...',
                              isDense: true,
                            ),
                            onSubmitted: (_) => _submitManualMemory(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.icon(
                          onPressed: _submitManualMemory,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Thêm'),
                        ),
                      ],
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: _consentManualMemory,
                      onChanged: (v) =>
                          setState(() => _consentManualMemory = v ?? false),
                      title: const Text(
                        'Tôi đồng ý cho phép AI ghi nhớ thông tin này cho các cuộc trò chuyện sau (F10).',
                        style: TextStyle(fontSize: 12.5),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _searchMemoryCtrl,
                      onChanged: (v) => setState(() => _searchQuery = v.trim()),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        hintText: 'Tìm kiếm nhanh trong bộ nhớ AI...',
                        isDense: true,
                        suffixIcon: _searchQuery.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () {
                                  _searchMemoryCtrl.clear();
                                  setState(() => _searchQuery = '');
                                },
                              ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (filteredMemories.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.healingCanvas,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          _searchQuery.isEmpty
                              ? 'Danh sách trống — AI hiện chưa lưu thông tin dài hạn nào về bạn.'
                              : 'Không tìm thấy mục ghi nhớ nào khớp từ khóa "$_searchQuery".',
                          style: const TextStyle(
                            color: AppColors.portalMutedText,
                            fontSize: 13,
                          ),
                        ),
                      )
                    else
                      ...filteredMemories.map(
                        (m) => Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: AppColors.healingCanvas,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.healingBorder),
                          ),
                          child: ListTile(
                            leading: const Icon(
                              Icons.bookmark_added_rounded,
                              color: AppColors.healingTeal,
                            ),
                            title: Text(
                              m.text,
                              style: const TextStyle(
                                fontSize: 13.8,
                                color: AppColors.slateText,
                              ),
                            ),
                            subtitle: Text(
                              'Cập nhật: ${_formatDate(m.updatedAt)}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.portalMutedText,
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Chỉnh sửa',
                                  icon: const Icon(Icons.edit_outlined),
                                  onPressed: () => _showEditMemoryDialog(m),
                                ),
                                IconButton(
                                  tooltip: 'Xóa khỏi bộ nhớ AI',
                                  icon: const Icon(
                                    Icons.delete_forever,
                                    color: AppColors.riskHigh,
                                  ),
                                  onPressed: () => ref
                                      .read(mindCheckProvider.notifier)
                                      .deleteApprovedMemory(m.memoryId),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // 2. Cài đặt Bảo vệ & Chia sẻ Cảnh báo Khẩn cấp (7C)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.riskMediumBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.health_and_safety_outlined,
                            color: AppColors.riskMedium,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Cơ chế Bảo vệ & Cảnh báo Khẩn cấp (7C)',
                            style: TextStyle(
                              fontSize: 17.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.slateText,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Kiểm soát thông tin được gửi tới Chuyên viên tâm lý trực ca khi AI Chat hoặc bài Sàng lọc phát hiện dấu hiệu nguy cấp. Phòng QLSV luôn chỉ thấy số liệu tổng hợp ẩn danh.',
                      style: TextStyle(
                        fontSize: 12.8,
                        color: AppColors.portalMutedText,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<EmergencyShareMode>(
                      segments: const [
                        ButtonSegment<EmergencyShareMode>(
                          value: EmergencyShareMode.anonymousCode,
                          icon: Icon(Icons.visibility_off_outlined, size: 17),
                          label: Text('Ẩn danh có mã ca'),
                        ),
                        ButtonSegment<EmergencyShareMode>(
                          value: EmergencyShareMode.identifiedEmergency,
                          icon: Icon(Icons.contact_phone_outlined, size: 17),
                          label: Text('Định danh khẩn cấp'),
                        ),
                      ],
                      selected: {_draftShareMode},
                      onSelectionChanged: (sel) =>
                          setState(() => _draftShareMode = sel.first),
                    ),
                    if (_draftShareMode ==
                        EmergencyShareMode.identifiedEmergency) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: _emergencyContactCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'SĐT hoặc Email liên hệ khẩn cấp',
                          hintText: 'VD: 0912345678 hoặc sv@student.ctuet.edu.vn',
                          prefixIcon: Icon(Icons.phone_in_talk_outlined),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Đang áp dụng: ${appState.emergencyShareMode.displayLabel}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.healingTeal,
                            ),
                          ),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: _saveEmergencySettings,
                          icon: const Icon(Icons.save_outlined, size: 17),
                          label: const Text('Lưu cài đặt bảo vệ'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // 3. Thư viện Kiến thức (S25)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Thư viện Kiến thức Chăm sóc Sức khỏe Tinh thần (S25)',
                      style: TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.slateText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          'ALL',
                          ...appState.articles.map((a) => a.category).toSet(),
                        ].map((cat) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              visualDensity: VisualDensity.compact,
                              label: Text(
                                cat == 'ALL' ? 'Tất cả chủ đề' : cat,
                                style: const TextStyle(fontSize: 12),
                              ),
                              selected: _articleCategoryFilter == cat,
                              onSelected: (_) =>
                                  setState(() => _articleCategoryFilter = cat),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 6),
                    ...appState.articles
                        .where(
                          (art) =>
                              _articleCategoryFilter == 'ALL' ||
                              art.category == _articleCategoryFilter,
                        )
                        .map(
                          (art) => ExpansionTile(
                            title: Text(
                              art.title,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              '${art.category} • Nguồn: ${art.verifiedSource}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(12),
                                child: Text(
                                  art.content,
                                  style: const TextStyle(height: 1.48),
                                ),
                              ),
                            ],
                          ),
                        ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // 4. Lời nhắc đồng hành (S29)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Lời nhắc đồng hành & Giờ yên tĩnh (S29)',
                      style: TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.slateText,
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'Nhắc nhở check-in cảm xúc nhẹ nhàng (${appState.notificationPref.reminderTime})',
                      ),
                      subtitle: Text(
                        'Khung giờ yên tĩnh không làm phiền: ${appState.notificationPref.quietHours}',
                      ),
                      value: appState.notificationPref.enabled,
                      onChanged: (v) => ref
                          .read(mindCheckProvider.notifier)
                          .updateNotificationPreference(
                            appState.notificationPref.copyWith(enabled: v),
                          ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () => _pickReminderTime(
                          context,
                          appState.notificationPref,
                        ),
                        icon: const Icon(Icons.access_time_rounded, size: 16),
                        label: Text(
                          'Đổi giờ nhắc (${appState.notificationPref.reminderTime})',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Ẩn nội dung nhạy cảm trên màn hình khóa điện thoại',
                      ),
                      value:
                          appState.notificationPref.hideSensitiveOnLockScreen,
                      onChanged: (v) => ref
                          .read(mindCheckProvider.notifier)
                          .updateNotificationPreference(
                            appState.notificationPref
                                .copyWith(hideSensitiveOnLockScreen: v),
                          ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // 5. Tài khoản & Quyền kiểm soát dữ liệu (S30, F06)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tài khoản & Quyền kiểm soát dữ liệu cá nhân (S30, F06)',
                      style: TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.slateText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Phiên hiện tại: ${appState.userEmail ?? appState.guestId ?? "Ẩn danh"} • Khoa: ${appState.userFaculty} (${appState.userAcademicYear}) • Số sự đồng ý đã lưu: ${appState.consents.length}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.portalMutedText,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        ChoiceChip(
                          visualDensity: VisualDensity.compact,
                          avatar: const Icon(Icons.link_rounded, size: 16),
                          label: const Text(
                            'Liên kết tài khoản mới',
                            style: TextStyle(fontSize: 12.5),
                          ),
                          selected: _accountMode == 'LINK',
                          onSelected: (_) =>
                              setState(() => _accountMode = 'LINK'),
                        ),
                        ChoiceChip(
                          visualDensity: VisualDensity.compact,
                          avatar: const Icon(Icons.sync_lock_rounded, size: 16),
                          label: const Text(
                            'Đăng nhập đồng bộ tài khoản đã có',
                            style: TextStyle(fontSize: 12.5),
                          ),
                          selected: _accountMode == 'LOGIN',
                          onSelected: (_) =>
                              setState(() => _accountMode = 'LOGIN'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText:
                            'Email sinh viên để đồng bộ đa thiết bị (Tùy chọn)',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _passwordCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText:
                            'Mật khẩu bảo vệ tài khoản (tối thiểu 6 ký tự)',
                        isDense: true,
                      ),
                    ),
                    if (_accountMode == 'LINK') ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          SizedBox(
                            width: 220,
                            child: DropdownButtonFormField<String>(
                              initialValue: _selectedFaculty,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Khoa (Ẩn danh thống kê)',
                                isDense: true,
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'CNTT',
                                  child: Text('Công nghệ thông tin'),
                                ),
                                DropdownMenuItem(
                                  value: 'KINH_TE',
                                  child: Text('Kinh tế & Quản trị'),
                                ),
                                DropdownMenuItem(
                                  value: 'NGON_NGU',
                                  child: Text('Ngoại ngữ & Xã hội'),
                                ),
                                DropdownMenuItem(
                                  value: 'CO_KHI',
                                  child: Text('Kỹ thuật & Công nghệ'),
                                ),
                              ],
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() => _selectedFaculty = v);
                                }
                              },
                            ),
                          ),
                          SizedBox(
                            width: 180,
                            child: DropdownButtonFormField<String>(
                              initialValue: _selectedYear,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Năm học',
                                isDense: true,
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'Nam_1',
                                  child: Text('Năm 1'),
                                ),
                                DropdownMenuItem(
                                  value: 'Nam_2',
                                  child: Text('Năm 2'),
                                ),
                                DropdownMenuItem(
                                  value: 'Nam_3',
                                  child: Text('Năm 3'),
                                ),
                                DropdownMenuItem(
                                  value: 'Nam_4',
                                  child: Text('Năm 4'),
                                ),
                              ],
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() => _selectedYear = v);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: _consentLinkGuest,
                        onChanged: (v) =>
                            setState(() => _consentLinkGuest = v ?? false),
                        title: const Text(
                          'Đồng ý chuyển dữ liệu đã lưu từ phiên hiện tại sang tài khoản.',
                          style: TextStyle(fontSize: 13),
                        ),
                      ),
                    ] else
                      const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        FilledButton.tonal(
                          onPressed: () {
                            final email = _emailCtrl.text.trim();
                            if (!MindCheckApiService.isValidEmail(email)) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Vui lòng nhập địa chỉ Email sinh viên hợp lệ.',
                                  ),
                                ),
                              );
                              return;
                            }
                            final ok = ref
                                .read(mindCheckProvider.notifier)
                                .registerAndLinkAccount(
                                  email: email,
                                  password: _passwordCtrl.text,
                                  faculty: _selectedFaculty,
                                  academicYear: _selectedYear,
                                  consentToLinkGuestData: _consentLinkGuest,
                                );
                            if (ok) {
                              setState(() => _consentLinkGuest = false);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Đã liên kết tài khoản đồng bộ thành công!',
                                  ),
                                ),
                              );
                            }
                          },
                          child: const Text('Liên kết tài khoản'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final email = _emailCtrl.text.trim();
                            final pass = _passwordCtrl.text;
                            if (!MindCheckApiService.isValidEmail(email) ||
                                pass.trim().isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Vui lòng nhập Email hợp lệ và mật khẩu để đăng nhập.',
                                  ),
                                ),
                              );
                              return;
                            }
                            final ok = await ref
                                .read(mindCheckProvider.notifier)
                                .loginStudentAccount(
                                  email: email,
                                  password: pass,
                                );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  ok
                                      ? 'Đăng nhập tài khoản sinh viên thành công!'
                                      : 'Không thể đăng nhập (kiểm tra kết nối máy chủ hoặc thông tin xác thực).',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.login_rounded, size: 17),
                          label: const Text('Đăng nhập đồng bộ'),
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            await ref
                                .read(mindCheckProvider.notifier)
                                .logoutAnyActor();
                          },
                          icon: const Icon(Icons.logout_rounded, size: 17),
                          label: const Text('Đăng xuất'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _showConfirmEraseDataDialog(context),
                          icon: const Icon(
                            Icons.delete_sweep_outlined,
                            size: 17,
                            color: AppColors.riskHigh,
                          ),
                          label: const Text(
                            'Yêu cầu xóa dữ liệu cá nhân',
                            style: TextStyle(color: AppColors.riskHigh),
                          ),
                        ),
                      ],
                    ),
                    if (appState.dataRequests.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      ...appState.dataRequests.map(
                        (r) => Text(
                          '• $r',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.portalMutedText,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}