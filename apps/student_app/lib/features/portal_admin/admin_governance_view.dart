import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/state_provider.dart';
import '../../app/theme.dart';
import '../../core/widgets/mindcheck_widgets.dart';
import '../../shared/models.dart';

class AdminGovernanceView extends ConsumerStatefulWidget {
  final String activeStaffId;
  final int activeSection; // 0 = Tài khoản & RBAC, 1 = Chính sách & Hotline, 2 = Audit Log

  const AdminGovernanceView({
    super.key,
    required this.activeStaffId,
    required this.activeSection,
  });

  @override
  ConsumerState<AdminGovernanceView> createState() =>
      _AdminGovernanceViewState();
}

class _AdminGovernanceViewState extends ConsumerState<AdminGovernanceView> {
  String _auditActionFilter = 'ALL';
  String _auditSearchQuery = '';
  final TextEditingController _auditSearchCtrl = TextEditingController();

  @override
  void dispose() {
    _auditSearchCtrl.dispose();
    super.dispose();
  }

  void _showUpsertStaffDialog(
    BuildContext context, {
    StaffAccountModel? existing,
  }) {
    final idCtrl = TextEditingController(text: existing?.staffId ?? '');
    final nameCtrl = TextEditingController(text: existing?.displayName ?? '');
    final unitCtrl = TextEditingController(
      text: existing?.unitName ?? 'Phòng Tư vấn Tâm lý Sinh viên',
    );
    final passCtrl = TextEditingController();
    String selectedRole = existing?.role ?? 'counselor';

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          title: Text(
            existing == null
                ? 'Thêm Tài khoản Nhân sự mới'
                : 'Cập nhật Tài khoản (${existing.staffId})',
          ),
          content: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: idCtrl,
                  enabled: existing == null,
                  decoration: const InputDecoration(
                    labelText: 'Mã nhân sự (VD: counselor_03 / ctsv_02)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Họ tên & Học vị hiển thị',
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: selectedRole,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Vai trò RBAC'),
                  items: const [
                    DropdownMenuItem(
                      value: 'ctsv',
                      child: Text('Phòng QLSV (Thống kê ẩn danh & Tài nguyên)'),
                    ),
                    DropdownMenuItem(
                      value: 'counselor',
                      child: Text('Chuyên viên tư vấn tâm lý (Crisis & Lịch hẹn)'),
                    ),
                    DropdownMenuItem(
                      value: 'admin',
                      child: Text('Quản trị viên hệ thống (RBAC & Audit)'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setModalState(() => selectedRole = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: unitCtrl,
                  decoration: const InputDecoration(labelText: 'Đơn vị công tác'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: passCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Mật khẩu khởi tạo / đặt lại (>= 6 ký tự)',
                  ),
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
                final saved = ref
                    .read(mindCheckProvider.notifier)
                    .upsertStaffAccount(
                      staffId: idCtrl.text,
                      role: selectedRole,
                      displayName: nameCtrl.text,
                      unitName: unitCtrl.text,
                      password: passCtrl.text,
                      isActive: existing?.isActive ?? true,
                      adminActor: widget.activeStaffId,
                    );
                if (saved != null) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Đã lưu tài khoản ${saved.staffId} (${saved.role.toUpperCase()})!',
                      ),
                    ),
                  );
                }
              },
              child: const Text('Lưu tài khoản'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddHotlineDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final hoursCtrl = TextEditingController(text: '24/7');

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Thêm Đường dây nóng Hỗ trợ An toàn (S21)'),
        content: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Tên đơn vị hỗ trợ'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneCtrl,
                decoration: const InputDecoration(labelText: 'Số điện thoại'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: hoursCtrl,
                decoration: const InputDecoration(labelText: 'Khung giờ trực'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Mô tả hỗ trợ'),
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
              final saved = ref
                  .read(mindCheckProvider.notifier)
                  .upsertSafetyHotline(
                    name: nameCtrl.text,
                    phone: phoneCtrl.text,
                    description: descCtrl.text,
                    hours: hoursCtrl.text,
                    adminActor: widget.activeStaffId,
                  );
              if (saved != null) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Đã bổ sung Hotline vào danh bạ S21!'),
                  ),
                );
              }
            },
            child: const Text('Lưu Hotline'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = ref.watch(mindCheckProvider);

    if (widget.activeSection == 1) {
      return _buildPolicyAndHotlinesSection(context, appState);
    }
    if (widget.activeSection == 2) {
      return _buildAuditSection(context, appState);
    }
    return _buildRbacAndAccountsSection(context, appState);
  }

  Widget _buildRbacAndAccountsSection(
    BuildContext context,
    MindCheckAppState appState,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Phân quyền Vai trò & Bảo vệ Dữ liệu Hệ thống',
                  style: TextStyle(
                    fontSize: 17.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.portalSlateDark,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Tách biệt ranh giới dữ liệu định danh và dữ liệu chăm sóc tinh thần của sinh viên.',
                  style: TextStyle(
                    fontSize: 12.8,
                    color: AppColors.portalMutedText,
                  ),
                ),
                const SizedBox(height: 14),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowColor:
                        WidgetStateProperty.all(AppColors.portalCanvas),
                    columns: const [
                      DataColumn(label: Text('Actor')),
                      DataColumn(label: Text('Chat AI & Sàng lọc cá nhân')),
                      DataColumn(label: Text('Crisis Queue & Lịch hẹn')),
                      DataColumn(label: Text('Thống kê toàn trường')),
                      DataColumn(label: Text('Quản trị & Audit')),
                    ],
                    rows: const [
                      DataRow(cells: [
                        DataCell(Text('Sinh viên',
                            style: TextStyle(fontWeight: FontWeight.w700))),
                        DataCell(Text('✅ Toàn quyền sở hữu & xóa')),
                        DataCell(Text('✅ Tự nguyện đặt lịch')),
                        DataCell(Text('❌ Không truy cập')),
                        DataCell(Text('❌ Không truy cập')),
                      ]),
                      DataRow(cells: [
                        DataCell(Text('Phòng QLSV',
                            style: TextStyle(fontWeight: FontWeight.w700))),
                        DataCell(Text('🚫 CẤM TUYỆT ĐỐI')),
                        DataCell(Text('🚫 CẤM XEM HỒ SƠ CA')),
                        DataCell(Text('✅ Xem khi n >= min_group_size')),
                        DataCell(Text('❌ Không truy cập')),
                      ]),
                      DataRow(cells: [
                        DataCell(Text('Chuyên viên tâm lý',
                            style: TextStyle(fontWeight: FontWeight.w700))),
                        DataCell(Text('🚫 CẤM ĐỌC CHAT')),
                        DataCell(Text('✅ Crisis Queue & Ca được gán')),
                        DataCell(Text('❌ Không truy cập')),
                        DataCell(Text('❌ Không truy cập')),
                      ]),
                      DataRow(cells: [
                        DataCell(Text('Quản trị viên',
                            style: TextStyle(fontWeight: FontWeight.w700))),
                        DataCell(Text('🚫 CẤM ĐỌC CHAT')),
                        DataCell(Text('❌ Không xem nội dung lâm sàng')),
                        DataCell(Text('✅ Cấu hình ngưỡng k-Anonymity')),
                        DataCell(Text('✅ Quản lý RBAC & Audit Logs')),
                      ]),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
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
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Quản lý Tài khoản Cán bộ & Chuyên viên',
                          style: TextStyle(
                            fontSize: 17.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.portalSlateDark,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Cấp quyền Phòng QLSV, Chuyên viên tư vấn tâm lý, Quản trị viên và bật/tắt trạng thái tài khoản.',
                          style: TextStyle(
                            fontSize: 12.8,
                            color: AppColors.portalMutedText,
                          ),
                        ),
                      ],
                    ),
                    FilledButton.icon(
                      onPressed: () => _showUpsertStaffDialog(context),
                      icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                      label: const Text('Thêm nhân sự'),
                    ),
                  ],
                ),
                const Divider(height: 22),
                ...appState.staffDirectory.map(
                  (staff) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: staff.isActive
                          ? const Color(0xFFE0F2FE)
                          : AppColors.portalCanvas,
                      child: Icon(
                        staff.role == 'admin'
                            ? Icons.admin_panel_settings_rounded
                            : (staff.role == 'counselor'
                                ? Icons.psychology_rounded
                                : Icons.analytics_rounded),
                        color: staff.isActive
                            ? AppColors.portalNavy
                            : AppColors.portalMutedText,
                      ),
                    ),
                    title: Text(
                      '${staff.displayName} (${staff.staffId})',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      'Vai trò: ${staff.role.toUpperCase()} • ${staff.unitName} • ${staff.isActive ? "Hoạt động" : "Tạm khóa"}',
                      style: const TextStyle(fontSize: 12.5),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Switch(
                          value: staff.isActive,
                          onChanged: staff.staffId == 'admin_01'
                              ? null
                              : (_) => ref
                                  .read(mindCheckProvider.notifier)
                                  .toggleStaffAccountActive(
                                    staff.staffId,
                                    adminActor: widget.activeStaffId,
                                  ),
                        ),
                        IconButton(
                          tooltip: 'Chỉnh sửa nhân sự',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _showUpsertStaffDialog(
                            context,
                            existing: staff,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPolicyAndHotlinesSection(
    BuildContext context,
    MindCheckAppState appState,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Cấu hình Ngưỡng Ẩn danh Nhóm nhỏ',
                  style: TextStyle(
                    fontSize: 17.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.portalSlateDark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Ngưỡng hiện tại: Tối thiểu ${appState.minGroupSizePolicy} sinh viên trong bộ lọc mới được phép hiển thị số liệu trên Dashboard Phòng QLSV.',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.portalNavy,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Text('5 SV', style: TextStyle(fontWeight: FontWeight.bold)),
                    Expanded(
                      child: Slider(
                        value: appState.minGroupSizePolicy
                            .clamp(5, 25)
                            .toDouble(),
                        min: 5,
                        max: 25,
                        divisions: 20,
                        label: '${appState.minGroupSizePolicy} SV',
                        onChanged: (val) => ref
                            .read(mindCheckProvider.notifier)
                            .updateAnalyticsPolicy(
                              val.round(),
                              widget.activeStaffId,
                            ),
                      ),
                    ),
                    const Text('25 SV', style: TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  children: [8, 10, 15, 20].map((val) {
                    return ChoiceChip(
                      label: Text('Ngưỡng chuẩn $val SV'),
                      selected: appState.minGroupSizePolicy == val,
                      onSelected: (_) => ref
                          .read(mindCheckProvider.notifier)
                          .updateAnalyticsPolicy(val, widget.activeStaffId),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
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
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Danh bạ Đường dây nóng Hỗ trợ Khẩn cấp',
                          style: TextStyle(
                            fontSize: 17.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.portalSlateDark,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Hai số quốc gia 115 và 111 được khóa bảo vệ cố định; Admin có thể bổ sung số trực ban nhà trường.',
                          style: TextStyle(
                            fontSize: 12.8,
                            color: AppColors.portalMutedText,
                          ),
                        ),
                      ],
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => _showAddHotlineDialog(context),
                      icon: const Icon(Icons.add_call, size: 18),
                      label: const Text('Thêm Hotline'),
                    ),
                  ],
                ),
                const Divider(height: 22),
                ...appState.safetyHotlines.map((h) {
                  final isCore = h.hotlineId == 'hotline_115' ||
                      h.hotlineId == 'hotline_111';
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: AppColors.riskHighBg,
                      child: Text(
                        h.phone.length <= 4 ? h.phone : 'SOS',
                        style: const TextStyle(
                          color: AppColors.riskHigh,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    title: Text(
                      '${h.name} — ${h.phone} (${h.hours})',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(h.description),
                    trailing: isCore
                        ? const Chip(
                            visualDensity: VisualDensity.compact,
                            label: Text(
                              'Cố định Quốc gia',
                              style: TextStyle(fontSize: 11),
                            ),
                          )
                        : IconButton(
                            tooltip: 'Xóa Hotline phụ',
                            icon: const Icon(
                              Icons.delete_outline,
                              color: AppColors.riskHigh,
                            ),
                            onPressed: () => ref
                                .read(mindCheckProvider.notifier)
                                .deleteSafetyHotline(
                                  h.hotlineId,
                                  adminActor: widget.activeStaffId,
                                ),
                          ),
                  );
                }),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAuditSection(
    BuildContext context,
    MindCheckAppState appState,
  ) {
    final totalAudits = appState.auditLogs.length;
    final deniedAudits = appState.auditLogs
        .where((l) => l.result.toUpperCase().contains('DENIED'))
        .length;
    final allowedAudits = totalAudits - deniedAudits;

    final filteredAudits = appState.auditLogs.where((log) {
      final actionOk =
          _auditActionFilter == 'ALL' || log.action.contains(_auditActionFilter);
      if (!actionOk) return false;
      if (_auditSearchQuery.isEmpty) return true;
      final q = _auditSearchQuery.toLowerCase();
      return log.actor.toLowerCase().contains(q) ||
          log.action.toLowerCase().contains(q) ||
          log.target.toLowerCase().contains(q) ||
          log.result.toLowerCase().contains(q);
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
                Text(
                  'Nhật ký Hoạt động & Bảo mật Hệ thống • Tổng: $totalAudits (Hợp lệ: $allowedAudits | Chặn: $deniedAudits)',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.portalSlateDark,
                  ),
                ),
                Wrap(
                  spacing: 6,
                  children: [
                    ChoiceChip(
                      label: const Text('Tất cả', style: TextStyle(fontSize: 12)),
                      selected: _auditActionFilter == 'ALL',
                      onSelected: (_) =>
                          setState(() => _auditActionFilter = 'ALL'),
                    ),
                    ChoiceChip(
                      label: const Text('Crisis Queue', style: TextStyle(fontSize: 12)),
                      selected: _auditActionFilter == 'CRISIS',
                      onSelected: (_) =>
                          setState(() => _auditActionFilter = 'CRISIS'),
                    ),
                    ChoiceChip(
                      label: const Text('k-Anonymity', style: TextStyle(fontSize: 12)),
                      selected:
                          _auditActionFilter == 'UPDATE_MIN_GROUP_SIZE_POLICY',
                      onSelected: (_) => setState(
                        () => _auditActionFilter = 'UPDATE_MIN_GROUP_SIZE_POLICY',
                      ),
                    ),
                    ChoiceChip(
                      label: const Text('Chặn DENIED', style: TextStyle(fontSize: 12)),
                      selected: _auditActionFilter == 'DENIED',
                      onSelected: (_) =>
                          setState(() => _auditActionFilter = 'DENIED'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _auditSearchCtrl,
              onChanged: (v) => setState(() => _auditSearchQuery = v.trim()),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded, size: 18),
                hintText: 'Tìm theo Actor, Action, Target hoặc Result...',
                suffixIcon: _auditSearchQuery.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear, size: 16),
                        onPressed: () {
                          _auditSearchCtrl.clear();
                          setState(() => _auditSearchQuery = '');
                        },
                      ),
              ),
            ),
            const Divider(height: 22),
            if (filteredAudits.isEmpty)
              const EmptyStateBanner(
                icon: Icons.receipt_long_outlined,
                title: 'Chưa có sự kiện kiểm toán nào khớp bộ lọc',
                message:
                    'Các thay đổi về phân quyền, ngưỡng k-Anonymity, xử lý Crisis và cảnh báo truy cập trái phép sẽ được ghi lại tại đây.',
              )
            else
              ...filteredAudits.map(
                (log) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    log.result.contains('DENIED')
                        ? Icons.gpp_bad_rounded
                        : Icons.verified_user_outlined,
                    color: log.result.contains('DENIED')
                        ? AppColors.riskHigh
                        : AppColors.riskLow,
                  ),
                  title: Text(
                    '${log.action} -> [${log.result}]',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'Actor: ${log.actor} | Target: ${log.target} | ${log.timestamp.toIso8601String().substring(11, 19)}',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}