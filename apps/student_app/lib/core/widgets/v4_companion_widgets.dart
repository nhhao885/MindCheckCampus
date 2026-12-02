import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../shared/local_preferences.dart';
import '../../shared/models.dart';
import '../theme/app_tokens.dart';
import 'ruri_stickers.dart';

/// Mở liên kết ngoài (Google Calendar deeplink, OAuth URL) an toàn đa nền tảng (Android, Chrome Web, Desktop).
Future<bool> launchSafeExternalUrl(BuildContext context, String rawUrl) async {
  final cleaned = rawUrl.trim();
  if (cleaned.isEmpty) return false;
  final uri = Uri.tryParse(cleaned);
  if (uri == null) return false;
  try {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (ok) return true;
  } catch (_) {}
  await Clipboard.setData(ClipboardData(text: cleaned));
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Đã sao chép liên kết vào bộ nhớ tạm để mở trên trình duyệt.'),
      ),
    );
  }
  return false;
}

/// Gọi số khẩn cấp `tel:115` / `tel:111` an toàn đa nền tảng kèm fallback native & clipboard.
Future<void> launchSafeEmergencyCall(
  BuildContext context,
  String phone,
  String label,
) async {
  final digits = phone.trim().replaceAll(RegExp(r'[^\d\+]'), '');
  if (digits.isEmpty) return;
  final telUri = Uri(scheme: 'tel', path: digits);
  try {
    if (await launchUrl(telUri)) return;
  } catch (_) {}
  final dialed = await MindCheckDeviceLauncher.dialEmergencyNumber(digits);
  if (dialed) return;
  await Clipboard.setData(ClipboardData(text: digits));
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Đã sao chép số khẩn cấp $digits ($label). Hãy gọi ngay!'),
      ),
    );
  }
}

String formatScheduleRangeVi(String startIso, String endIso) {
  final s = DateTime.tryParse(startIso)?.toLocal();
  final e = DateTime.tryParse(endIso)?.toLocal();
  if (s == null) return startIso;
  final dd = s.day.toString().padLeft(2, '0');
  final mm = s.month.toString().padLeft(2, '0');
  final sh = s.hour.toString().padLeft(2, '0');
  final sm = s.minute.toString().padLeft(2, '0');
  if (e == null) return '$dd/$mm • $sh:$sm';
  final eh = e.hour.toString().padLeft(2, '0');
  final em = e.minute.toString().padLeft(2, '0');
  return '$dd/$mm • $sh:$sm – $eh:$em';
}

IconData categoryIconForSchedule(String category) {
  return switch (category) {
    'exam' => Icons.quiz_outlined,
    'work' => Icons.work_outline_rounded,
    'self_care' => Icons.spa_outlined,
    'study' => Icons.menu_book_rounded,
    _ => Icons.event_note_rounded,
  };
}

String categoryLabelVi(String category) {
  return switch (category) {
    'exam' => 'Thi / Kiểm tra',
    'work' => 'Làm thêm',
    'self_care' => 'Tự chăm sóc',
    'study' => 'Học tập / Đồ án',
    _ => 'Lịch cá nhân',
  };
}

/// 1. Banner Khẩn cấp Cố định (khi crisis_triggered = true)
class StickyCrisisBanner extends StatelessWidget {
  final CrisisAlertModel? alert;
  final VoidCallback onBookCounselor;
  final VoidCallback onOpenSafetyScreen;
  final VoidCallback onDismiss;

  const StickyCrisisBanner({
    super.key,
    this.alert,
    required this.onBookCounselor,
    required this.onOpenSafetyScreen,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF3B1219) : AppColors.riskHighBg;
    final borderColor =
        isDark ? const Color(0xFF991B1B) : const Color(0xFFFCA5A5);
    final titleColor = isDark ? const Color(0xFFFECACA) : AppColors.riskCritical;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(bottom: BorderSide(color: borderColor, width: 1.2)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.emergency_rounded,
                    color: AppColors.riskHigh,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      alert != null
                          ? 'Hỗ trợ khẩn cấp đang bật (${alert!.caseCode}) — Bạn không một mình'
                          : 'Hỗ trợ an toàn khẩn cấp 24/7 — Bạn không một mình',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: titleColor,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    constraints:
                        const BoxConstraints(minWidth: 28, minHeight: 28),
                    padding: EdgeInsets.zero,
                    tooltip: 'Thu gọn banner',
                    onPressed: onDismiss,
                    icon: Icon(Icons.close_rounded, size: 17, color: titleColor),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.riskHigh,
                      foregroundColor: Colors.white,
                      visualDensity: VisualDensity.compact,
                      minimumSize: const Size(52, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    onPressed: () =>
                        launchSafeEmergencyCall(context, '115', 'Cấp cứu Y tế'),
                    icon: const Icon(Icons.call_rounded, size: 15),
                    label: const Text('Gọi 115', style: TextStyle(fontSize: 12)),
                  ),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFB45309),
                      foregroundColor: Colors.white,
                      visualDensity: VisualDensity.compact,
                      minimumSize: const Size(52, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    onPressed: () =>
                        launchSafeEmergencyCall(context, '111', 'Tổng đài 111'),
                    icon: const Icon(Icons.support_agent_rounded, size: 15),
                    label: const Text('Gọi 111', style: TextStyle(fontSize: 12)),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      minimumSize: const Size(52, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    onPressed: onBookCounselor,
                    icon: const Icon(Icons.calendar_month_rounded, size: 15),
                    label: const Text(
                      'Đặt lịch Chuyên viên',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      minimumSize: const Size(44, 32),
                    ),
                    onPressed: onOpenSafetyScreen,
                    child: const Text(
                      'Danh bạ S21',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 2. Thẻ Đầu Ngày Theo Lịch Sắp Tới (Thu gọn linh hoạt, Zero-Overflow 360px)
class ScheduleAwareCheckinBanner extends StatefulWidget {
  final ScheduleCheckinGreetingModel? greeting;
  final List<StudentScheduleEventModel> upcomingEvents;
  final String companionNickname;
  final ValueChanged<String> onSelectPrompt;

  const ScheduleAwareCheckinBanner({
    super.key,
    required this.greeting,
    required this.upcomingEvents,
    required this.companionNickname,
    required this.onSelectPrompt,
  });

  @override
  State<ScheduleAwareCheckinBanner> createState() =>
      _ScheduleAwareCheckinBannerState();
}

class _ScheduleAwareCheckinBannerState
    extends State<ScheduleAwareCheckinBanner> {
  bool _expanded = false;
  bool _hidden = false;

  @override
  Widget build(BuildContext context) {
    if (_hidden) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final nearest = widget.greeting?.upcomingEvent ??
        (widget.upcomingEvents.isNotEmpty ? widget.upcomingEvents.first : null);
    final greetingText = (widget.greeting?.greetingText ?? '').trim().isNotEmpty
        ? widget.greeting!.greetingText
        : (nearest != null
            ? '${widget.companionNickname} nhắc nhẹ: Sắp tới bạn có "${nearest.title}" (${formatScheduleRangeVi(nearest.startTime, nearest.endTime)}). Bạn chuẩn bị ổn chưa?'
            : 'Chào ngày mới! Kể cho ${widget.companionNickname} nghe lịch học, thi hoặc ca làm thêm hôm nay để mình nhắc lịch giúp nhé.');

    final bg = isDark ? const Color(0xFF17272C) : AppColors.healingMintMist;
    final border = isDark ? const Color(0xFF263E46) : AppColors.healingBorder;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: Container(
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => setState(() => _expanded = !_expanded),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    child: Row(
                      children: [
                        RuriStickerView.byId(
                          nearest != null ? 'nay_y_tuong' : 'nhay_mat',
                          size: 26,
                          radius: 9,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            nearest != null
                                ? 'Sắp tới: ${nearest.title} (${formatScheduleRangeVi(nearest.startTime, nearest.endTime)})'
                                : greetingText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.2,
                              fontWeight: FontWeight.w700,
                              color: cs.onSurface,
                            ),
                          ),
                        ),
                        Icon(
                          _expanded
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          size: 18,
                          color: cs.primary,
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          constraints: const BoxConstraints(
                            minWidth: 26,
                            minHeight: 26,
                          ),
                          padding: EdgeInsets.zero,
                          tooltip: 'Ẩn lời chào đầu ngày',
                          onPressed: () => setState(() => _hidden = true),
                          icon: Icon(
                            Icons.close_rounded,
                            size: 15,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_expanded)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          greetingText,
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.4,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                        if ((widget.greeting?.suggestedPrompts ?? const [])
                            .isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: widget.greeting!.suggestedPrompts
                                .take(2)
                                .map(
                                  (p) => ActionChip(
                                    visualDensity: VisualDensity.compact,
                                    label: Text(
                                      p,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 11.5),
                                    ),
                                    onPressed: () => widget.onSelectPrompt(p),
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 3. Thẻ Đề xuất Lịch trình Human-in-the-loop dưới bong bóng Chat AI
class ScheduleProposalCard extends StatefulWidget {
  final ScheduleProposalModel proposal;
  final String calendarMode;
  final Future<StudentScheduleEventModel?> Function(
    ScheduleProposalModel updated,
  ) onConfirm;
  final VoidCallback onDismiss;

  const ScheduleProposalCard({
    super.key,
    required this.proposal,
    required this.calendarMode,
    required this.onConfirm,
    required this.onDismiss,
  });

  @override
  State<ScheduleProposalCard> createState() => _ScheduleProposalCardState();
}

class _ScheduleProposalCardState extends State<ScheduleProposalCard> {
  late TextEditingController _titleCtrl;
  late DateTime _startDt;
  late DateTime _endDt;
  late int _reminderMinutes;
  bool _editing = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.proposal.title);
    _startDt = (DateTime.tryParse(widget.proposal.startTime) ??
            DateTime.now().add(const Duration(hours: 2)))
        .toLocal();
    _endDt = (DateTime.tryParse(widget.proposal.endTime) ??
            _startDt.add(const Duration(minutes: 90)))
        .toLocal();
    _reminderMinutes = widget.proposal.reminderMinutes;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  String _toVnIso(DateTime localDt) {
    final vn = localDt.toUtc().add(const Duration(hours: 7));
    String two(int n) => n.toString().padLeft(2, '0');
    return '${vn.year}-${two(vn.month)}-${two(vn.day)}T${two(vn.hour)}:${two(vn.minute)}:00+07:00';
  }

  Future<void> _pickTime({required bool isStart}) async {
    final init = isStart ? _startDt : _endDt;
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: init,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (pickedDate == null || !mounted) return;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(init),
    );
    if (pickedTime == null || !mounted) return;
    final nextDt = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );
    setState(() {
      if (isStart) {
        _startDt = nextDt;
        if (!_endDt.isAfter(_startDt)) {
          _endDt = _startDt.add(const Duration(minutes: 90));
        }
      } else {
        _endDt = nextDt.isAfter(_startDt)
            ? nextDt
            : _startDt.add(const Duration(minutes: 60));
      }
    });
  }

  Future<void> _handleConfirm() async {
    setState(() => _submitting = true);
    final updated = widget.proposal.copyWith(
      title: _titleCtrl.text.trim().isEmpty
          ? widget.proposal.title
          : _titleCtrl.text.trim(),
      startTime: _toVnIso(_startDt),
      endTime: _toVnIso(_endDt),
      reminderMinutes: _reminderMinutes,
    );
    await widget.onConfirm(updated);
    if (mounted) {
      setState(() {
        _submitting = false;
        _editing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.proposal.status == 'dismissed') {
      return const SizedBox.shrink();
    }

    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSynced = widget.proposal.status == 'synced';
    final cardBg = isDark
        ? const Color(0xFF17262B)
        : (isSynced ? AppColors.riskLowBg : Colors.white);

    return Container(
      margin: const EdgeInsets.only(bottom: 8, left: 36, top: 4),
      constraints: const BoxConstraints(maxWidth: 500),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSynced
              ? AppColors.riskLow.withValues(alpha: 0.5)
              : AppColors.healingTeal.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isSynced
                    ? Icons.event_available_rounded
                    : categoryIconForSchedule(widget.proposal.category),
                size: 18,
                color: isSynced ? AppColors.riskLow : AppColors.healingTeal,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isSynced
                      ? 'Đã đồng bộ lịch nhắc nhở'
                      : 'Đề xuất lịch trình (${categoryLabelVi(widget.proposal.category)})',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: isSynced ? AppColors.riskLow : AppColors.healingTeal,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isSynced)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.riskLow.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Đã đồng bộ',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.riskLow,
                    ),
                  ),
                )
              else
                IconButton(
                  visualDensity: VisualDensity.compact,
                  constraints:
                      const BoxConstraints(minWidth: 28, minHeight: 28),
                  padding: EdgeInsets.zero,
                  tooltip: _editing ? 'Đóng chỉnh sửa' : 'Chỉnh giờ & tiêu đề',
                  onPressed: () => setState(() => _editing = !_editing),
                  icon: Icon(
                    _editing ? Icons.check_rounded : Icons.edit_calendar_outlined,
                    size: 17,
                    color: AppColors.healingTeal,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (_editing && !isSynced) ...[
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Tiêu đề sự kiện',
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    minimumSize: const Size(52, 34),
                  ),
                  onPressed: () => _pickTime(isStart: true),
                  icon: const Icon(Icons.schedule_rounded, size: 15),
                  label: Text(
                    'Bắt đầu: ${formatScheduleRangeVi(_toVnIso(_startDt), '')}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    minimumSize: const Size(52, 34),
                  ),
                  onPressed: () => _pickTime(isStart: false),
                  icon: const Icon(Icons.flag_outlined, size: 15),
                  label: Text(
                    'Kết thúc: ${_endDt.hour.toString().padLeft(2, '0')}:${_endDt.minute.toString().padLeft(2, '0')}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Nhắc trước:',
                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                ),
                for (final mins in const [15, 30, 45, 60])
                  ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: Text('${mins}p', style: const TextStyle(fontSize: 11.5)),
                    selected: _reminderMinutes == mins,
                    onSelected: (_) => setState(() => _reminderMinutes = mins),
                  ),
              ],
            ),
          ] else ...[
            Text(
              _titleCtrl.text.trim(),
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  Icons.access_time_rounded,
                  size: 14,
                  color: cs.onSurfaceVariant,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    '${formatScheduleRangeVi(_toVnIso(_startDt), _toVnIso(_endDt))} • Nhắc trước $_reminderMinutes phút',
                    style: TextStyle(
                      fontSize: 12.2,
                      color: cs.onSurfaceVariant,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          if (isSynced)
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if ((widget.proposal.syncedDeeplink ?? '').isNotEmpty)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      minimumSize: const Size(52, 34),
                    ),
                    onPressed: () => launchSafeExternalUrl(
                      context,
                      widget.proposal.syncedDeeplink!,
                    ),
                    icon: const Icon(Icons.open_in_new_rounded, size: 15),
                    label: const Text(
                      'Mở Google Calendar',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
              ],
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    minimumSize: const Size(56, 36),
                  ),
                  onPressed: _submitting ? null : _handleConfirm,
                  icon: _submitting
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.add_task_rounded, size: 16),
                  label: const Text(
                    'Thêm vào Google Calendar',
                    style: TextStyle(fontSize: 12.5),
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    minimumSize: const Size(48, 34),
                  ),
                  onPressed: _submitting ? null : widget.onDismiss,
                  child: const Text('Bỏ qua', style: TextStyle(fontSize: 12.5)),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// 4. Soft Nudge Chip (gợi ý nhẹ nhàng dưới tin nhắn AI, không bật popup đột ngột)
class SoftNudgeChipBar extends StatelessWidget {
  final SoftNudgeModel nudge;
  final ValueChanged<int> onNavigateTab;

  const SoftNudgeChipBar({
    super.key,
    required this.nudge,
    required this.onNavigateTab,
  });

  @override
  Widget build(BuildContext context) {
    final icon = switch (nudge.type) {
      'suggest_counselor' => Icons.support_agent_rounded,
      'suggest_standard_screening' => Icons.assignment_outlined,
      _ => Icons.air_rounded,
    };
    return Padding(
      padding: const EdgeInsets.only(left: 36, top: 4, bottom: 6),
      child: Wrap(
        children: [
          ActionChip(
            visualDensity: VisualDensity.compact,
            avatar: Icon(icon, size: 15, color: AppColors.healingTeal),
            label: Text(
              nudge.label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            onPressed: () => onNavigateTab(nudge.targetTab),
          ),
        ],
      ),
    );
  }
}

/// 5. Thẻ Nhịp điệu Tâm trạng từ Trò chuyện (Ước lượng PHQ-9 · GAD-7 · DASS-21)
class PassiveMoodRhythmCard extends StatelessWidget {
  final PassiveMoodAssessmentModel? assessment;
  final VoidCallback? onStartStandardScreening;
  final VoidCallback? onRefresh;

  const PassiveMoodRhythmCard({
    super.key,
    required this.assessment,
    this.onStartStandardScreening,
    this.onRefresh,
  });

  Color _barColor(double ratio) {
    if (ratio < 0.34) return AppColors.riskLow;
    if (ratio < 0.62) return AppColors.riskMedium;
    return AppColors.riskHigh;
  }

  Widget _buildScaleRow({
    required BuildContext context,
    required String title,
    required int score,
    required int maxScore,
    required String levelText,
  }) {
    final cs = Theme.of(context).colorScheme;
    final ratio = (score / (maxScore <= 0 ? 1 : maxScore)).clamp(0.0, 1.0);
    final color = _barColor(ratio);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '$score/$maxScore • $levelText',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: ratio.clamp(0.05, 1.0),
              minHeight: 8,
              color: color,
              backgroundColor: cs.outlineVariant.withValues(alpha: 0.3),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final data = assessment ?? const PassiveMoodAssessmentModel();
    final dassAvg = ((data.dass21StressEst +
                data.dass21AnxietyEst +
                data.dass21DepressionEst) /
            3)
        .round();

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RuriStickerView.byId(
                  (data.phq9Est >= 10 || data.gad7Est >= 10)
                      ? 'che_o'
                      : (data.hasAssessment ? 'tuoi_cay' : 'kinh_lup'),
                  size: 46,
                  radius: 12,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Nhịp điệu tâm trạng từ trò chuyện (Ước lượng PHQ-9 · GAD-7 · DASS-21)',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: cs.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.healingTealSoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              data.confidenceLabelVi,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.healingTeal,
                              ),
                            ),
                          ),
                          Text(
                            'Cửa sổ trượt ${data.windowDays} ngày',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (onRefresh != null)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Làm mới chỉ số ước lượng',
                    onPressed: onRefresh,
                    icon: const Icon(Icons.refresh_rounded, size: 19),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            _buildScaleRow(
              context: context,
              title: 'PHQ-9 (Khí sắc & Năng lượng)',
              score: data.phq9Est,
              maxScore: data.phq9Max,
              levelText: data.phq9Level,
            ),
            _buildScaleRow(
              context: context,
              title: 'GAD-7 (Lo âu & Căng thẳng thần kinh)',
              score: data.gad7Est,
              maxScore: data.gad7Max,
              levelText: data.gad7Level,
            ),
            _buildScaleRow(
              context: context,
              title: 'DASS-21 (Stress ${data.dass21StressEst} · Lo âu ${data.dass21AnxietyEst} · Khí sắc ${data.dass21DepressionEst})',
              score: dassAvg,
              maxScore: data.dass21SubscaleMax,
              levelText: data.dass21StressLevel,
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: cs.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      data.disclaimer,
                      style: TextStyle(
                        fontSize: 11.8,
                        height: 1.4,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (onStartStandardScreening != null) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: onStartStandardScreening,
                    icon: const Icon(
                      Icons.assignment_turned_in_outlined,
                      size: 18,
                    ),
                    label: const Text('Làm bài sàng lọc chuẩn'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 6. Thẻ Quản lý Google Calendar & Nhắc lịch học / làm thêm (Màn hình Cài đặt Sinh viên)
class CalendarSyncSettingsCard extends StatelessWidget {
  final CalendarStatusModel status;
  final List<StudentScheduleEventModel> upcomingEvents;
  final ValueChanged<bool> onToggleConsent;
  final Future<String?> Function() onConnectGoogle;
  final Future<void> Function() onDisconnect;
  final ValueChanged<String> onDeleteEvent;
  final Future<void> Function(ScheduleProposalModel manualDraft) onAddManualEvent;
  final bool embedded;

  const CalendarSyncSettingsCard({
    super.key,
    required this.status,
    required this.upcomingEvents,
    required this.onToggleConsent,
    required this.onConnectGoogle,
    required this.onDisconnect,
    required this.onDeleteEvent,
    required this.onAddManualEvent,
    this.embedded = false,
  });

  Future<void> _showQuickAddEventDialog(BuildContext context) async {
    final titleCtrl = TextEditingController();
    String category = 'study';
    int reminder = 30;
    DateTime startDt = DateTime.now().add(const Duration(hours: 3));

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.add_alert_rounded, color: AppColors.healingTeal),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Thêm lịch học / làm thêm mới',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Tiêu đề sự kiện',
                        hintText: 'VD: Thi Cơ sở dữ liệu / Ca làm tối',
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: category,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Phân loại'),
                      items: const [
                        DropdownMenuItem(
                          value: 'study',
                          child: Text('Học tập / Đồ án'),
                        ),
                        DropdownMenuItem(
                          value: 'exam',
                          child: Text('Thi / Kiểm tra'),
                        ),
                        DropdownMenuItem(
                          value: 'work',
                          child: Text('Ca làm thêm'),
                        ),
                        DropdownMenuItem(
                          value: 'self_care',
                          child: Text('Nghỉ ngơi / Tự chăm sóc'),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) setModalState(() => category = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final d = await showDatePicker(
                          context: context,
                          initialDate: startDt,
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(const Duration(days: 365)),
                        );
                        if (d == null || !context.mounted) return;
                        final t = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay.fromDateTime(startDt),
                        );
                        if (t == null) return;
                        setModalState(() {
                          startDt = DateTime(
                            d.year,
                            d.month,
                            d.day,
                            t.hour,
                            t.minute,
                          );
                        });
                      },
                      icon: const Icon(Icons.schedule_rounded, size: 17),
                      label: Text(
                        'Giờ bắt đầu: ${startDt.day.toString().padLeft(2, '0')}/${startDt.month.toString().padLeft(2, '0')} • ${startDt.hour.toString().padLeft(2, '0')}:${startDt.minute.toString().padLeft(2, '0')}',
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<int>(
                      initialValue: reminder,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Nhắc trước'),
                      items: const [
                        DropdownMenuItem(value: 15, child: Text('15 phút')),
                        DropdownMenuItem(value: 30, child: Text('30 phút')),
                        DropdownMenuItem(value: 60, child: Text('60 phút')),
                      ],
                      onChanged: (v) {
                        if (v != null) setModalState(() => reminder = v);
                      },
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
                  onPressed: () async {
                    final t = titleCtrl.text.trim();
                    if (t.isEmpty) return;
                    final vnStart = startDt.toUtc().add(const Duration(hours: 7));
                    final vnEnd = vnStart.add(const Duration(minutes: 90));
                    String two(int n) => n.toString().padLeft(2, '0');
                    final sIso =
                        '${vnStart.year}-${two(vnStart.month)}-${two(vnStart.day)}T${two(vnStart.hour)}:${two(vnStart.minute)}:00+07:00';
                    final eIso =
                        '${vnEnd.year}-${two(vnEnd.month)}-${two(vnEnd.day)}T${two(vnEnd.hour)}:${two(vnEnd.minute)}:00+07:00';
                    Navigator.pop(ctx);
                    await onAddManualEvent(
                      ScheduleProposalModel(
                        proposalId:
                            'manual_${DateTime.now().millisecondsSinceEpoch}',
                        title: t,
                        category: category,
                        startTime: sIso,
                        endTime: eIso,
                        reminderMinutes: reminder,
                      ),
                    );
                  },
                  child: const Text('Lưu & Đồng bộ'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isOAuthMode = status.calendarMode == 'google_oauth';
    final isConnected = status.syncStatus == 'connected' ||
        status.syncStatus == 'sandbox_active';

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!embedded) ...[
          Row(
            children: [
              RuriStickerView.byId('nay_y_tuong', size: 44, radius: 12),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Google Calendar & Nhắc lịch học / làm thêm',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: cs.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isConnected
                        ? AppColors.riskLowBg
                        : cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    isOAuthMode
                        ? 'Chế độ: Google OAuth (${isConnected ? "Đã kết nối" : "Chưa kết nối"})'
                        : 'Chế độ: Sandbox nội bộ (${status.consentGranted ? "Sẵn sàng + Link 1 chạm" : "Đang tắt"})',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isConnected
                          ? AppColors.riskLow
                          : cs.onSurfaceVariant,
                    ),
                  ),
                ),
                if (status.connectedEmail.isNotEmpty)
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      status.connectedEmail,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Đồng ý đồng bộ lịch trình học tập & làm thêm (google_calendar_sync)',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Dữ liệu lịch được tách biệt trong Identity Vault; AI chỉ nhận ngữ cảnh ẩn danh để hỏi thăm đúng nhịp sống.',
                style: TextStyle(fontSize: 12),
              ),
              value: status.consentGranted,
              onChanged: onToggleConsent,
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () async {
                    final authUrl = await onConnectGoogle();
                    if (authUrl != null &&
                        authUrl.isNotEmpty &&
                        context.mounted) {
                      await launchSafeExternalUrl(context, authUrl);
                    } else if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Đã kích hoạt đồng bộ lịch trình thành công!',
                          ),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.sync_rounded, size: 17),
                  label: Text(
                    isOAuthMode
                        ? 'Kết nối Google OAuth'
                        : 'Kích hoạt / Đồng bộ lịch',
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => _showQuickAddEventDialog(context),
                  icon: const Icon(Icons.add_rounded, size: 17),
                  label: const Text('Thêm lịch mới'),
                ),
                if (status.consentGranted || isConnected)
                  TextButton.icon(
                    onPressed: onDisconnect,
                    icon: const Icon(
                      Icons.link_off_rounded,
                      size: 17,
                      color: AppColors.riskHigh,
                    ),
                    label: const Text(
                      'Ngắt kết nối',
                      style: TextStyle(color: AppColors.riskHigh),
                    ),
                  ),
              ],
            ),
            const Divider(height: 24),
            Text(
              'Lịch sắp tới (${upcomingEvents.length})',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 14,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            if (upcomingEvents.isEmpty)
              Text(
                'Chưa có sự kiện sắp tới. Bạn có thể kể trực tiếp lịch thi / ca làm thêm cho Bạn AI hoặc bấm "Thêm lịch mới".',
                style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
              )
            else
              ...upcomingEvents.take(8).map(
                    (ev) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerHighest.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: ListTile(
                        dense: true,
                        leading: Icon(
                          categoryIconForSchedule(ev.category),
                          color: AppColors.healingTeal,
                        ),
                        title: Text(
                          ev.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${formatScheduleRangeVi(ev.startTime, ev.endTime)} • Nhắc ${ev.reminderMinutes}p',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (ev.googleCalendarDeeplink.isNotEmpty)
                              IconButton(
                                tooltip: 'Mở trên Google Calendar',
                                icon: const Icon(
                                  Icons.open_in_new_rounded,
                                  size: 18,
                                  color: AppColors.healingTeal,
                                ),
                                onPressed: () => launchSafeExternalUrl(
                                  context,
                                  ev.googleCalendarDeeplink,
                                ),
                              ),
                            IconButton(
                              tooltip: 'Xóa lịch này',
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 19,
                                color: AppColors.riskHigh,
                              ),
                              onPressed: () => onDeleteEvent(ev.eventId),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
      ],
    );

    if (embedded) return content;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: content,
      ),
    );
  }
}
