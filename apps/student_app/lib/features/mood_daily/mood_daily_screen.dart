import 'dart:async';
import '../../core/widgets/ruri_stickers.dart';
import '../../core/widgets/ux_components.dart';
import '../../core/widgets/v4_companion_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/state_provider.dart';
import '../../app/theme.dart';
import '../../shared/models.dart';

class DailyAndMoodHubScreen extends ConsumerStatefulWidget {
  final VoidCallback? onOpenScreeningTab;
  const DailyAndMoodHubScreen({super.key, this.onOpenScreeningTab});

  @override
  ConsumerState<DailyAndMoodHubScreen> createState() =>
      _DailyAndMoodHubScreenState();
}

class _DailyAndMoodHubScreenState extends ConsumerState<DailyAndMoodHubScreen> {
  String? _selectedMood;
  int _selectedMoodLevel = 3;
  String _moodFilter = 'ALL';
  final TextEditingController _moodNoteCtrl = TextEditingController();

  @override
  void dispose() {
    _moodNoteCtrl.dispose();
    super.dispose();
  }

  int _computeCheckInStreak(List<MoodEntryModel> entries) {
    if (entries.isEmpty) return 0;
    final dayKeys = entries
        .map((e) => DateTime(
              e.recordedAt.year,
              e.recordedAt.month,
              e.recordedAt.day,
            ))
        .toSet()
        .toList()
      ..sort((a, b) => b.compareTo(a));

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diffFromToday = today.difference(dayKeys.first).inDays;
    if (diffFromToday > 1) return 0;

    int streak = 1;
    for (int i = 1; i < dayKeys.length; i++) {
      if (dayKeys[i - 1].difference(dayKeys[i]).inDays == 1) {
        streak++;
      } else {
        break;
      }
    }
    return streak;
  }

  String _interactiveButtonLabel(String activityId) {
    if (activityId == 'act_01') return 'Mở đồng hồ thở 2 phút';
    if (activityId == 'act_03') return 'Thực hành Grounding 5-4-3-2-1';
    return 'Mở Form CBT 3 bước';
  }

  void _openInteractiveActivityModal(DailyActivityModel act) {
    ref
        .read(mindCheckProvider.notifier)
        .updateActivityStatus(act.activityId, 'in_progress');

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        if (act.activityId == 'act_01') {
          return _BreathingExerciseModal(
            activity: act,
            onCompleted: (summary) {
              ref.read(mindCheckProvider.notifier).updateActivityStatus(
                    act.activityId,
                    'completed',
                    practiceSummary: summary,
                  );
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Tuyệt vời! Bạn đã hoàn thành thử thách thở vuông 4-4-4-4 và lưu vào lịch sử.',
                  ),
                ),
              );
            },
            onSkipped: () {
              ref
                  .read(mindCheckProvider.notifier)
                  .updateActivityStatus(act.activityId, 'skipped');
              Navigator.pop(ctx);
            },
          );
        }

        if (act.activityId == 'act_03') {
          return _GroundingFiveStepModal(
            activity: act,
            onCompleted: (summary) {
              ref.read(mindCheckProvider.notifier).updateActivityStatus(
                    act.activityId,
                    'completed',
                    practiceSummary: summary,
                  );
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Đã hoàn thành bài tập Grounding 5-4-3-2-1 kết nối thực tại!',
                  ),
                ),
              );
            },
            onSkipped: () {
              ref
                  .read(mindCheckProvider.notifier)
                  .updateActivityStatus(act.activityId, 'skipped');
              Navigator.pop(ctx);
            },
          );
        }

        return _CbtThreeStepFormModal(
          activity: act,
          onCompleted: (summary, reframedThought) {
            ref.read(mindCheckProvider.notifier).updateActivityStatus(
                  act.activityId,
                  'completed',
                  practiceSummary: summary,
                );
            if (reframedThought.trim().isNotEmpty) {
              ref.read(mindCheckProvider.notifier).addMoodEntry(
                    '😊 Ổn định',
                    4,
                    'Hoàn thành bài tập CBT: ${reframedThought.trim()}',
                  );
            }
            Navigator.pop(ctx);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Đã lưu kết quả bài tập tái cấu trúc nhận thức CBT vào lịch sử!',
                ),
              ),
            );
          },
          onSkipped: () {
            ref
                .read(mindCheckProvider.notifier)
                .updateActivityStatus(act.activityId, 'skipped');
            Navigator.pop(ctx);
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = ref.watch(mindCheckProvider);
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const moodOptions = [
      {'label': '🌟 Rất tích cực', 'short': 'Rất vui', 'level': 5},
      {'label': '😊 Ổn định', 'short': 'Ổn định', 'level': 4},
      {'label': '😐 Hơi mệt', 'short': 'Hơi mệt', 'level': 3},
      {'label': '😟 Lo lắng', 'short': 'Lo lắng', 'level': 2},
      {'label': '😔 Căng thẳng', 'short': 'Áp lực', 'level': 1},
    ];

    final completedCount = appState.dailyActivities
        .where((a) => a.status == 'completed')
        .length;
    final streakDays = _computeCheckInStreak(appState.moodEntries);

    final avgEnergy = appState.moodEntries.isEmpty
        ? 0.0
        : appState.moodEntries
                .map((e) => e.moodLevel)
                .reduce((a, b) => a + b) /
            appState.moodEntries.length;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Header chào nhẹ nhàng tông Pastel Mint & Kem sữa + Chuỗi check-in
              Container(
                padding: const EdgeInsets.all(14),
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
                    RuriStickerView.byId('tuoi_cay', size: 48, radius: 14),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Nhịp cảm xúc hằng ngày',
                            style: TextStyle(
                              color: cs.onSurface,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${appState.moodEntries.length} check-in • $completedCount/${appState.dailyActivities.length} bài tập CBT',
                            style: TextStyle(
                              color: cs.onSurfaceVariant,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF3A281E)
                            : AppColors.healingPeachSoft,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF664431)
                              : const Color(0xFFFCD9C6),
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            '🔥 $streakDays ngày',
                            style: TextStyle(
                              color: isDark
                                  ? const Color(0xFFFFBFA3)
                                  : const Color(0xFFC45B33),
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            'Chuỗi đều đặn',
                            style: TextStyle(
                              color: isDark
                                  ? const Color(0xFFD8A893)
                                  : const Color(0xFF9C593F),
                              fontSize: 9.8,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 2. Card Check-in nhanh 1 chạm bằng 5 biểu cảm Rù Rì dễ thương
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Check-in cảm xúc hôm nay',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: cs.onSurface,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Chạm vào biểu cảm Rù Rì giống tâm trạng của bạn lúc này nhất nhé.',
                        style: TextStyle(
                          fontSize: 12.4,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      LayoutBuilder(
                        builder: (context, c) {
                          final compact = c.maxWidth < 360;
                          return Row(
                            children: [
                              for (int i = 0; i < moodOptions.length; i++) ...[
                                if (i > 0) SizedBox(width: compact ? 5 : 8),
                                Expanded(
                                  child: Builder(
                                    builder: (context) {
                                      final item = moodOptions[i];
                                      final label = item['label'] as String;
                                      final shortLabel =
                                          item['short'] as String;
                                      final level = item['level'] as int;
                                      final selected = _selectedMood == label;
                                      return InkWell(
                                        borderRadius: BorderRadius.circular(18),
                                        onTap: () => setState(() {
                                          _selectedMood = label;
                                          _selectedMoodLevel = level;
                                        }),
                                        child: AnimatedContainer(
                                          duration:
                                              const Duration(milliseconds: 180),
                                          padding: EdgeInsets.symmetric(
                                            horizontal: compact ? 3 : 6,
                                            vertical: 9,
                                          ),
                                          decoration: BoxDecoration(
                                            color: selected
                                                ? (isDark
                                                    ? const Color(0xFF1F3E3B)
                                                    : AppColors.healingTealSoft)
                                                : (isDark
                                                    ? const Color(0xFF1B2B30)
                                                    : AppColors.healingCanvas),
                                            borderRadius:
                                                BorderRadius.circular(18),
                                            border: Border.all(
                                              color: selected
                                                  ? cs.primary
                                                  : (isDark
                                                      ? const Color(0xFF283E45)
                                                      : AppColors
                                                          .healingBorder),
                                              width: selected ? 1.6 : 1,
                                            ),
                                          ),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              RuriStickerView(
                                                sticker: RuriStickerCatalog
                                                    .forMoodLevel(level),
                                                size: compact ? 36 : 42,
                                                radius: 12,
                                              ),
                                              const SizedBox(height: 5),
                                              Text(
                                                shortLabel,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                  fontSize:
                                                      compact ? 10.5 : 11.2,
                                                  fontWeight: selected
                                                      ? FontWeight.w800
                                                      : FontWeight.w600,
                                                  color: selected
                                                      ? cs.primary
                                                      : cs.onSurface,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ],
                          );
                        },
                      ),
                      if (_selectedMood != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF1C3535)
                                : AppColors.healingMintMist,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isDark
                                  ? const Color(0xFF2B504F)
                                  : const Color(0xFFD0F0E7),
                            ),
                          ),
                          child: Row(
                            children: [
                              RuriStickerView(
                                sticker: RuriStickerCatalog.forMoodLevel(
                                  _selectedMoodLevel,
                                ),
                                size: 32,
                                radius: 10,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Rù Rì đồng hành cùng cảm xúc "$_selectedMood" của bạn hôm nay.',
                                  style: TextStyle(
                                    fontSize: 12.2,
                                    fontWeight: FontWeight.w600,
                                    color: cs.onSurface,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      TextField(
                        controller: _moodNoteCtrl,
                        decoration: const InputDecoration(
                          isDense: true,
                          labelText:
                              'Ghi chú thêm về điều bạn đang nghĩ (tùy chọn)',
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _selectedMood == null
                              ? null
                              : () {
                                  ref
                                      .read(mindCheckProvider.notifier)
                                      .addMoodEntry(
                                        _selectedMood!,
                                        _selectedMoodLevel,
                                        _moodNoteCtrl.text,
                                      );
                                  _moodNoteCtrl.clear();
                                  setState(() => _selectedMood = null);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Đã lưu trạng thái cảm xúc vào nhật ký của bạn.',
                                      ),
                                    ),
                                  );
                                },
                          icon: const Icon(Icons.favorite_rounded, size: 18),
                          label: const Text('Lưu vào Nhật ký cảm xúc'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (appState.moodEntries.isNotEmpty) ...[
                MoodTrendLineChart(
                  points: appState.moodEntries
                      .map((e) =>
                          MoodTrendPoint(date: e.recordedAt, level: e.moodLevel))
                      .toList(),
                ),
                const SizedBox(height: 6),
              ],

              // 3. Thở nhẹ nhàng & Bài tập CBT
              const BreathingCircleGuide(),
              const SizedBox(height: 6),

              Padding(
                padding: const EdgeInsets.only(bottom: 10, left: 2),
                child: Text(
                  'Hoạt động đồng hành & Bài tập tự hỗ trợ CBT',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: cs.onSurface,
                  ),
                ),
              ),
              ...appState.dailyActivities.map(
                (act) => Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                act.title,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  color: cs.onSurface,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: act.status == 'completed'
                                    ? AppColors.riskLowBg
                                    : (isDark
                                        ? const Color(0xFF1F3E3B)
                                        : AppColors.healingTealSoft),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                act.status == 'completed'
                                    ? 'Đã hoàn thành'
                                    : (act.status == 'skipped'
                                        ? 'Đã bỏ qua'
                                        : act.duration),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: act.status == 'completed'
                                      ? AppColors.riskLow
                                      : cs.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ...act.steps.map(
                          (s) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              '• $s',
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.4,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                        if (act.lastPracticeSummary != null) ...[
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF19352E)
                                  : AppColors.riskLowBg,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              '✓ Lần thực hành gần nhất: ${act.lastPracticeSummary}',
                              style: const TextStyle(
                                fontSize: 12.2,
                                color: AppColors.healingTeal,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton.icon(
                              onPressed: () =>
                                  _openInteractiveActivityModal(act),
                              icon: const Icon(Icons.play_arrow_rounded,
                                  size: 18),
                              label:
                                  Text(_interactiveButtonLabel(act.activityId)),
                            ),
                            OutlinedButton(
                              onPressed: () => ref
                                  .read(mindCheckProvider.notifier)
                                  .updateActivityStatus(
                                    act.activityId,
                                    'completed',
                                    practiceSummary:
                                        'Hoàn thành nhanh ${act.title}',
                                  ),
                              child: const Text('Đánh dấu hoàn thành'),
                            ),
                            TextButton(
                              onPressed: () => ref
                                  .read(mindCheckProvider.notifier)
                                  .updateActivityStatus(
                                    act.activityId,
                                    'skipped',
                                  ),
                              child: const Text('Bỏ qua hôm nay'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (appState.activityPracticeLogs.isNotEmpty) ...[
                const SizedBox(height: 4),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Lịch sử thực hành Thử thách & CBT gần đây',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: cs.onSurface,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...appState.activityPracticeLogs.take(5).map(
                              (log) => Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.task_alt_rounded,
                                      size: 16,
                                      color: AppColors.riskLow,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        log,
                                        style: const TextStyle(fontSize: 13),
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

              // 4. Nhật ký cảm xúc & Tổng kết tuần
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Nhật ký cảm xúc & Tổng kết tuần của bạn',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: cs.onSurface,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (appState.moodEntries.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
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
                                size: 54,
                                radius: 14,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Chưa có dữ liệu check-in trong tuần này. Hãy chọn một biểu tượng cảm xúc ở phía trên để bắt đầu theo dõi nhé.',
                                  style: TextStyle(
                                    color: cs.onSurfaceVariant,
                                    fontSize: 13,
                                    height: 1.45,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else ...[
                      if (appState.moodEntries.length < 3)
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.riskMediumBg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppColors.riskMedium.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.info_outline_rounded,
                                color: AppColors.riskMedium,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Chưa đủ dữ liệu tổng kết tuần (hiện có ${appState.moodEntries.length}/3 lần check-in). Hãy duy trì check-in tối thiểu 3 lần để mở khóa biểu đồ mức cân bằng tuần.',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF92400E),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.healingTealSoft,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Tổng kết tuần: Bạn đã thực hiện ${appState.moodEntries.length} lần check-in cảm xúc và hoàn thành $completedCount bài tập tự chăm sóc.',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.slateText,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Text(
                                    'Mức cân bằng trung bình:',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.portalMutedText,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: LinearProgressIndicator(
                                        value: (avgEnergy / 5.0).clamp(0.1, 1.0),
                                        minHeight: 10,
                                        color: avgEnergy >= 3.5
                                            ? AppColors.riskLow
                                            : AppColors.riskMedium,
                                        backgroundColor: Colors.white,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${avgEnergy.toStringAsFixed(1)}/5.0',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.5,
                                      color: AppColors.healingTeal,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                height: 74,
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: appState.moodEntries
                                      .take(7)
                                      .toList()
                                      .reversed
                                      .map((entry) {
                                    final barH = (entry.moodLevel / 5.0 * 44)
                                        .clamp(10.0, 44.0);
                                    final col = entry.moodLevel >= 4
                                        ? AppColors.riskLow
                                        : (entry.moodLevel == 3
                                            ? AppColors.healingTeal
                                            : AppColors.healingAccentAmber);
                                    return Column(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        Text(
                                          entry.moodChoice.characters.first,
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                        const SizedBox(height: 2),
                                        Container(
                                          width: 18,
                                          height: barH,
                                          decoration: BoxDecoration(
                                            color: col,
                                            borderRadius:
                                                const BorderRadius.vertical(
                                              top: Radius.circular(5),
                                            ),
                                          ),
                                        ),
                                      ],
                                    );
                                  }).toList(),
                                ),
                              ),
                            ],
                          ),
                        ),
                      const Divider(height: 20),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          ChoiceChip(
                            visualDensity: VisualDensity.compact,
                            label: Text(
                              'Tất cả (${appState.moodEntries.length})',
                              style: const TextStyle(fontSize: 12),
                            ),
                            selected: _moodFilter == 'ALL',
                            onSelected: (_) =>
                                setState(() => _moodFilter = 'ALL'),
                          ),
                          ChoiceChip(
                            visualDensity: VisualDensity.compact,
                            label: const Text(
                              'Tích cực (🌟/😊)',
                              style: TextStyle(fontSize: 12),
                            ),
                            selected: _moodFilter == 'POSITIVE',
                            onSelected: (_) =>
                                setState(() => _moodFilter = 'POSITIVE'),
                          ),
                          ChoiceChip(
                            visualDensity: VisualDensity.compact,
                            label: const Text(
                              'Cần lắng nghe (😐/😟/😔)',
                              style: TextStyle(fontSize: 12),
                            ),
                            selected: _moodFilter == 'LOW',
                            onSelected: (_) =>
                                setState(() => _moodFilter = 'LOW'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ...appState.moodEntries.where((e) {
                        if (_moodFilter == 'POSITIVE') return e.moodLevel >= 4;
                        if (_moodFilter == 'LOW') return e.moodLevel <= 3;
                        return true;
                      }).map(
                        (e) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: RuriStickerView(
                            sticker: RuriStickerCatalog.forMoodLevel(e.moodLevel),
                            size: 38,
                            radius: 12,
                          ),
                          title: Text(
                            e.moodChoice,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            e.optionalNote.isEmpty
                                ? 'Không có ghi chú'
                                : e.optionalNote,
                          ),
                          trailing: IconButton(
                            tooltip: 'Xóa bản ghi này',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => ref
                                .read(mindCheckProvider.notifier)
                                .deleteMoodEntry(e.entryId),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            PassiveMoodRhythmCard(
              assessment: appState.passiveAssessment,
              onStartStandardScreening: widget.onOpenScreeningTab,
              onRefresh: () => ref
                  .read(mindCheckProvider.notifier)
                  .refreshPassiveAssessment(),
            ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BreathingExerciseModal extends StatefulWidget {
  final DailyActivityModel activity;
  final ValueChanged<String> onCompleted;
  final VoidCallback onSkipped;

  const _BreathingExerciseModal({
    required this.activity,
    required this.onCompleted,
    required this.onSkipped,
  });

  @override
  State<_BreathingExerciseModal> createState() =>
      _BreathingExerciseModalState();
}

class _BreathingExerciseModalState extends State<_BreathingExerciseModal> {
  static const int _totalSeconds = 120;
  int _remainingSeconds = _totalSeconds;
  int _elapsedSeconds = 0;
  bool _isRunning = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_remainingSeconds <= 1) {
        timer.cancel();
        setState(() {
          _remainingSeconds = 0;
          _isRunning = false;
        });
        widget.onCompleted('Hoàn thành trọn vẹn 2 phút thở vuông 4-4-4-4');
      } else {
        setState(() {
          _remainingSeconds--;
          _elapsedSeconds++;
        });
      }
    });
  }

  void _toggleTimer() {
    if (_isRunning) {
      _timer?.cancel();
      setState(() => _isRunning = false);
    } else {
      setState(() => _isRunning = true);
      _startTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cycleSec = _elapsedSeconds % 16;
    final phaseCount = 4 - (cycleSec % 4);
    String phaseTitle;
    double circleSize;
    Color circleColor;

    if (cycleSec < 4) {
      phaseTitle = 'Hít vào nhẹ nhàng ($phaseCount giây)';
      circleSize = 160;
      circleColor = AppColors.healingTeal;
    } else if (cycleSec < 8) {
      phaseTitle = 'Giữ hơi thở êm ($phaseCount giây)';
      circleSize = 168;
      circleColor = AppColors.riskLow;
    } else if (cycleSec < 12) {
      phaseTitle = 'Thở ra từ từ ($phaseCount giây)';
      circleSize = 116;
      circleColor = const Color(0xFF399E96);
    } else {
      phaseTitle = 'Thả lỏng vai & nghỉ ($phaseCount giây)';
      circleSize = 112;
      circleColor = AppColors.healingAccentAmber;
    }

    final mins = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (_remainingSeconds % 60).toString().padLeft(2, '0');

    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.activity.title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              'Đồng hồ đếm ngược 2 phút: $mins:$secs',
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: AppColors.healingTeal,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 180,
              child: Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 800),
                  curve: Curves.easeInOut,
                  width: circleSize,
                  height: circleSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: circleColor.withValues(alpha: 0.16),
                    border: Border.all(color: circleColor, width: 4),
                  ),
                  alignment: Alignment.center,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      phaseTitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: circleColor,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: _toggleTimer,
                  icon: Icon(_isRunning ? Icons.pause : Icons.play_arrow),
                  label: Text(_isRunning ? 'Tạm dừng' : 'Tiếp tục'),
                ),
                FilledButton.icon(
                  onPressed: () => widget.onCompleted(
                    'Đã thực hành bài tập thở vuông (${_elapsedSeconds}s)',
                  ),
                  icon: const Icon(Icons.done_all_rounded),
                  label: const Text('Hoàn thành bài tập'),
                ),
                TextButton(
                  onPressed: widget.onSkipped,
                  child: const Text('Bỏ qua hôm nay'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _GroundingFiveStepModal extends StatefulWidget {
  final DailyActivityModel activity;
  final ValueChanged<String> onCompleted;
  final VoidCallback onSkipped;

  const _GroundingFiveStepModal({
    required this.activity,
    required this.onCompleted,
    required this.onSkipped,
  });

  @override
  State<_GroundingFiveStepModal> createState() =>
      _GroundingFiveStepModalState();
}

class _GroundingFiveStepModalState extends State<_GroundingFiveStepModal> {
  final List<bool> _checked = [false, false, false, false, false];

  static const List<List<String>> _sensorySteps = [
    [
      '5',
      'Nhìn quanh và gọi tên 5 đồ vật bạn đang thấy',
      'VD: Mặt bàn gỗ, cốc nước, tán cây ngoài cửa sổ...',
    ],
    [
      '4',
      'Chạm nhẹ và cảm nhận 4 bề mặt xung quanh',
      'VD: Vải áo, mặt sàn dưới bàn chân, lưng ghế...',
    ],
    [
      '3',
      'Lắng nghe 3 âm thanh tự nhiên gần hoặc xa',
      'VD: Tiếng quạt quay, tiếng gió, nhịp thở của mình...',
    ],
    [
      '2',
      'Nhận diện 2 mùi hương hoặc luồng không khí',
      'VD: Hương trà, mùi sách vở, không khí mát...',
    ],
    [
      '1',
      'Nói thầm 1 điều bạn trân trọng ở bản thân hôm nay',
      'VD: "Cảm ơn mình vì hôm nay vẫn đang kiên trì cố gắng."',
    ],
  ];

  @override
  Widget build(BuildContext context) {
    final doneCount = _checked.where((v) => v).length;

    return Padding(
      padding: EdgeInsets.only(
        left: 22,
        right: 22,
        top: 22,
        bottom: MediaQuery.of(context).viewInsets.bottom + 22,
      ),
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.activity.title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              'Tích chọn từng giác quan khi bạn đã thực hiện xong ($doneCount/5 bước):',
              style: const TextStyle(
                color: AppColors.portalMutedText,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 12),
            ...List.generate(_sensorySteps.length, (idx) {
              final item = _sensorySteps[idx];
              return CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _checked[idx],
                onChanged: (v) => setState(() => _checked[idx] = v ?? false),
                title: Text(
                  '${item[0]} • ${item[1]}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                  ),
                ),
                subtitle: Text(
                  item[2],
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.portalMutedText,
                  ),
                ),
              );
            }),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: () => widget.onCompleted(
                    'Hoàn thành Grounding 5-4-3-2-1 (${doneCount == 0 ? 5 : doneCount}/5 giác quan)',
                  ),
                  icon: const Icon(Icons.done_all_rounded),
                  label: const Text('Hoàn thành kết nối thực tại'),
                ),
                OutlinedButton(
                  onPressed: widget.onSkipped,
                  child: const Text('Bỏ qua hôm nay'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CbtThreeStepFormModal extends StatefulWidget {
  final DailyActivityModel activity;
  final void Function(String summary, String reframedThought) onCompleted;
  final VoidCallback onSkipped;

  const _CbtThreeStepFormModal({
    required this.activity,
    required this.onCompleted,
    required this.onSkipped,
  });

  @override
  State<_CbtThreeStepFormModal> createState() => _CbtThreeStepFormModalState();
}

class _CbtThreeStepFormModalState extends State<_CbtThreeStepFormModal> {
  final _situationCtrl = TextEditingController();
  final _thoughtCtrl = TextEditingController();
  final _reframeCtrl = TextEditingController();

  @override
  void dispose() {
    _situationCtrl.dispose();
    _thoughtCtrl.dispose();
    _reframeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.activity.title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            const Text(
              'Thực hành 3 bước bóc tách suy nghĩ tự động theo liệu pháp CBT:',
              style: TextStyle(color: AppColors.portalMutedText, fontSize: 13),
            ),
            const Divider(height: 22),
            TextField(
              controller: _situationCtrl,
              decoration: const InputDecoration(
                labelText: 'Bước 1: Tình huống thực tế đang khiến bạn bận tâm',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _thoughtCtrl,
              decoration: const InputDecoration(
                labelText: 'Bước 2: Suy nghĩ tự động tiêu cực vừa xuất hiện',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _reframeCtrl,
              decoration: const InputDecoration(
                labelText:
                    'Bước 3: Góc nhìn thay thế cân bằng & hành động nhỏ',
              ),
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: () {
                    final reframe = _reframeCtrl.text.trim();
                    final summary = reframe.isNotEmpty
                        ? 'CBT 3 bước: "$reframe"'
                        : 'Hoàn thành bài tập CBT 3 bước';
                    widget.onCompleted(summary, reframe);
                  },
                  icon: const Icon(Icons.done_all_rounded),
                  label: const Text('Lưu & Hoàn thành CBT'),
                ),
                OutlinedButton(
                  onPressed: widget.onSkipped,
                  child: const Text('Bỏ qua hôm nay'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}