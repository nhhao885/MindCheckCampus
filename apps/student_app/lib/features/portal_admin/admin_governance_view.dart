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
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderCol = isDark ? const Color(0xFF1F2D45) : AppColors.portalBorder;
    final activeStaffCount =
        appState.staffDirectory.where((s) => s.isActive).length;
    final deniedCount = appState.auditLogs
        .where((l) => l.result.toUpperCase().contains('DENIED'))
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PortalRoleHeaderBanner(
          role: ActorRole.admin,
          title: 'Quản trị Nhân sự & Phân quyền Hệ thống',
          subtitle:
              'Cấp quyền Phòng QLSV, Chuyên viên tư vấn, Quản trị viên và kiểm soát trạng thái tài khoản.',
          trailing: FilledButton.icon(
            onPressed: () => _showUpsertStaffDialog(context),
            icon: const Icon(Icons.person_add_alt_1_rounded, size: 17),
            label: const Text('Thêm nhân sự'),
          ),
        ),

        // KPI tóm tắt nhanh Quản trị
        LayoutBuilder(
          builder: (context, box) {
            final maxW = box.maxWidth;
            final double w = maxW >= 900
                ? (maxW - 24) / 3
                : (maxW >= 560 ? (maxW - 12) / 2 : maxW);
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: w,
                  child: PortalKpiCard(
                    title: 'Nhân sự đang hoạt động',
                    value: '$activeStaffCount / ${appState.staffDirectory.length}',
                    subtitle: 'Tài khoản nhân sự được cấp phép',
                    icon: Icons.groups_rounded,
                    accentColor: AppColors.portalNavy,
                  ),
                ),
                SizedBox(
                  width: w,
                  child: PortalKpiCard(
                    title: 'Ngưỡng ẩn danh k-Anonymity',
                    value: '${appState.minGroupSizePolicy} SV',
                    subtitle: 'Áp dụng cho biểu đồ Phòng QLSV',
                    icon: Icons.shield_outlined,
                    accentColor: AppColors.riskLow,
                  ),
                ),
                SizedBox(
                  width: w,
                  child: PortalKpiCard(
                    title: 'Nhật ký bảo mật hệ thống',
                    value: '${appState.auditLogs.length}',
                    subtitle: '$deniedCount cảnh báo truy cập bị chặn',
                    icon: Icons.receipt_long_rounded,
                    accentColor: deniedCount > 0
                        ? AppColors.riskHigh
                        : AppColors.portalAdminAccent,
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 14),

        // 1. Đưa Quản lý Tài khoản lên đầu trang theo ưu tiên thao tác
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
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Danh sách Tài khoản Cán bộ & Chuyên viên',
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: cs.onSurface,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Bật/tắt quyền truy cập nhanh hoặc cập nhật thông tin đơn vị công tác.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    PortalStatusPill(
                      label: '${appState.staffDirectory.length} tài khoản',
                      color: AppColors.portalNavy,
                    ),
                  ],
                ),
                const Divider(height: 22),
                ...appState.staffDirectory.map((staff) {
                  final (Color roleColor, IconData roleIcon, String roleName) =
                      switch (staff.role) {
                    'admin' => (
                        isDark
                            ? const Color(0xFF94A3B8)
                            : AppColors.portalAdminAccent,
                        Icons.admin_panel_settings_rounded,
                        'Quản trị viên',
                      ),
                    'counselor' => (
                        isDark
                            ? const Color(0xFFA78BFA)
                            : AppColors.portalCounselorAccent,
                        Icons.psychology_rounded,
                        'Chuyên viên tâm lý',
                      ),
                    _ => (
                        isDark
                            ? const Color(0xFF60A5FA)
                            : AppColors.portalNavy,
                        Icons.insights_rounded,
                        'Phòng QLSV',
                      ),
                  };

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      tileColor: isDark
                          ? const Color(0xFF152036)
                          : AppColors.portalCanvas,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: borderCol),
                      ),
                      leading: Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: roleColor.withValues(
                            alpha: staff.isActive ? (isDark ? 0.18 : 0.10) : 0.06,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          roleIcon,
                          color: staff.isActive
                              ? roleColor
                              : cs.onSurfaceVariant,
                          size: 20,
                        ),
                      ),
                      title: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            staff.displayName,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.8,
                              color: cs.onSurface,
                            ),
                          ),
                          Text(
                            '(${staff.staffId})',
                            style: TextStyle(
                              fontSize: 12,
                              color: cs.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            PortalStatusPill(
                              label: roleName,
                              color: roleColor,
                            ),
                            PortalStatusPill(
                              label: staff.isActive ? 'Hoạt động' : 'Tạm khóa',
                              color: staff.isActive
                                  ? AppColors.riskLow
                                  : AppColors.riskMedium,
                            ),
                            Text(
                              staff.unitName,
                              style: TextStyle(
                                fontSize: 12,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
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
                            icon: const Icon(Icons.edit_outlined, size: 19),
                            onPressed: () => _showUpsertStaffDialog(
                              context,
                              existing: staff,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),

        // 2. Ma trận phân quyền RBAC thu gọn thành mục đóng/mở khi cần xem
        Card(
          clipBehavior: Clip.antiAlias,
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              initiallyExpanded: false,
              tilePadding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
              childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
              leading: Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF1E293B)
                      : AppColors.portalAdminSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.security_rounded,
                  size: 19,
                  color: cs.onSurface,
                ),
              ),
              title: Text(
                'Ma trận Phân quyền Vai trò & Bảo vệ Dữ liệu (RBAC)',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: cs.onSurface,
                ),
              ),
              subtitle: Text(
                '4 vai trò • Tách biệt ranh giới định danh và chăm sóc tinh thần sinh viên (Bấm để xem)',
                style: TextStyle(
                  fontSize: 12,
                  color: cs.onSurfaceVariant,
                ),
              ),
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowColor: WidgetStateProperty.all(
                      isDark
                          ? const Color(0xFF162238)
                          : AppColors.portalCanvas,
                    ),
                    columns: const [
                      DataColumn(label: Text('Vai trò')),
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
                        DataCell(Text('🚫 Cấm tuyệt đối')),
                        DataCell(Text('🚫 Cấm xem hồ sơ ca')),
                        DataCell(Text('✅ Xem khi n >= min_group_size')),
                        DataCell(Text('❌ Không truy cập')),
                      ]),
                      DataRow(cells: [
                        DataCell(Text('Chuyên viên tâm lý',
                            style: TextStyle(fontWeight: FontWeight.w700))),
                        DataCell(Text('🚫 Cấm đọc chat')),
                        DataCell(Text('✅ Crisis Queue & Ca được gán')),
                        DataCell(Text('❌ Không truy cập')),
                        DataCell(Text('❌ Không truy cập')),
                      ]),
                      DataRow(cells: [
                        DataCell(Text('Quản trị viên',
                            style: TextStyle(fontWeight: FontWeight.w700))),
                        DataCell(Text('🚫 Cấm đọc chat')),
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
      ],
    );
  }

  Widget _buildPolicyAndHotlinesSection(
    BuildContext context,
    MindCheckAppState appState,
  ) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderCol = isDark ? const Color(0xFF1F2D45) : AppColors.portalBorder;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PortalRoleHeaderBanner(
          role: ActorRole.admin,
          title: 'Chính sách Ẩn danh & Đường dây nóng Khẩn cấp',
          subtitle:
              'Điều chỉnh ngưỡng ẩn danh k-Anonymity và danh bạ hỗ trợ khẩn cấp S21 hiển thị cho sinh viên.',
          trailing: FilledButton.tonalIcon(
            onPressed: () => _showAddHotlineDialog(context),
            icon: const Icon(Icons.add_call, size: 17),
            label: const Text('Thêm Hotline'),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Cấu hình Ngưỡng Ẩn danh Nhóm nhỏ',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: cs.onSurface,
                        ),
                      ),
                    ),
                    PortalStatusPill(
                      label: 'Ngưỡng hiện tại: ${appState.minGroupSizePolicy} SV',
                      color: AppColors.portalNavy,
                      icon: Icons.shield_outlined,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Tối thiểu ${appState.minGroupSizePolicy} sinh viên trong bộ lọc mới được phép hiển thị số liệu trên Dashboard Phòng QLSV.',
                  style: TextStyle(
                    fontSize: 13,
                    color: cs.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Text('5 SV',
                        style: TextStyle(fontWeight: FontWeight.bold)),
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
                    const Text('25 SV',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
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
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Danh bạ Đường dây nóng Hỗ trợ Khẩn cấp (S21)',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: cs.onSurface,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Hai số quốc gia 115 và 111 được khóa bảo vệ cố định; Admin có thể bổ sung số trực ban nhà trường.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: cs.onSurfaceVariant,
                  ),
                ),
                const Divider(height: 22),
                ...appState.safetyHotlines.map((h) {
                  final isCore = h.hotlineId == 'hotline_115' ||
                      h.hotlineId == 'hotline_111';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      tileColor: isDark
                          ? const Color(0xFF152036)
                          : AppColors.portalCanvas,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: borderCol),
                      ),
                      leading: Container(
                        width: 42,
                        height: 42,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.riskHigh
                              .withValues(alpha: isDark ? 0.20 : 0.10),
                          borderRadius: BorderRadius.circular(10),
                        ),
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
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.8,
                          color: cs.onSurface,
                        ),
                      ),
                      subtitle: Text(
                        h.description,
                        style: TextStyle(
                          fontSize: 12.2,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      trailing: isCore
                          ? const PortalStatusPill(
                              label: 'Cố định Quốc gia',
                              color: AppColors.riskHigh,
                              icon: Icons.lock_outline_rounded,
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
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderCol = isDark ? const Color(0xFF1F2D45) : AppColors.portalBorder;
    final totalAudits = appState.auditLogs.length;
    final deniedAudits = appState.auditLogs
        .where((l) => l.result.toUpperCase().contains('DENIED'))
        .length;
    final allowedAudits = totalAudits - deniedAudits;

    final filteredAudits = appState.auditLogs.where((log) {
      final actionOk = _auditActionFilter == 'ALL' ||
          log.action.contains(_auditActionFilter) ||
          log.result.contains(_auditActionFilter);
      if (!actionOk) return false;
      if (_auditSearchQuery.isEmpty) return true;
      final q = _auditSearchQuery.toLowerCase();
      return log.actor.toLowerCase().contains(q) ||
          log.action.toLowerCase().contains(q) ||
          log.target.toLowerCase().contains(q) ||
          log.result.toLowerCase().contains(q);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PortalRoleHeaderBanner(
          role: ActorRole.admin,
          title: 'Nhật ký Hoạt động & Bảo mật Hệ thống',
          subtitle:
              'Theo dõi thay đổi phân quyền, cấu hình ngưỡng ẩn danh, tiếp nhận Crisis và truy cập bị chặn.',
          trailing: Wrap(
            spacing: 6,
            children: [
              PortalStatusPill(
                label: 'Hợp lệ: $allowedAudits',
                color: AppColors.riskLow,
              ),
              PortalStatusPill(
                label: 'Chặn: $deniedAudits',
                color: AppColors.riskHigh,
              ),
            ],
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ChoiceChip(
                      label: Text(
                        'Tất cả ($totalAudits)',
                        style: const TextStyle(fontSize: 12),
                      ),
                      selected: _auditActionFilter == 'ALL',
                      onSelected: (_) =>
                          setState(() => _auditActionFilter = 'ALL'),
                    ),
                    ChoiceChip(
                      label: const Text('Crisis Queue',
                          style: TextStyle(fontSize: 12)),
                      selected: _auditActionFilter == 'CRISIS',
                      onSelected: (_) =>
                          setState(() => _auditActionFilter = 'CRISIS'),
                    ),
                    ChoiceChip(
                      label: const Text('k-Anonymity',
                          style: TextStyle(fontSize: 12)),
                      selected:
                          _auditActionFilter == 'UPDATE_MIN_GROUP_SIZE_POLICY',
                      onSelected: (_) => setState(
                        () => _auditActionFilter =
                            'UPDATE_MIN_GROUP_SIZE_POLICY',
                      ),
                    ),
                    ChoiceChip(
                      label: const Text('Chặn DENIED',
                          style: TextStyle(fontSize: 12)),
                      selected: _auditActionFilter == 'DENIED',
                      onSelected: (_) =>
                          setState(() => _auditActionFilter = 'DENIED'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _auditSearchCtrl,
                  onChanged: (v) =>
                      setState(() => _auditSearchQuery = v.trim()),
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
                  ...filteredAudits.map((log) {
                    final isDenied = log.result.toUpperCase().contains('DENIED');
                    final accent =
                        isDenied ? AppColors.riskHigh : AppColors.riskLow;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: isDenied
                            ? (isDark
                                ? const Color(0xFF2B141A)
                                : const Color(0xFFFFF5F5))
                            : (isDark
                                ? const Color(0xFF152036)
                                : AppColors.portalCanvas),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: isDenied
                              ? AppColors.riskHigh.withValues(alpha: 0.4)
                              : borderCol,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            isDenied
                                ? Icons.gpp_bad_rounded
                                : Icons.verified_user_outlined,
                            color: accent,
                            size: 19,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      log.action,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                        color: cs.onSurface,
                                      ),
                                    ),
                                    PortalStatusPill(
                                      label: log.result,
                                      color: accent,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Tác nhân: ${log.actor} • Đối tượng: ${log.target} • ${log.timestamp.toIso8601String().substring(11, 19)}',
                                  style: TextStyle(
                                    fontSize: 11.8,
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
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
}