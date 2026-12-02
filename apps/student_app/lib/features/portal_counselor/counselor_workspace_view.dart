import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/state_provider.dart';
import '../../app/theme.dart';
import '../../core/widgets/mindcheck_widgets.dart';
import '../../shared/models.dart';

class _StatusFilterOption {
  final String key;
  final String label;
  const _StatusFilterOption(this.key, this.label);
}

class CounselorWorkspaceView extends ConsumerStatefulWidget {
  final ActorRole effectiveRole;
  final String currentStaffId;
  final int activeSection; // 0 = Crisis Queue, 1 = Lịch hẹn 1-1, 2 = Lịch làm việc

  const CounselorWorkspaceView({
    super.key,
    required this.effectiveRole,
    required this.currentStaffId,
    required this.activeSection,
  });

  @override
  ConsumerState<CounselorWorkspaceView> createState() =>
      _CounselorWorkspaceViewState();
}

class _CounselorWorkspaceViewState
    extends ConsumerState<CounselorWorkspaceView> {
  String _crisisStatusFilter = 'ALL';
  String _bookingStatusFilter = 'ALL';
  String _bookingSearchQuery = '';
  bool _showCrossCounselorTest = false;

  final TextEditingController _bookingSearchCtrl = TextEditingController();
  final Map<String, TextEditingController> _replyNoteCtrls = {};
  final Map<String, TextEditingController> _crisisNoteCtrls = {};

  static const List<_StatusFilterOption> _bookingStatuses = [
    _StatusFilterOption('ALL', 'Tất cả'),
    _StatusFilterOption('pending', 'Chờ duyệt'),
    _StatusFilterOption('confirmed', 'Đã xác nhận'),
    _StatusFilterOption('completed', 'Hoàn tất'),
    _StatusFilterOption('declined', 'Hẹn đổi giờ'),
    _StatusFilterOption('canceled', 'Đã hủy'),
  ];

  static const List<_StatusFilterOption> _crisisStatuses = [
    _StatusFilterOption('ALL', 'Tất cả'),
    _StatusFilterOption('open', 'Chờ tiếp nhận'),
    _StatusFilterOption('acknowledged', 'Đã tiếp nhận'),
    _StatusFilterOption('in_progress', 'Đang hỗ trợ'),
    _StatusFilterOption('resolved', 'Đã ổn định'),
  ];

  TextEditingController _getReplyCtrl(CounselingBookingModel booking) {
    return _replyNoteCtrls.putIfAbsent(
      booking.requestId,
      () => TextEditingController(text: booking.counselorNote),
    );
  }

  TextEditingController _getCrisisNoteCtrl(CrisisAlertModel alert) {
    return _crisisNoteCtrls.putIfAbsent(
      alert.alertId,
      () => TextEditingController(text: alert.counselorNote),
    );
  }

  @override
  void dispose() {
    _bookingSearchCtrl.dispose();
    for (final c in _replyNoteCtrls.values) {
      c.dispose();
    }
    for (final c in _crisisNoteCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _showAddSlotDialog(
    BuildContext context, {
    required String counselorName,
    required String unitName,
  }) {
    final slotCtrl = TextEditingController();
    String mode = 'Trực tiếp tại phòng P.102';
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          title: const Text('Thêm Khung giờ làm việc mới'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: slotCtrl,
                decoration: const InputDecoration(
                  labelText: 'Khung giờ (VD: Thứ 3 (09:30 - 10:30))',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: mode,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Hình thức tư vấn'),
                items: const [
                  DropdownMenuItem(
                    value: 'Trực tiếp tại phòng P.102',
                    child: Text('Trực tiếp tại phòng P.102'),
                  ),
                  DropdownMenuItem(
                    value: 'Trực tiếp tại phòng P.204',
                    child: Text('Trực tiếp tại phòng P.204'),
                  ),
                  DropdownMenuItem(
                    value: 'Trực tuyến (Google Meet)',
                    child: Text('Trực tuyến (Google Meet)'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setModalState(() => mode = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () {
                final created = ref
                    .read(mindCheckProvider.notifier)
                    .addCounselorSlot(
                      counselorId: widget.currentStaffId,
                      counselorName: counselorName,
                      unitName: unitName,
                      slotLabel: slotCtrl.text,
                      consultationMode: mode,
                    );
                if (created != null) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Đã mở khung giờ tư vấn mới và đồng bộ sang App Sinh viên!',
                      ),
                    ),
                  );
                }
              },
              child: const Text('Thêm khung giờ'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = ref.watch(mindCheckProvider);
    final staffAccount = appState.staffDirectory
        .where((s) => s.staffId == widget.currentStaffId)
        .firstOrNull;
    final staffName = staffAccount?.displayName ??
        (widget.effectiveRole == ActorRole.counselor1
            ? 'ThS. Nguyễn Văn A'
            : 'ThS. Trần Thị B');
    final unitName = staffAccount?.unitName ?? 'Phòng Tư vấn Tâm lý Sinh viên';

    final visibleAlerts = appState.crisisAlerts
        .where(
          (a) =>
              a.assignedCounselorId == null ||
              a.assignedCounselorId!.isEmpty ||
              a.assignedCounselorId == widget.currentStaffId,
        )
        .toList();
    final openCrisisCount =
        visibleAlerts.where((a) => a.status == CrisisAlertStatus.open).length;

    final myBookings = appState.bookings
        .where((b) => b.counselorId == widget.currentStaffId)
        .toList();
    final pendingBookings =
        myBookings.where((b) => b.status == 'pending').length;
    final confirmedBookings =
        myBookings.where((b) => b.status == 'confirmed').length;
    final completedBookings =
        myBookings.where((b) => b.status == 'completed').length;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final roleStyle = PortalRoleStyle.of(widget.effectiveRole, isDark: isDark);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PortalRoleHeaderBanner(
          role: widget.effectiveRole,
          title: '$staffName • $unitName',
          subtitle: roleStyle.tagline,
          trailing: widget.activeSection == 0
              ? OutlinedButton.icon(
                  onPressed: () => ref
                      .read(mindCheckProvider.notifier)
                      .refreshCrisisAlerts(counselorId: widget.currentStaffId),
                  icon: const Icon(Icons.refresh_rounded, size: 17),
                  label: const Text('Tải mới'),
                )
              : (widget.activeSection == 2
                  ? FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: roleStyle.accent,
                      ),
                      onPressed: () => _showAddSlotDialog(
                        context,
                        counselorName: staffName,
                        unitName: unitName,
                      ),
                      icon: const Icon(Icons.add_alarm_rounded, size: 17),
                      label: const Text('Thêm khung giờ'),
                    )
                  : null),
        ),
        // Dải KPI tổng quan Chuyên viên
        LayoutBuilder(
          builder: (context, box) {
            final maxW = box.maxWidth;
            final double w = maxW >= 1080
                ? (maxW - 36) / 4
                : (maxW >= 620 ? (maxW - 12) / 2 : maxW);
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: w,
                  child: PortalKpiCard(
                    title: 'Cảnh báo chờ tiếp nhận',
                    value: '$openCrisisCount',
                    subtitle: 'Tổng ${visibleAlerts.length} ca cần theo dõi',
                    icon: Icons.emergency_rounded,
                    accentColor: AppColors.riskHigh,
                  ),
                ),
                SizedBox(
                  width: w,
                  child: PortalKpiCard(
                    title: 'Lịch hẹn chờ duyệt',
                    value: '$pendingBookings',
                    subtitle: 'Trong ${myBookings.length} ca được phân công',
                    icon: Icons.pending_actions_rounded,
                    accentColor: AppColors.riskMedium,
                  ),
                ),
                SizedBox(
                  width: w,
                  child: PortalKpiCard(
                    title: 'Đã xác nhận lịch',
                    value: '$confirmedBookings',
                    subtitle: 'Đã thông báo đến sinh viên',
                    icon: Icons.event_available_rounded,
                    accentColor: AppColors.riskLow,
                  ),
                ),
                SizedBox(
                  width: w,
                  child: PortalKpiCard(
                    title: 'Phiên đã hoàn tất',
                    value: '$completedBookings',
                    subtitle: staffName,
                    icon: Icons.task_alt_rounded,
                    accentColor: roleStyle.accent,
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 14),

        if (widget.activeSection == 0)
          _buildCrisisQueueSection(context, visibleAlerts)
        else if (widget.activeSection == 1)
          _buildBookingsSection(context, appState, staffName)
        else
          _buildSlotsSection(context, appState, staffName, unitName),
      ],
    );
  }

  Widget _buildMetaPill(
    BuildContext context, {
    required IconData icon,
    required String label,
    Color? accent,
  }) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = accent ?? cs.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: accent != null
            ? accent.withValues(alpha: isDark ? 0.16 : 0.08)
            : cs.surfaceContainerHighest.withValues(alpha: isDark ? 0.35 : 0.55),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: fg),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: accent != null ? FontWeight.w700 : FontWeight.w500,
                color: accent ?? cs.onSurface,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Color _crisisAccentColor(CrisisAlertStatus status) {
    return switch (status) {
      CrisisAlertStatus.open => AppColors.riskHigh,
      CrisisAlertStatus.acknowledged => AppColors.portalNavy,
      CrisisAlertStatus.inProgress => AppColors.riskMedium,
      CrisisAlertStatus.resolved => AppColors.riskLow,
    };
  }

  (String, Color) _bookingStatusVisual(String status) {
    return switch (status) {
      'pending' => ('Chờ duyệt', AppColors.riskMedium),
      'confirmed' => ('Đã xác nhận', AppColors.riskLow),
      'completed' => ('Hoàn tất', AppColors.portalNavy),
      'declined' => ('Hẹn đổi giờ', const Color(0xFF7C3AED)),
      'canceled' => ('Đã hủy', AppColors.portalMutedText),
      _ => (status.toUpperCase(), AppColors.portalMutedText),
    };
  }

  Widget _buildCrisisQueueSection(
    BuildContext context,
    List<CrisisAlertModel> visibleAlerts,
  ) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderCol = isDark ? const Color(0xFF1F2D45) : AppColors.portalBorder;
    final filtered = visibleAlerts.where((a) {
      if (_crisisStatusFilter == 'ALL') return true;
      return a.status.apiValue == _crisisStatusFilter;
    }).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hàng đợi Cảnh báo Cần Hỗ trợ Ưu tiên',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Tiếp nhận ca từ AI Chat & Sàng lọc theo đúng chế độ riêng tư sinh viên chọn.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                OutlinedButton.icon(
                  onPressed: () => ref
                      .read(mindCheckProvider.notifier)
                      .refreshCrisisAlerts(counselorId: widget.currentStaffId),
                  icon: const Icon(Icons.refresh_rounded, size: 17),
                  label: const Text('Tải mới hàng đợi'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _crisisStatuses.map((st) {
                return ChoiceChip(
                  label: Text(st.label, style: const TextStyle(fontSize: 12)),
                  selected: _crisisStatusFilter == st.key,
                  onSelected: (_) =>
                      setState(() => _crisisStatusFilter = st.key),
                );
              }).toList(),
            ),
            const Divider(height: 22),
            if (filtered.isEmpty)
              const EmptyStateBanner(
                icon: Icons.verified_user_outlined,
                title: 'Không có cảnh báo nào trong bộ lọc này',
                message:
                    'Khi sinh viên kích hoạt tín hiệu rủi ro cao từ AI Chat hoặc Sàng lọc, phiếu cảnh báo sẽ xuất hiện ngay tại đây.',
              )
            else
              ...filtered.map((alert) {
                final noteCtrl = _getCrisisNoteCtrl(alert);
                final isIdentified = alert.shareMode ==
                    EmergencyShareMode.identifiedEmergency;
                final isOpen = alert.status == CrisisAlertStatus.open;
                final accent = _crisisAccentColor(alert.status);
                final cardBg = isOpen
                    ? (isDark
                        ? const Color(0xFF2B141A)
                        : const Color(0xFFFFF5F5))
                    : (isDark
                        ? const Color(0xFF152036)
                        : AppColors.portalCanvas);

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isOpen
                          ? AppColors.riskHigh.withValues(alpha: 0.45)
                          : borderCol,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(11),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(width: 4.5, color: accent),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(15),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        'Mã ca: ${alert.caseCode}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                          color: cs.onSurface,
                                        ),
                                      ),
                                      RiskLevelBadge(level: alert.riskLevel),
                                      PortalStatusPill(
                                        label: alert.status.labelVi,
                                        color: accent,
                                      ),
                                      PortalStatusPill(
                                        label: alert.shareMode.displayLabel,
                                        color: isIdentified
                                            ? AppColors.portalNavy
                                            : AppColors.portalCounselorAccent,
                                        icon: isIdentified
                                            ? Icons.contact_phone_outlined
                                            : Icons.visibility_off_outlined,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: [
                                      _buildMetaPill(
                                        context,
                                        icon: alert.source == 'chat'
                                            ? Icons.chat_bubble_outline_rounded
                                            : Icons.assignment_outlined,
                                        label: alert.source == 'chat'
                                            ? 'Nguồn: AI Chat'
                                            : 'Nguồn: Sàng lọc',
                                      ),
                                      _buildMetaPill(
                                        context,
                                        icon: Icons.school_outlined,
                                        label:
                                            '${alert.faculty} (${alert.academicYear})',
                                      ),
                                      _buildMetaPill(
                                        context,
                                        icon: isIdentified
                                            ? Icons.phone_in_talk_outlined
                                            : Icons.shield_outlined,
                                        label: isIdentified
                                            ? 'Liên hệ: ${alert.contactInfo ?? "Chưa cung cấp"}'
                                            : 'Ẩn danh mã ca (không lộ danh tính)',
                                        accent: isIdentified
                                            ? AppColors.portalNavy
                                            : null,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 9,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? Colors.black.withValues(alpha: 0.22)
                                          : Colors.white,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: borderCol),
                                    ),
                                    child: Text(
                                      alert.summaryReason,
                                      style: TextStyle(
                                        fontSize: 13,
                                        height: 1.4,
                                        fontWeight: FontWeight.w600,
                                        color: cs.onSurface,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  TextField(
                                    controller: noteCtrl,
                                    decoration: const InputDecoration(
                                      labelText:
                                          'Ghi chú xử lý lâm sàng nội bộ (chỉ Chuyên viên phụ trách thấy)',
                                      prefixIcon:
                                          Icon(Icons.edit_note_rounded, size: 18),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      if (isOpen)
                                        FilledButton.icon(
                                          style: FilledButton.styleFrom(
                                            backgroundColor: AppColors.riskHigh,
                                            foregroundColor: Colors.white,
                                          ),
                                          onPressed: () => ref
                                              .read(mindCheckProvider.notifier)
                                              .updateCrisisAlertStatus(
                                                alertId: alert.alertId,
                                                counselorId:
                                                    widget.currentStaffId,
                                                nextStatus: CrisisAlertStatus
                                                    .acknowledged,
                                                counselorNote: noteCtrl.text,
                                              ),
                                          icon: const Icon(
                                            Icons.how_to_reg_rounded,
                                            size: 17,
                                          ),
                                          label: const Text('Tiếp nhận ca ngay'),
                                        ),
                                      FilledButton.tonalIcon(
                                        onPressed: () => ref
                                            .read(mindCheckProvider.notifier)
                                            .updateCrisisAlertStatus(
                                              alertId: alert.alertId,
                                              counselorId:
                                                  widget.currentStaffId,
                                              nextStatus:
                                                  CrisisAlertStatus.inProgress,
                                              counselorNote: noteCtrl.text,
                                            ),
                                        icon: const Icon(
                                          Icons.support_agent_rounded,
                                          size: 17,
                                        ),
                                        label:
                                            const Text('Đang liên hệ / Hỗ trợ'),
                                      ),
                                      OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: AppColors.riskLow,
                                          side: BorderSide(
                                            color: AppColors.riskLow
                                                .withValues(alpha: 0.5),
                                          ),
                                        ),
                                        onPressed: () => ref
                                            .read(mindCheckProvider.notifier)
                                            .updateCrisisAlertStatus(
                                              alertId: alert.alertId,
                                              counselorId:
                                                  widget.currentStaffId,
                                              nextStatus:
                                                  CrisisAlertStatus.resolved,
                                              counselorNote: noteCtrl.text,
                                            ),
                                        icon: const Icon(
                                          Icons.check_circle_outline,
                                          size: 17,
                                        ),
                                        label:
                                            const Text('Đánh dấu Đã ổn định'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildBookingsSection(
    BuildContext context,
    MindCheckAppState appState,
    String staffName,
  ) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderCol = isDark ? const Color(0xFF1F2D45) : AppColors.portalBorder;
    final showCross =
        appState.isStaffDemoSwitchEnabled || _showCrossCounselorTest;
    final filteredBookings = appState.bookings.where((b) {
      if (!showCross && b.counselorId != widget.currentStaffId) return false;
      final stOk =
          _bookingStatusFilter == 'ALL' || b.status == _bookingStatusFilter;
      if (!stOk) return false;
      if (_bookingSearchQuery.isEmpty) return true;
      final q = _bookingSearchQuery.toLowerCase();
      return b.requestId.toLowerCase().contains(q) ||
          b.contactInfo.toLowerCase().contains(q) ||
          b.studentNote.toLowerCase().contains(q) ||
          b.slotTime.toLowerCase().contains(q);
    }).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Quản lý Lịch hẹn Tư vấn 1-1 — $staffName',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Chỉ hiển thị liên hệ và khung giờ sinh viên chủ động chia sẻ khi đặt lịch.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _bookingStatuses.map((st) {
                    return ChoiceChip(
                      label: Text(st.label, style: const TextStyle(fontSize: 12)),
                      selected: _bookingStatusFilter == st.key,
                      onSelected: (_) =>
                          setState(() => _bookingStatusFilter = st.key),
                    );
                  }).toList(),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _bookingSearchCtrl,
                    onChanged: (v) =>
                        setState(() => _bookingSearchQuery = v.trim()),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search_rounded, size: 18),
                      hintText:
                          'Tìm theo mã ca, email/SĐT liên hệ, khung giờ hoặc ghi chú...',
                      suffixIcon: _bookingSearchQuery.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.clear, size: 16),
                              onPressed: () {
                                _bookingSearchCtrl.clear();
                                setState(() => _bookingSearchQuery = '');
                              },
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  visualDensity: VisualDensity.compact,
                  label: const Text('Test chặn chéo T25',
                      style: TextStyle(fontSize: 12)),
                  selected: _showCrossCounselorTest,
                  onSelected: (v) =>
                      setState(() => _showCrossCounselorTest = v),
                ),
              ],
            ),
            const Divider(height: 22),
            if (filteredBookings.isEmpty)
              const EmptyStateBanner(
                icon: Icons.event_busy_outlined,
                title: 'Không có lịch hẹn nào khớp bộ lọc',
                message:
                    'Các yêu cầu đặt lịch mới từ sinh viên sẽ xuất hiện tại đây.',
              )
            else
              ...filteredBookings.map((b) {
                final isAssigned = b.counselorId == widget.currentStaffId;
                if (!isAssigned) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF2B141A)
                          : AppColors.riskHighBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.riskHigh.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.gpp_bad_rounded,
                          color: AppColors.riskHigh,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'FORBIDDEN (T25): Ca ${b.requestId} được phân công cho ${b.counselorName} (${b.counselorId}).',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: cs.onSurface,
                            ),
                          ),
                        ),
                        FilledButton.tonal(
                          onPressed: () {
                            ref
                                .read(mindCheckProvider.notifier)
                                .recordAuditEvent(
                                  actor: widget.currentStaffId,
                                  action: 'ATTEMPT_READ_UNASSIGNED_REQUEST',
                                  target: b.requestId,
                                  result: 'DENIED_FORBIDDEN',
                                );
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: AppColors.riskCritical,
                                content: Text(
                                  '403 FORBIDDEN (T25): Đã chặn ${widget.currentStaffId} mở ca ${b.requestId} và ghi Audit Log!',
                                ),
                              ),
                            );
                          },
                          child: const Text('Thử mở (T25)'),
                        ),
                      ],
                    ),
                  );
                }

                final replyCtrl = _getReplyCtrl(b);
                final (statusText, statusColor) = _bookingStatusVisual(b.status);
                final isPending = b.status == 'pending';
                final cardBg = isPending
                    ? (isDark
                        ? const Color(0xFF261E14)
                        : const Color(0xFFFFFBEB))
                    : (isDark
                        ? const Color(0xFF152036)
                        : AppColors.portalCanvas);

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isPending
                          ? AppColors.riskMedium.withValues(alpha: 0.45)
                          : borderCol,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(11),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(width: 4.5, color: statusColor),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(15),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          'Mã ca: ${b.requestId} • ${b.unitName}',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 14.5,
                                            color: cs.onSurface,
                                          ),
                                        ),
                                      ),
                                      PortalStatusPill(
                                        label: statusText,
                                        color: statusColor,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: [
                                      _buildMetaPill(
                                        context,
                                        icon: Icons.schedule_rounded,
                                        label: b.slotTime,
                                        accent: AppColors.portalNavy,
                                      ),
                                      _buildMetaPill(
                                        context,
                                        icon: b.consultationMode
                                                .contains('Trực tuyến')
                                            ? Icons.videocam_outlined
                                            : Icons.meeting_room_outlined,
                                        label: b.consultationMode,
                                      ),
                                      _buildMetaPill(
                                        context,
                                        icon: Icons.contact_mail_outlined,
                                        label: b.contactInfo,
                                      ),
                                    ],
                                  ),
                                  if (b.studentNote.isNotEmpty) ...[
                                    const SizedBox(height: 10),
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? Colors.black.withValues(alpha: 0.22)
                                            : Colors.white,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(color: borderCol),
                                      ),
                                      child: Text(
                                        'Ghi chú SV: ${b.studentNote}',
                                        style: TextStyle(
                                          fontSize: 12.8,
                                          color: cs.onSurface,
                                        ),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      ActionChip(
                                        visualDensity: VisualDensity.compact,
                                        label: const Text(
                                          'Mẫu: Xác nhận P.102',
                                          style: TextStyle(fontSize: 11.5),
                                        ),
                                        onPressed: () {
                                          replyCtrl.text =
                                              'Thầy/Cô đã xác nhận lịch tại Phòng Tư vấn P.102, em đến đúng giờ nhé.';
                                        },
                                      ),
                                      ActionChip(
                                        visualDensity: VisualDensity.compact,
                                        label: const Text(
                                          'Mẫu: Xác nhận Online',
                                          style: TextStyle(fontSize: 11.5),
                                        ),
                                        onPressed: () {
                                          replyCtrl.text =
                                              'Đã xác nhận tư vấn trực tuyến qua Google Meet (link đã gửi về liên hệ của em).';
                                        },
                                      ),
                                      ActionChip(
                                        visualDensity: VisualDensity.compact,
                                        label: const Text(
                                          'Mẫu: Hẹn đổi ca',
                                          style: TextStyle(fontSize: 11.5),
                                        ),
                                        onPressed: () {
                                          replyCtrl.text =
                                              'Chuyên gia có lịch đột xuất, mời em chọn khung giờ khác phù hợp nhé.';
                                        },
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  TextField(
                                    controller: replyCtrl,
                                    decoration: const InputDecoration(
                                      labelText:
                                          'Ghi chú phản hồi gửi tới sinh viên',
                                      prefixIcon: Icon(
                                        Icons.reply_rounded,
                                        size: 18,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      FilledButton.icon(
                                        onPressed: () {
                                          ref
                                              .read(mindCheckProvider.notifier)
                                              .updateBookingStatus(
                                                requestId: b.requestId,
                                                newStatus: 'confirmed',
                                                actorLabel:
                                                    widget.currentStaffId,
                                                counselorNote:
                                                    replyCtrl.text.trim(),
                                              );
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Đã xác nhận lịch hẹn và gửi thông báo tới sinh viên!',
                                              ),
                                            ),
                                          );
                                        },
                                        icon: const Icon(
                                          Icons.check_circle_outline,
                                          size: 17,
                                        ),
                                        label: const Text('Xác nhận lịch'),
                                      ),
                                      FilledButton.tonalIcon(
                                        onPressed: () => ref
                                            .read(mindCheckProvider.notifier)
                                            .updateBookingStatus(
                                              requestId: b.requestId,
                                              newStatus: 'completed',
                                              actorLabel: widget.currentStaffId,
                                              counselorNote:
                                                  replyCtrl.text.trim(),
                                            ),
                                        icon: const Icon(
                                          Icons.done_all_rounded,
                                          size: 17,
                                        ),
                                        label: const Text('Đánh dấu hoàn tất'),
                                      ),
                                      OutlinedButton.icon(
                                        onPressed: () => ref
                                            .read(mindCheckProvider.notifier)
                                            .updateBookingStatus(
                                              requestId: b.requestId,
                                              newStatus: 'declined',
                                              actorLabel: widget.currentStaffId,
                                              counselorNote: replyCtrl.text
                                                      .trim()
                                                      .isEmpty
                                                  ? 'Chuyên gia đề nghị đổi sang khung giờ khác.'
                                                  : replyCtrl.text.trim(),
                                            ),
                                        icon: const Icon(
                                          Icons.schedule_send_outlined,
                                          size: 17,
                                        ),
                                        label: const Text('Hẹn đổi lịch'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildSlotsSection(
    BuildContext context,
    MindCheckAppState appState,
    String staffName,
    String unitName,
  ) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderCol = isDark ? const Color(0xFF1F2D45) : AppColors.portalBorder;
    final mySlots = appState.counselorSlots
        .where((s) => s.counselorId == widget.currentStaffId)
        .toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Quản lý Lịch làm việc & Ca trống — $staffName',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Các khung giờ đang bật sẽ hiển thị cho sinh viên chọn khi đặt lịch.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                FilledButton.icon(
                  onPressed: () => _showAddSlotDialog(
                    context,
                    counselorName: staffName,
                    unitName: unitName,
                  ),
                  icon: const Icon(Icons.add_alarm_rounded, size: 18),
                  label: const Text('Thêm khung giờ'),
                ),
              ],
            ),
            const Divider(height: 22),
            if (mySlots.isEmpty)
              const EmptyStateBanner(
                icon: Icons.event_note_outlined,
                title: 'Chưa có khung giờ làm việc',
                message:
                    'Nhấn "Thêm khung giờ" để mở lịch tiếp nhận sinh viên.',
              )
            else
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: mySlots.map((slot) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: slot.isAvailable
                          ? (isDark
                              ? const Color(0xFF122B25)
                              : AppColors.riskLowBg)
                          : (isDark
                              ? const Color(0xFF152036)
                              : AppColors.portalCanvas),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: slot.isAvailable
                            ? AppColors.riskLow.withValues(alpha: 0.45)
                            : borderCol,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              slot.slotLabel,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.2,
                                color: cs.onSurface,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                PortalStatusPill(
                                  label: slot.isAvailable
                                      ? 'Đang mở'
                                      : 'Tạm khóa',
                                  color: slot.isAvailable
                                      ? AppColors.riskLow
                                      : AppColors.portalMutedText,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  slot.consultationMode,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(width: 10),
                        Switch(
                          value: slot.isAvailable,
                          onChanged: (_) => ref
                              .read(mindCheckProvider.notifier)
                              .toggleCounselorSlotAvailability(
                                slot.slotId,
                                actorId: widget.currentStaffId,
                              ),
                        ),
                        IconButton(
                          tooltip: 'Xóa khung giờ',
                          icon: Icon(
                            Icons.close_rounded,
                            size: 17,
                            color: cs.onSurfaceVariant,
                          ),
                          onPressed: () => ref
                              .read(mindCheckProvider.notifier)
                              .deleteCounselorSlot(
                                slot.slotId,
                                actorId: widget.currentStaffId,
                              ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }
}