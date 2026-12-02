import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/state_provider.dart';
import '../../app/theme.dart';
import '../../core/widgets/mindcheck_widgets.dart';
import '../../shared/campus_catalog.dart';
import '../../shared/models.dart';

class _TopicChartItem {
  final String label;
  final double pct;
  final Color color;
  const _TopicChartItem(this.label, this.pct, this.color);
}

class _PeriodOption {
  final String key;
  final String label;
  const _PeriodOption(this.key, this.label);
}

class QlsvDashboardView extends ConsumerStatefulWidget {
  final String activeStaffId;
  final int activeSection; // 0 = Tổng quan ẩn danh, 1 = Thư viện kiến thức
  final String facultyFilter;
  final String academicYearFilter;
  final String periodFilter;
  final ValueChanged<String> onFacultyChanged;
  final ValueChanged<String> onYearChanged;
  final ValueChanged<String> onPeriodChanged;

  const QlsvDashboardView({
    super.key,
    required this.activeStaffId,
    required this.activeSection,
    required this.facultyFilter,
    required this.academicYearFilter,
    required this.periodFilter,
    required this.onFacultyChanged,
    required this.onYearChanged,
    required this.onPeriodChanged,
  });

  @override
  ConsumerState<QlsvDashboardView> createState() => _QlsvDashboardViewState();
}

class _QlsvDashboardViewState extends ConsumerState<QlsvDashboardView> {
  static const List<_PeriodOption> _periods = [
    _PeriodOption('ALL', 'Toàn thời gian'),
    _PeriodOption('7d', '7 ngày qua'),
    _PeriodOption('30d', '30 ngày qua'),
    _PeriodOption('semester', 'Học kỳ này'),
  ];

  void _showExportCsvDialog(
    BuildContext context, {
    required bool isSuppressed,
    required int sampleSize,
    required int minGroup,
    required int totalScreenings,
    required int totalHighRisk,
    required String highRiskPct,
    required int totalConnected,
    required int moodCount,
    required String avgMoodStr,
    required int cbtCompleted,
  }) {
    final nowStr = DateTime.now().toIso8601String().substring(0, 10);
    final csvContent = isSuppressed
        ? 'ngay_bao_cao,khoa,nam_hoc,ky_thong_ke,co_mau_n,nguong_k_anonymity,trang_thai\n'
            '$nowStr,${widget.facultyFilter},${widget.academicYearFilter},${widget.periodFilter},$sampleSize,$minGroup,LOCKED_K_ANONYMITY'
        : 'ngay_bao_cao,khoa,nam_hoc,ky_thong_ke,tong_sang_loc,nguy_co_can_chu_y,ty_le_nguy_co_pct,ket_noi_tu_van,luot_checkin_cam_xuc,diem_cam_xuc_tb,hoan_thanh_cbt,co_chua_pii\n'
            '$nowStr,${widget.facultyFilter},${widget.academicYearFilter},${widget.periodFilter},$totalScreenings,$totalHighRisk,$highRiskPct,$totalConnected,$moodCount,$avgMoodStr,$cbtCompleted,FALSE';

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xuất Báo cáo Thống kê Ẩn danh (CSV)'),
        content: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isSuppressed
                    ? 'Nhóm lọc hiện tại (n = $sampleSize < ngưỡng $minGroup) đang khóa theo k-Anonymity.'
                    : 'Dữ liệu tổng hợp ẩn danh từ vùng Anon_Clinical (cam kết 0% PII, không chứa hội thoại hay điểm cá nhân):',
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.portalCanvas,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.portalBorder),
                ),
                child: SelectableText(
                  csvContent,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Đóng'),
          ),
          FilledButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: csvContent));
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Đã sao chép báo cáo CSV ẩn danh vào bộ nhớ tạm!'),
                ),
              );
            },
            icon: const Icon(Icons.copy_rounded, size: 17),
            label: const Text('Sao chép CSV'),
          ),
        ],
      ),
    );
  }

  void _showArticleEditorDialog(
    BuildContext context, {
    KnowledgeArticleModel? existing,
  }) {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final catCtrl = TextEditingController(
      text: existing?.category ?? 'Kỹ năng Tự chăm sóc',
    );
    final sumCtrl = TextEditingController(text: existing?.summary ?? '');
    final contentCtrl = TextEditingController(text: existing?.content ?? '');
    final srcCtrl = TextEditingController(
      text: existing?.verifiedSource ?? 'Phòng Quản lý Sinh viên & Tư vấn Tâm lý',
    );

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          existing == null
              ? 'Thêm bài viết Thư viện Kiến thức'
              : 'Chỉnh sửa bài viết Kiến thức',
        ),
        content: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: SizedBox(
            width: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tiêu đề bài viết hướng dẫn',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: catCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Chủ đề (VD: Học tập & Thi cử, Giấc ngủ)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: sumCtrl,
                  decoration: const InputDecoration(labelText: 'Tóm tắt ngắn gọn'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: contentCtrl,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Nội dung hướng dẫn chi tiết',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: srcCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nguồn kiểm duyệt chuyên môn',
                  ),
                ),
              ],
            ),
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
                  .upsertKnowledgeArticle(
                    id: existing?.id,
                    title: titleCtrl.text,
                    category: catCtrl.text,
                    summary: sumCtrl.text,
                    content: contentCtrl.text,
                    verifiedSource: srcCtrl.text,
                    actor: widget.activeStaffId,
                  );
              if (saved != null) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Đã lưu bài viết và đồng bộ sang Thư viện Sinh viên!',
                    ),
                  ),
                );
              }
            },
            child: const Text('Lưu bài viết'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = ref.watch(mindCheckProvider);

    if (widget.activeSection == 1) {
      return _buildKnowledgeResourcesSection(context, appState);
    }

    final serverMatch = appState.serverAnalytics != null &&
            appState.serverAnalytics!.faculty == widget.facultyFilter &&
            appState.serverAnalytics!.academicYear == widget.academicYearFilter &&
            appState.serverAnalytics!.period == widget.periodFilter
        ? appState.serverAnalytics
        : null;

    final now = DateTime.now();
    final filteredScreenings = appState.screeningHistory.where((r) {
      final facOk =
          widget.facultyFilter == 'ALL' || r.faculty == widget.facultyFilter;
      final yrOk = widget.academicYearFilter == 'ALL' ||
          r.academicYear == widget.academicYearFilter;
      bool periodOk = true;
      if (widget.periodFilter == '7d') {
        periodOk = now.difference(r.completedAt).inDays <= 7;
      } else if (widget.periodFilter == '30d') {
        periodOk = now.difference(r.completedAt).inDays <= 30;
      } else if (widget.periodFilter == 'semester') {
        periodOk = now.difference(r.completedAt).inDays <= 120;
      }
      return facOk && yrOk && periodOk;
    }).toList();

    final minGroup = serverMatch?.minGroupSize ?? appState.minGroupSizePolicy;
    final sampleSize = serverMatch?.sampleSize ?? filteredScreenings.length;
    final isSuppressed = serverMatch?.suppressed ?? (sampleSize < minGroup);

    final totalScreenings =
        serverMatch?.totalScreenings ?? filteredScreenings.length;
    final totalHighRisk = serverMatch?.highRiskCount ??
        filteredScreenings.where((r) => r.requiresAttention).length;
    final highRiskPct = totalScreenings > 0
        ? ((totalHighRisk / totalScreenings) * 100).toStringAsFixed(1)
        : '0.0';
    final totalConnected = serverMatch?.connectedBookingsCount ??
        appState.bookings
            .where((b) => b.status != 'canceled' && b.status != 'declined')
            .length;
    final conversionRate =
        serverMatch != null && serverMatch.bookingConversionRate > 0
            ? serverMatch.bookingConversionRate.toStringAsFixed(1)
            : (totalScreenings > 0
                ? ((totalConnected / totalScreenings) * 100)
                    .clamp(0.0, 100.0)
                    .toStringAsFixed(1)
                : '0.0');

    final moodCount =
        serverMatch?.moodCheckinCount ?? appState.moodEntries.length;
    final avgMood = serverMatch != null && serverMatch.avgMoodLevel > 0
        ? serverMatch.avgMoodLevel
        : (appState.moodEntries.isEmpty
            ? 0.0
            : appState.moodEntries
                    .map((e) => e.moodLevel)
                    .reduce((a, b) => a + b) /
                appState.moodEntries.length);
    final avgMoodStr = avgMood.toStringAsFixed(1);
    final cbtCompleted = serverMatch?.cbtCompletedCount ??
        appState.dailyActivities.where((a) => a.status == 'completed').length;

    final List<_TopicChartItem> topics;
    if (serverMatch != null && serverMatch.topTopics.isNotEmpty) {
      const palette = [
        AppColors.portalNavy,
        AppColors.riskLow,
        AppColors.riskMedium,
        Color(0xFF7C3AED),
      ];
      topics = List.generate(serverMatch.topTopics.length, (idx) {
        final item = serverMatch.topTopics[idx];
        return _TopicChartItem(
          item.topic,
          (item.percentage / 100.0).clamp(0.0, 1.0),
          palette[idx % palette.length],
        );
      });
    } else {
      final gadCount =
          filteredScreenings.where((r) => r.toolId == 'GAD-7').length;
      final phqCount =
          filteredScreenings.where((r) => r.toolId == 'PHQ-9').length;
      final dassCount =
          filteredScreenings.where((r) => r.toolId == 'DASS-21').length;
      final denom = totalScreenings > 0 ? totalScreenings : 1;
      topics = [
        _TopicChartItem(
          'Lo âu học đường — GAD-7 ($gadCount lượt)',
          (gadCount / denom).clamp(0.0, 1.0),
          AppColors.portalNavy,
        ),
        _TopicChartItem(
          'Khí sắc & Giấc ngủ — PHQ-9 ($phqCount lượt)',
          (phqCount / denom).clamp(0.0, 1.0),
          AppColors.riskLow,
        ),
        _TopicChartItem(
          'Căng thẳng đa chiều — DASS-21 ($dassCount lượt)',
          (dassCount / denom).clamp(0.0, 1.0),
          AppColors.riskMedium,
        ),
      ];
    }

    final lowCount =
        filteredScreenings.where((r) => !r.requiresAttention).length;
    final moderateCount = filteredScreenings
        .where(
          (r) =>
              r.requiresAttention &&
              (r.maxScore > 0 && r.score / r.maxScore < 0.7),
        )
        .length;
    final highCount = filteredScreenings
        .where(
          (r) =>
              r.requiresAttention &&
              (r.maxScore > 0 && r.score / r.maxScore >= 0.7),
        )
        .length;

    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderCol = isDark ? const Color(0xFF1F2D45) : AppColors.portalBorder;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PortalRoleHeaderBanner(
          role: ActorRole.ctsv,
          title: 'Thống kê Sức khỏe Tinh thần Toàn trường',
          subtitle:
              'Số liệu tổng hợp ẩn danh theo khoa và niên khóa • 0% thông tin định danh cá nhân.',
          trailing: FilledButton.tonalIcon(
            onPressed: () => _showExportCsvDialog(
              context,
              isSuppressed: isSuppressed,
              sampleSize: sampleSize,
              minGroup: minGroup,
              totalScreenings: totalScreenings,
              totalHighRisk: totalHighRisk,
              highRiskPct: highRiskPct,
              totalConnected: totalConnected,
              moodCount: moodCount,
              avgMoodStr: avgMoodStr,
              cbtCompleted: cbtCompleted,
            ),
            icon: const Icon(Icons.download_rounded, size: 17),
            label: const Text('Xuất CSV ẩn danh'),
          ),
        ),

        // Thanh bộ lọc gọn liền mạch kèm trạng thái k-Anonymity
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 230,
                      child: DropdownButtonFormField<String>(
                        initialValue: widget.facultyFilter,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Khoa',
                          prefixIcon:
                              Icon(Icons.account_balance_outlined, size: 17),
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: 'ALL',
                            child: Text('Toàn trường (7 Khoa)'),
                          ),
                          ...CampusCatalog.faculties.map(
                            (f) => DropdownMenuItem(
                              value: f.code,
                              child: Text(
                                '${f.name} (${f.code})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) widget.onFacultyChanged(v);
                        },
                      ),
                    ),
                    SizedBox(
                      width: 185,
                      child: DropdownButtonFormField<String>(
                        initialValue: widget.academicYearFilter,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Niên khóa',
                          prefixIcon:
                              Icon(Icons.school_outlined, size: 17),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'ALL', child: Text('Tất cả')),
                          DropdownMenuItem(
                            value: 'Nam_1',
                            child: Text('Sinh viên Năm 1'),
                          ),
                          DropdownMenuItem(
                            value: 'Nam_2',
                            child: Text('Sinh viên Năm 2'),
                          ),
                          DropdownMenuItem(
                            value: 'Nam_3',
                            child: Text('Sinh viên Năm 3'),
                          ),
                          DropdownMenuItem(
                            value: 'Nam_4',
                            child: Text('Sinh viên Năm 4'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) widget.onYearChanged(v);
                        },
                      ),
                    ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _periods.map((p) {
                        return ChoiceChip(
                          label: Text(
                            p.label,
                            style: const TextStyle(fontSize: 12),
                          ),
                          selected: widget.periodFilter == p.key,
                          onSelected: (_) => widget.onPeriodChanged(p.key),
                        );
                      }).toList(),
                    ),
                    PortalStatusPill(
                      label: isSuppressed
                          ? 'k-Anonymity khóa ($sampleSize/$minGroup)'
                          : 'Đạt chuẩn ẩn danh (n = $sampleSize)',
                      color: isSuppressed
                          ? AppColors.riskMedium
                          : AppColors.riskLow,
                      icon: isSuppressed
                          ? Icons.lock_outline_rounded
                          : Icons.verified_user_outlined,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),

        if (isSuppressed)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF281F12)
                  : const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.riskMedium.withValues(alpha: 0.45),
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(13),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(width: 4.5, color: AppColors.riskMedium),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.riskMedium
                                    .withValues(alpha: isDark ? 0.2 : 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.lock_person_rounded,
                                color: AppColors.riskMedium,
                                size: 26,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Đã khóa hiển thị biểu đồ để bảo vệ quyền riêng tư nhóm nhỏ',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: isDark
                                          ? const Color(0xFFFCD34D)
                                          : const Color(0xFF92400E),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Nhóm lọc (${widget.facultyFilter} / ${widget.academicYearFilter}) hiện có cỡ mẫu n = $sampleSize < ngưỡng an toàn min_group_size = $minGroup do Quản trị viên cấu hình. Toàn bộ KPI và biểu đồ chi tiết được tự động ẩn để ngăn suy luận danh tính sinh viên.',
                                    style: TextStyle(
                                      height: 1.45,
                                      fontSize: 13,
                                      color: cs.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: LinearProgressIndicator(
                                      value: minGroup > 0
                                          ? (sampleSize / minGroup)
                                              .clamp(0.04, 1.0)
                                          : 0.04,
                                      minHeight: 7,
                                      color: AppColors.riskMedium,
                                      backgroundColor: AppColors.riskMedium
                                          .withValues(alpha: 0.18),
                                    ),
                                  ),
                                ],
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
          )
        else ...[
          LayoutBuilder(
            builder: (context, box) {
              final maxW = box.maxWidth;
              final double cardWidth = maxW >= 1120
                  ? (maxW - 36) / 4
                  : (maxW >= 620 ? (maxW - 12) / 2 : maxW);
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: cardWidth,
                    child: PortalKpiCard(
                      title: 'Tổng lượt sàng lọc tự nguyện',
                      value: '$totalScreenings',
                      subtitle: 'Cỡ mẫu hợp lệ n = $sampleSize >= $minGroup',
                      icon: Icons.assignment_turned_in_rounded,
                      accentColor: AppColors.riskLow,
                    ),
                  ),
                  SizedBox(
                    width: cardWidth,
                    child: PortalKpiCard(
                      title: 'Nguy cơ cần chú ý',
                      value: '$totalHighRisk ($highRiskPct%)',
                      subtitle: 'Tỷ lệ vượt ngưỡng khuyến nghị hỗ trợ',
                      icon: Icons.warning_amber_rounded,
                      accentColor: AppColors.riskHigh,
                    ),
                  ),
                  SizedBox(
                    width: cardWidth,
                    child: PortalKpiCard(
                      title: 'Kết nối chuyên gia tư vấn',
                      value: '$totalConnected ($conversionRate%)',
                      subtitle: 'Tổng ca đặt lịch & tỷ lệ chuyển đổi',
                      icon: Icons.handshake_outlined,
                      accentColor: AppColors.portalNavy,
                    ),
                  ),
                  SizedBox(
                    width: cardWidth,
                    child: PortalKpiCard(
                      title: 'Check-in & CBT ẩn danh',
                      value: '$moodCount • $avgMoodStr/5',
                      subtitle: '$cbtCompleted bài tập tự chăm sóc hoàn tất',
                      icon: Icons.self_improvement_rounded,
                      accentColor: AppColors.portalCounselorAccent,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 900;
              final maxCount = [lowCount, moderateCount, highCount, 1]
                  .reduce((a, b) => a > b ? a : b);

              final barCard = Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Phân tầng mức độ sàng lọc toàn trường',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: cs.onSurface,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Tổng hợp từ $totalScreenings phiếu sàng lọc hợp lệ (n >= $minGroup)',
                        style: TextStyle(
                          fontSize: 12.2,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        height: 195,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            Expanded(
                              child: _buildBar(
                                'Ổn định / Nhẹ',
                                (lowCount / maxCount * 135).clamp(14.0, 140.0),
                                '$lowCount',
                                AppColors.riskLow,
                              ),
                            ),
                            Expanded(
                              child: _buildBar(
                                'Trung bình',
                                (moderateCount / maxCount * 135)
                                    .clamp(14.0, 140.0),
                                '$moderateCount',
                                AppColors.riskMedium,
                              ),
                            ),
                            Expanded(
                              child: _buildBar(
                                'Ưu tiên hỗ trợ',
                                (highCount / maxCount * 135).clamp(14.0, 140.0),
                                '$highCount',
                                AppColors.riskHigh,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );

              final topicCard = Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Phân bổ công cụ & nhóm chủ đề quan tâm',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: cs.onSurface,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ...topics.map(
                        (t) => Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      t.label,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                        color: cs.onSurface,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${(t.pct * 100).round()}%',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: t.color,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  value: t.pct,
                                  minHeight: 10,
                                  color: t.color,
                                  backgroundColor:
                                      borderCol.withValues(alpha: 0.7),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );

              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: barCard),
                    const SizedBox(width: 14),
                    Expanded(flex: 2, child: topicCard),
                  ],
                );
              }
              return Column(
                children: [barCard, const SizedBox(height: 12), topicCard],
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildKnowledgeResourcesSection(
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
          role: ActorRole.ctsv,
          title: 'Thư viện Kiến thức & Tài nguyên Sinh viên',
          subtitle:
              'Biên tập bài viết chăm sóc sức khỏe tinh thần hiển thị trực tiếp trên ứng dụng Sinh viên.',
          trailing: FilledButton.icon(
            onPressed: () => _showArticleEditorDialog(context),
            icon: const Icon(Icons.post_add_rounded, size: 17),
            label: const Text('Thêm bài viết mới'),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (appState.articles.isEmpty)
                  const EmptyStateBanner(
                    icon: Icons.menu_book_outlined,
                    title: 'Chưa có tài nguyên nào',
                    message:
                        'Nhấn "Thêm bài viết mới" để xuất bản nội dung cho sinh viên.',
                  )
                else
                  ...appState.articles.map(
                    (art) => Padding(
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
                          width: 38,
                          height: 38,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF172554)
                                : AppColors.portalNavySoft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.menu_book_rounded,
                            color: isDark
                                ? const Color(0xFF60A5FA)
                                : AppColors.portalNavy,
                            size: 19,
                          ),
                        ),
                        title: Text(
                          art.title,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.8,
                            color: cs.onSurface,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              PortalStatusPill(
                                label: art.category,
                                color: isDark
                                    ? const Color(0xFF60A5FA)
                                    : AppColors.portalNavy,
                              ),
                              Text(
                                'Nguồn: ${art.verifiedSource}',
                                style: TextStyle(
                                  fontSize: 11.8,
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Chỉnh sửa bài viết',
                              icon: const Icon(Icons.edit_outlined, size: 19),
                              onPressed: () => _showArticleEditorDialog(
                                context,
                                existing: art,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Xóa bài viết',
                              icon: const Icon(
                                Icons.delete_outline,
                                color: AppColors.riskHigh,
                                size: 20,
                              ),
                              onPressed: () => ref
                                  .read(mindCheckProvider.notifier)
                                  .deleteKnowledgeArticle(
                                    art.id,
                                    actor: widget.activeStaffId,
                                  ),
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
      ],
    );
  }

  Widget _buildBar(String label, double height, String countLabel, Color color) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          countLabel,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: 44,
          height: height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
        ),
      ],
    );
  }
}