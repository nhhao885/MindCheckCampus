import 'package:flutter/material.dart';
import '../../core/widgets/ruri_stickers.dart';
import '../../core/widgets/ux_components.dart';
import '../../core/widgets/v4_companion_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/state_provider.dart';
import '../../app/theme.dart';
import '../../shared/api_service.dart';
import '../../shared/campus_catalog.dart';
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
                    'Đã xóa sạch dữ liệu cá nhân & thu hồi đồng ý.',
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
            'Vui lòng tích chọn đồng ý cho phép AI ghi nhớ thông tin trước khi lưu.',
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

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Đăng xuất tài khoản'),
        content: const Text(
          'Bạn có chắc muốn đăng xuất khỏi Rù Rì?',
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

  String _themeModeLabel(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.light => 'Sáng dịu mắt',
      ThemeMode.dark => 'Tối ban đêm',
      ThemeMode.system => 'Tự động',
    };
  }

  @override
  Widget build(BuildContext context) {
    final appState = ref.watch(mindCheckProvider);
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filteredMemories = appState.memories
        .where(
          (m) =>
              _searchQuery.isEmpty ||
              m.text.toLowerCase().contains(_searchQuery.toLowerCase()),
        )
        .toList();
    final isCalConnected = appState.calendarStatus.syncStatus == 'connected' ||
        appState.calendarStatus.syncStatus == 'sandbox_active';

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: ListView(
          cacheExtent: 1600,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            // Header hồ sơ gọn gàng + Đăng xuất nhanh
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? const [Color(0xFF1A3535), Color(0xFF17272C)]
                      : const [AppColors.healingTealSoft, Color(0xFFF7F4EC)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFF284D4C)
                      : const Color(0xFFD0F0E7),
                ),
                boxShadow: AppShadows.softCard(isDark: isDark),
              ),
              child: Row(
                children: [
                  const RuriMascotAvatar(
                    size: 50,
                    radius: 16,
                    showBorder: true,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          appState.userEmail ??
                              (appState.guestId != null
                                  ? 'Phiên khách ẩn danh'
                                  : 'Không gian Sinh viên'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: cs.onSurface,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Khoa ${appState.userFaculty} • ${appState.memories.length} trí nhớ AI • ${appState.consents.length} đồng thuận',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    tooltip: 'Đăng xuất tài khoản',
                    style: IconButton.styleFrom(
                      backgroundColor: isDark
                          ? const Color(0xFF22363C)
                          : Colors.white.withValues(alpha: 0.9),
                      foregroundColor: cs.onSurface,
                    ),
                    onPressed: () => _confirmLogout(context),
                    icon: const Icon(Icons.logout_rounded, size: 19),
                  ),
                ],
              ),
            ),

            // 1. Trí nhớ AI (Đóng/mở gọn gàng, mở sẵn để thao tác nhanh)
            _CuteSettingsAccordion(
              initiallyExpanded: true,
              leading: RuriStickerView.byId('chup_anh', size: 38, radius: 12),
              title: 'Trí nhớ AI đã được bạn chấp thuận',
              subtitle:
                  '${appState.memories.length} mục đang lưu • Toàn quyền thêm, sửa, xóa',
              trailingBadge: '${appState.memories.length} mục',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bạn có toàn quyền thêm thủ công, tìm kiếm, chỉnh sửa hoặc xóa bất kỳ thông tin nào Bạn AI đang ghi nhớ.',
                    style: TextStyle(
                      fontSize: 12.8,
                      height: 1.4,
                      color: cs.onSurfaceVariant,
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
                        color: isDark
                            ? const Color(0xFF1B2B30)
                            : AppColors.healingCanvas,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF283E45)
                              : AppColors.healingBorder,
                        ),
                      ),
                      child: Row(
                        children: [
                          RuriStickerView.byId(
                            'choi_cuon_len',
                            size: 46,
                            radius: 12,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _searchQuery.isEmpty
                                  ? 'Danh sách trống — AI hiện chưa lưu thông tin dài hạn nào về bạn.'
                                  : 'Không tìm thấy mục ghi nhớ nào khớp từ khóa "$_searchQuery".',
                              style: TextStyle(
                                color: cs.onSurfaceVariant,
                                fontSize: 12.8,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ...filteredMemories.map(
                      (m) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          tileColor: isDark
                              ? const Color(0xFF1B2B30)
                              : AppColors.healingCanvas,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                            side: BorderSide(
                              color: isDark
                                  ? const Color(0xFF283E45)
                                  : AppColors.healingBorder,
                            ),
                          ),
                          leading: Icon(
                            Icons.bookmark_added_rounded,
                            color: cs.primary,
                          ),
                          title: Text(
                            m.text,
                            style: TextStyle(
                              fontSize: 13.5,
                              color: cs.onSurface,
                            ),
                          ),
                          subtitle: Text(
                            'Cập nhật: ${_formatDate(m.updatedAt)}',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Chỉnh sửa',
                                icon: const Icon(Icons.edit_outlined, size: 19),
                                onPressed: () => _showEditMemoryDialog(m),
                              ),
                              IconButton(
                                tooltip: 'Xóa khỏi bộ nhớ AI',
                                icon: const Icon(
                                  Icons.delete_forever,
                                  color: AppColors.riskHigh,
                                  size: 20,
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

            // 2. Giao diện & Lời nhắc đồng hành (Thu gọn mặc định)
            _CuteSettingsAccordion(
              initiallyExpanded: false,
              leading: _SettingsIconBadge(
                icon: Icons.palette_outlined,
                bg: isDark
                    ? const Color(0xFF1F3E3B)
                    : AppColors.healingTealSoft,
                fg: cs.primary,
              ),
              title: 'Giao diện & Lời nhắc đồng hành',
              subtitle:
                  '${_themeModeLabel(appState.themeMode)} • Nhắc ${appState.notificationPref.enabled ? appState.notificationPref.reminderTime : "đang tắt"}',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Chế độ hiển thị',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  LayoutBuilder(
                    builder: (context, c) {
                      final compact = c.maxWidth < 330;
                      return SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<ThemeMode>(
                          showSelectedIcon: !compact,
                          segments: const [
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.light,
                              icon: Icon(Icons.light_mode_outlined, size: 16),
                              label: Text('Sáng',
                                  overflow: TextOverflow.ellipsis),
                            ),
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.dark,
                              icon: Icon(Icons.dark_mode_outlined, size: 16),
                              label: Text('Tối',
                                  overflow: TextOverflow.ellipsis),
                            ),
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.system,
                              icon:
                                  Icon(Icons.brightness_auto_outlined, size: 16),
                              label: Text('Auto',
                                  overflow: TextOverflow.ellipsis),
                            ),
                          ],
                          selected: {appState.themeMode},
                          onSelectionChanged: (sel) => ref
                              .read(mindCheckProvider.notifier)
                              .setThemeMode(sel.first),
                        ),
                      );
                    },
                  ),
                  const Divider(height: 24),
                  Text(
                    'Lời nhắc đồng hành & Giờ yên tĩnh',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'Nhắc check-in nhẹ nhàng (${appState.notificationPref.reminderTime})',
                      style: const TextStyle(fontSize: 13.5),
                    ),
                    subtitle: Text(
                      'Giờ yên tĩnh: ${appState.notificationPref.quietHours}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    value: appState.notificationPref.enabled,
                    onChanged: (v) => ref
                        .read(mindCheckProvider.notifier)
                        .updateNotificationPreference(
                          appState.notificationPref.copyWith(enabled: v),
                        ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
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
                      style: TextStyle(fontSize: 13.5),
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

            // 3. Lịch học & Google Calendar (Thu gọn mặc định)
            _CuteSettingsAccordion(
              initiallyExpanded: false,
              leading:
                  RuriStickerView.byId('nay_y_tuong', size: 38, radius: 12),
              title: 'Google Calendar & Lịch học',
              subtitle:
                  '${appState.upcomingScheduleEvents.length} sự kiện sắp tới • ${isCalConnected ? "Đang bật" : "Chưa kết nối"}',
              child: CalendarSyncSettingsCard(
                embedded: true,
                status: appState.calendarStatus,
                upcomingEvents: appState.upcomingScheduleEvents,
                onToggleConsent: (v) => ref
                    .read(mindCheckProvider.notifier)
                    .toggleCalendarSyncConsent(v),
                onConnectGoogle: () => ref
                    .read(mindCheckProvider.notifier)
                    .requestGoogleCalendarConnectUrl(),
                onDisconnect: () => ref
                    .read(mindCheckProvider.notifier)
                    .toggleCalendarSyncConsent(false),
                onDeleteEvent: (eventId) => ref
                    .read(mindCheckProvider.notifier)
                    .deleteUpcomingScheduleEvent(eventId),
                onAddManualEvent: (draft) async {
                  await ref
                      .read(mindCheckProvider.notifier)
                      .confirmScheduleProposal(
                        messageId: 'manual',
                        editedProposal: draft,
                      );
                },
              ),
            ),

            // 4. Cơ chế Bảo vệ & Cảnh báo Khẩn cấp (Thu gọn mặc định)
            _CuteSettingsAccordion(
              initiallyExpanded: false,
              leading: _SettingsIconBadge(
                icon: Icons.health_and_safety_outlined,
                bg: isDark
                    ? const Color(0xFF3A2A1E)
                    : AppColors.healingPeachSoft,
                fg: AppColors.healingPeachAccent,
              ),
              title: 'Bảo vệ & Cảnh báo Khẩn cấp',
              subtitle:
                  'Đang áp dụng: ${appState.emergencyShareMode.displayLabel}',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kiểm soát thông tin được gửi tới Chuyên viên tâm lý trực ca khi AI Chat hoặc bài Sàng lọc phát hiện dấu hiệu nguy cấp. Phòng QLSV luôn chỉ thấy số liệu tổng hợp ẩn danh.',
                    style: TextStyle(
                      fontSize: 12.6,
                      color: cs.onSurfaceVariant,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, c) {
                      final compactSeg = c.maxWidth < 340;
                      return SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<EmergencyShareMode>(
                          showSelectedIcon: !compactSeg,
                          segments: const [
                            ButtonSegment<EmergencyShareMode>(
                              value: EmergencyShareMode.anonymousCode,
                              icon:
                                  Icon(Icons.visibility_off_outlined, size: 16),
                              label: Text(
                                'Ẩn danh có mã ca',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            ButtonSegment<EmergencyShareMode>(
                              value: EmergencyShareMode.identifiedEmergency,
                              icon: Icon(Icons.contact_phone_outlined, size: 16),
                              label: Text(
                                'Định danh khẩn cấp',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                          selected: {_draftShareMode},
                          onSelectionChanged: (sel) =>
                              setState(() => _draftShareMode = sel.first),
                        ),
                      );
                    },
                  ),
                  if (_draftShareMode ==
                      EmergencyShareMode.identifiedEmergency) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: _emergencyContactCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'SĐT hoặc Email liên hệ khẩn cấp',
                        hintText:
                            'VD: 0912345678 hoặc sv@student.ctuet.edu.vn',
                        prefixIcon: Icon(Icons.phone_in_talk_outlined),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Đang áp dụng: ${appState.emergencyShareMode.displayLabel}',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: cs.primary,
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

            // 5. Thư viện Kiến thức (Thu gọn mặc định)
            _CuteSettingsAccordion(
              initiallyExpanded: false,
              leading: _SettingsIconBadge(
                icon: Icons.menu_book_rounded,
                bg: isDark
                    ? const Color(0xFF283024)
                    : AppColors.healingWarmSand,
                fg: const Color(0xFFB57B32),
              ),
              title: 'Cẩm nang Sức khỏe Tinh thần',
              subtitle: '${appState.articles.length} bài viết ngắn dễ đọc',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
                          tilePadding: EdgeInsets.zero,
                          title: Text(
                            art.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.8,
                            ),
                          ),
                          subtitle: Text(
                            '${art.category} • Nguồn: ${art.verifiedSource}',
                            style: const TextStyle(fontSize: 11.8),
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(0, 4, 0, 12),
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

            // 6. Tài khoản & Quyền kiểm soát dữ liệu (Mở sẵn để thao tác đồng bộ, đăng xuất & xóa dữ liệu)
            _CuteSettingsAccordion(
              initiallyExpanded: true,
              leading: _SettingsIconBadge(
                icon: Icons.verified_user_outlined,
                bg: isDark
                    ? const Color(0xFF1F3E3B)
                    : AppColors.healingTealSoft,
                fg: cs.primary,
              ),
              title: 'Tài khoản & Quyền kiểm soát dữ liệu',
              subtitle:
                  '${appState.userEmail ?? appState.guestId ?? "Ẩn danh"} • Khoa ${appState.userFaculty}',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Phiên hiện tại: ${appState.userEmail ?? appState.guestId ?? "Ẩn danh"} • Khoa: ${appState.userFaculty} (${appState.userAcademicYear}) • Số sự đồng ý đã lưu: ${appState.consents.length}',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: cs.onSurfaceVariant,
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
                          style: TextStyle(fontSize: 12.2),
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
                          style: TextStyle(fontSize: 12.2),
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
                            items: CampusCatalog.faculties
                                .map(
                                  (f) => DropdownMenuItem(
                                    value: f.code,
                                    child: Text(
                                      f.name,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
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
                      OutlinedButton.icon(
                        onPressed: () => _confirmLogout(context),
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
                        style: TextStyle(
                          fontSize: 12.5,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsIconBadge extends StatelessWidget {
  final IconData icon;
  final Color bg;
  final Color fg;

  const _SettingsIconBadge({
    required this.icon,
    required this.bg,
    required this.fg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: fg, size: 20),
    );
  }
}

class _CuteSettingsAccordion extends StatelessWidget {
  final Widget leading;
  final String title;
  final String subtitle;
  final String? trailingBadge;
  final bool initiallyExpanded;
  final Widget child;

  const _CuteSettingsAccordion({
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.child,
    this.trailingBadge,
    this.initiallyExpanded = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          childrenPadding: const EdgeInsets.fromLTRB(18, 2, 18, 18),
          leading: leading,
          title: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: cs.onSurface,
                  ),
                ),
              ),
              if (trailingBadge != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF1F3E3B)
                        : AppColors.healingTealSoft,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    trailingBadge!,
                    style: TextStyle(
                      color: cs.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 11.2,
                    ),
                  ),
                ),
              ],
            ],
          ),
          subtitle: Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              color: cs.onSurfaceVariant,
            ),
          ),
          children: [child],
        ),
      ),
    );
  }
}