import 'dart:async';
import '../../core/widgets/ruri_stickers.dart';
import '../../core/widgets/ux_components.dart';
import '../../core/widgets/v4_companion_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/state_provider.dart';
import '../../app/theme.dart';
import '../../shared/models.dart';
import '../onboarding/onboarding_screen.dart';
import '../support/support_booking_screen.dart';

class StudentHomeAndChatScreen extends ConsumerStatefulWidget {
  final ValueChanged<int> onNavigateTab;
  const StudentHomeAndChatScreen({super.key, required this.onNavigateTab});

  @override
  ConsumerState<StudentHomeAndChatScreen> createState() =>
      _StudentHomeAndChatScreenState();
}

class _StudentHomeAndChatScreenState
    extends ConsumerState<StudentHomeAndChatScreen> {
  final TextEditingController _msgCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final Set<String> _escalatedMessageIds = {};

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref.read(mindCheckProvider.notifier).hydrateV4StudentFeatures();
      }
    });
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _openChatHistoryBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) {
        return Consumer(
          builder: (context, refSheet, _) {
            final state = refSheet.watch(mindCheckProvider);
            final cs = Theme.of(context).colorScheme;
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: cs.outlineVariant,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Các phiên trò chuyện của bạn',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: cs.onSurface,
                            ),
                          ),
                        ),
                        FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            shape: const StadiumBorder(),
                          ),
                          onPressed: () {
                            refSheet
                                .read(mindCheckProvider.notifier)
                                .createNewChatSession();
                            Navigator.pop(sheetCtx);
                          },
                          icon: const Icon(Icons.add_rounded, size: 16),
                          label: const Text('Phiên mới'),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 320),
                      child: ListView.builder(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        shrinkWrap: true,
                        itemCount: state.chatSessions.length,
                        itemBuilder: (ctx, idx) {
                          final s = state.chatSessions[idx];
                          final isSelected =
                              s.sessionId == state.activeChatSessionId;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: ListTile(
                              dense: true,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              selectedTileColor:
                                  cs.primaryContainer.withValues(alpha: 0.55),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 2,
                              ),
                              selected: isSelected,
                              leading: Icon(
                                isSelected
                                    ? Icons.chat_bubble_rounded
                                    : Icons.chat_bubble_outline_rounded,
                                color: isSelected
                                    ? cs.primary
                                    : cs.onSurfaceVariant,
                                size: 18,
                              ),
                              title: Text(
                                s.title,
                                style: TextStyle(
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isSelected ? cs.primary : cs.onSurface,
                                ),
                              ),
                              onTap: () {
                                refSheet
                                    .read(mindCheckProvider.notifier)
                                    .switchChatSession(s.sessionId);
                                Navigator.pop(sheetCtx);
                              },
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: 'Đổi tên cuộc trò chuyện',
                                    icon: const Icon(Icons.edit_outlined,
                                        size: 18),
                                    onPressed: () =>
                                        _showRenameSessionDialog(context, s),
                                  ),
                                  IconButton(
                                    tooltip: 'Xóa phiên này',
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: AppColors.riskHigh,
                                      size: 19,
                                    ),
                                    onPressed: () => refSheet
                                        .read(mindCheckProvider.notifier)
                                        .deleteChatSession(s.sessionId),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  (IconData, String) _chatModeMeta(String mode) {
    return switch (mode) {
      'study' => (Icons.school_outlined, 'Học tập'),
      'cbt' => (Icons.favorite_outline_rounded, 'Tâm sự CBT'),
      'casual' => (Icons.coffee_outlined, 'Đời sống'),
      _ => (Icons.auto_awesome_rounded, 'Đa năng'),
    };
  }

  void _openChatToolsSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) {
        return Consumer(
          builder: (context, refSheet, _) {
            final appState = refSheet.watch(mindCheckProvider);
            final cs = Theme.of(context).colorScheme;
            final isDark = Theme.of(context).brightness == Brightness.dark;
            const modes = [
              (
                id: 'auto',
                label: 'Đa năng',
                desc: 'Tự nhận diện chủ đề học tập, cảm xúc & đời sống',
                icon: Icons.auto_awesome_rounded,
              ),
              (
                id: 'study',
                label: 'Học tập',
                desc: 'Lập kế hoạch ôn thi, quản lý deadline & kỹ năng học',
                icon: Icons.school_outlined,
              ),
              (
                id: 'cbt',
                label: 'Tâm sự CBT',
                desc: 'Lắng nghe nhẹ nhàng, thư giãn & gỡ rối áp lực',
                icon: Icons.favorite_outline_rounded,
              ),
              (
                id: 'casual',
                label: 'Đời sống',
                desc: 'Trò chuyện thoải mái, tán gẫu hằng ngày cùng Rù Rì',
                icon: Icons.coffee_outlined,
              ),
            ];

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: cs.outlineVariant,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        RuriStickerView.byId('nhay_mat', size: 42, radius: 14),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Chế độ trò chuyện cùng ${appState.companionPref.nickname}',
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  color: cs.onSurface,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                'Phong cách: ${appState.companionPref.tone} • Xưng "${appState.companionPref.aiPronoun}" - "${appState.companionPref.userPronoun}"',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: cs.onSurfaceVariant,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    for (final m in modes)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () {
                            refSheet
                                .read(mindCheckProvider.notifier)
                                .setChatMode(m.id);
                            Navigator.pop(sheetCtx);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              color: appState.chatMode == m.id
                                  ? (isDark
                                      ? const Color(0xFF1F3E3B)
                                      : AppColors.healingTealSoft)
                                  : cs.surfaceContainerHighest
                                      .withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: appState.chatMode == m.id
                                    ? cs.primary
                                    : cs.outlineVariant.withValues(alpha: 0.6),
                                width: appState.chatMode == m.id ? 1.4 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  m.icon,
                                  size: 19,
                                  color: appState.chatMode == m.id
                                      ? cs.primary
                                      : cs.onSurfaceVariant,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        m.label,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13.5,
                                          color: appState.chatMode == m.id
                                              ? cs.primary
                                              : cs.onSurface,
                                        ),
                                      ),
                                      Text(
                                        m.desc,
                                        style: TextStyle(
                                          fontSize: 11.8,
                                          color: cs.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (appState.chatMode == m.id)
                                  Icon(
                                    Icons.check_circle_rounded,
                                    size: 19,
                                    color: cs.primary,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 6),
                    Text(
                      'Lối tắt nhanh',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ActionChip(
                          avatar: const Icon(
                            Icons.mood_rounded,
                            size: 15,
                            color: AppColors.healingPeachAccent,
                          ),
                          label: Text(
                            appState.moodEntries.isEmpty
                                ? 'Check-in cảm xúc'
                                : appState.moodEntries.first.moodChoice,
                            style: const TextStyle(fontSize: 12),
                          ),
                          onPressed: () {
                            Navigator.pop(sheetCtx);
                            widget.onNavigateTab(1);
                          },
                        ),
                        ActionChip(
                          avatar: Icon(
                            Icons.memory_rounded,
                            size: 15,
                            color: cs.primary,
                          ),
                          label: Text(
                            'Trí nhớ AI (${appState.memories.length})',
                            style: const TextStyle(fontSize: 12),
                          ),
                          onPressed: () {
                            Navigator.pop(sheetCtx);
                            widget.onNavigateTab(4);
                          },
                        ),
                        ActionChip(
                          avatar: Icon(
                            Icons.shield_outlined,
                            size: 15,
                            color: cs.primary,
                          ),
                          label: Text(
                            'Bảo vệ: ${appState.emergencyShareMode.displayLabel}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          onPressed: () {
                            Navigator.pop(sheetCtx);
                            widget.onNavigateTab(4);
                          },
                        ),
                        ActionChip(
                          avatar: Icon(
                            Icons.tune_rounded,
                            size: 15,
                            color: cs.primary,
                          ),
                          label: const Text(
                            'Đổi tên & xưng hô',
                            style: TextStyle(fontSize: 12),
                          ),
                          onPressed: () {
                            Navigator.pop(sheetCtx);
                            showCompanionPersonalizationModal(context, ref);
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _checkAndTriggerHybridCrisis() async {
    if (!mounted) return;
    final snap = ref.read(mindCheckProvider);
    final sessionMsgs = snap.messages
        .where((m) => m.sessionId == snap.activeChatSessionId)
        .toList();
    if (sessionMsgs.isEmpty) return;

    final latest = sessionMsgs.last;
    if (latest.role == 'assistant' &&
        (latest.crisisTriggered ||
            latest.suggestedAction == 'open_safety_support') &&
        !_escalatedMessageIds.contains(latest.messageId)) {
      _escalatedMessageIds.add(latest.messageId);
      final alert = snap.activeCrisisAlert ??
          await ref.read(mindCheckProvider.notifier).triggerCrisisEscalation(
                source: 'chat',
                riskLevel: CrisisRiskLevel.critical,
                summaryReason:
                    'Phát hiện tín hiệu rủi ro an toàn cao từ AI Chat Companion (cần hỗ trợ ưu tiên).',
              );
      if (!mounted) return;
      _showCrisisOverlaySheet(context, alert);
    }
  }

  Future<void> _send(String text) async {
    if (text.trim().isEmpty) return;
    _msgCtrl.clear();
    _scrollToBottom();
    await ref.read(mindCheckProvider.notifier).sendChatMessage(text);
    _scrollToBottom();
    await _checkAndTriggerHybridCrisis();
  }

  Future<void> _sendSticker(RuriSticker sticker) async {
    _scrollToBottom();
    await ref.read(mindCheckProvider.notifier).sendChatMessage(
          RuriStickerCatalog.encodeStickerMessage(sticker),
          stickerId: sticker.id,
          serverPromptOverride: sticker.promptText,
        );
    _scrollToBottom();
    await _checkAndTriggerHybridCrisis();
  }

  /// R3: Các nút hành động an toàn 2 lớp phải mở trực tiếp Hỗ trợ an toàn (S21) hoặc Đặt lịch Tư vấn (S23)
  void _handleQuickReply(BuildContext context, String qr) {
    final lower = qr.toLowerCase();
    if (lower.contains('hỗ trợ an toàn') || lower.contains('khẩn cấp')) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const SafetySupportScreen()),
      );
      return;
    }
    if (lower.contains('tư vấn viên') || lower.contains('đặt lịch')) {
      widget.onNavigateTab(3);
      return;
    }
    _send(qr);
  }

  Future<void> _retryMessage(String failedMessageId) async {
    _scrollToBottom();
    await ref
        .read(mindCheckProvider.notifier)
        .retryFailedMessage(failedMessageId);
    _scrollToBottom();
    await _checkAndTriggerHybridCrisis();
  }

  void _showCrisisOverlaySheet(BuildContext context, CrisisAlertModel alert) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetCtx) {
        return _CrisisSupportOverlaySheet(
          alert: alert,
          hotlines: ref.read(mindCheckProvider).safetyHotlines,
          onOpenFullSafetyScreen: () {
            Navigator.pop(sheetCtx);
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SafetySupportScreen()),
            );
          },
          onBookPriorityCounseling: () {
            Navigator.pop(sheetCtx);
            ref.read(mindCheckProvider.notifier).prepareBookingFromScreening(
                  counselorId: 'counselor_01',
                  suggestedNote:
                      'Yêu cầu hỗ trợ ưu tiên (Mã ca ${alert.caseCode}).',
                );
            widget.onNavigateTab(3);
          },
        );
      },
    );
  }

  String _cleanTopicLabel(String rawBadge, String nickname) {
    final cleaned = rawBadge
        .replaceAll(RegExp(r'\s*\(Dự phòng\)'), '')
        .replaceAll(RegExp(r'\s*•\s*Gemini\s*\([^)]*\)'), '')
        .replaceAll(RegExp(r'^MindCheck\s*•\s*'), '')
        .trim();
    if (cleaned.isEmpty ||
        cleaned.contains('Contabo') ||
        cleaned.contains('CBT Engine')) {
      return '$nickname • Trợ lý đồng hành';
    }
    return '$nickname • $cleaned';
  }

  String _formatTime(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  void _showRenameSessionDialog(BuildContext context, ChatSessionModel s) {
    final ctrl = TextEditingController(text: s.title);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Đổi tên cuộc trò chuyện'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Tên chủ đề trò chuyện',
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
                  .renameChatSession(s.sessionId, ctrl.text);
              Navigator.pop(ctx);
            },
            child: const Text('Lưu tên mới'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = ref.watch(mindCheckProvider);
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sessionMessages = appState.messages
        .where((m) => m.sessionId == appState.activeChatSessionId)
        .toList();
    final lastMsg = sessionMessages.isNotEmpty ? sessionMessages.last : null;

    final keyboardInset = MediaQuery.of(context).viewInsets.bottom;
    final isKeyboardOpen = keyboardInset > 60;
    final (modeIcon, modeLabel) = _chatModeMeta(appState.chatMode);

    return LayoutBuilder(
      builder: (context, constraints) {
        final showSidePanel =
            MindCheckBreakpoints.isDesktop(constraints.maxWidth);
        final isCompactWidth = constraints.maxWidth < 460;
        final isCompactHeight = constraints.maxHeight < 520 || isKeyboardOpen;
        final bubbleMaxWidth =
            (constraints.maxWidth * (isCompactWidth ? 0.82 : 0.68))
                .clamp(220.0, 520.0);

        return Row(
          children: [
            Expanded(
              child: Column(
                children: [
                  // Thanh công cụ Chat tối giản 1 dòng gọn gàng (ưu tiên tối đa khung tin nhắn)
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      isCompactWidth ? 12 : 16,
                      isCompactHeight ? 4 : 8,
                      isCompactWidth ? 12 : 16,
                      4,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 780),
                        child: Row(
                          children: [
                            Flexible(
                              child: Material(
                                color: isDark
                                    ? const Color(0xFF17272C)
                                    : Colors.white,
                                shape: StadiumBorder(
                                  side: BorderSide(
                                    color: isDark
                                        ? const Color(0xFF273E45)
                                        : AppColors.healingBorder,
                                  ),
                                ),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(999),
                                  onTap: () => _openChatToolsSheet(context),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 7,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: BoxDecoration(
                                            color: appState.simulateOfflineMode
                                                ? AppColors.riskHigh
                                                : AppColors.riskLow,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 7),
                                        Icon(
                                          modeIcon,
                                          size: 15,
                                          color: cs.primary,
                                        ),
                                        const SizedBox(width: 5),
                                        Flexible(
                                          child: Text(
                                            modeLabel,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                              color: cs.onSurface,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 3),
                                        Icon(
                                          Icons.keyboard_arrow_down_rounded,
                                          size: 17,
                                          color: cs.onSurfaceVariant,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const Spacer(),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              style: IconButton.styleFrom(
                                backgroundColor: isDark
                                    ? const Color(0xFF17272C)
                                    : Colors.white,
                                side: BorderSide(
                                  color: isDark
                                      ? const Color(0xFF273E45)
                                      : AppColors.healingBorder,
                                ),
                              ),
                              tooltip:
                                  'Lịch sử (${appState.chatSessions.length})',
                              onPressed: () =>
                                  _openChatHistoryBottomSheet(context),
                              icon: Badge(
                                label: Text('${appState.chatSessions.length}'),
                                backgroundColor: AppColors.healingTeal,
                                child: Icon(
                                  Icons.history_rounded,
                                  size: 19,
                                  color: cs.onSurface,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            IconButton.filledTonal(
                              style: IconButton.styleFrom(
                                backgroundColor: isDark
                                    ? const Color(0xFF1F3E3B)
                                    : AppColors.healingTealSoft,
                                foregroundColor: isDark
                                    ? const Color(0xFF63E6D1)
                                    : AppColors.healingTealDeep,
                              ),
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Cuộc trò chuyện mới',
                              onPressed: () => ref
                                  .read(mindCheckProvider.notifier)
                                  .createNewChatSession(),
                              icon: const Icon(
                                Icons.add_comment_rounded,
                                size: 18,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (appState.simulateOfflineMode)
                    Container(
                      width: double.infinity,
                      color: AppColors.riskHighBg,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.wifi_off_rounded,
                            color: AppColors.riskHigh,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Đang mất kết nối mạng. Tin nhắn gửi lúc này sẽ chờ bạn bấm "Thử gửi lại (Retry)" khi có mạng.',
                              style: TextStyle(
                                color: AppColors.riskHigh,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => ref
                                .read(mindCheckProvider.notifier)
                                .toggleOfflineSimulation(false),
                            child: const Text('Kết nối lại'),
                          ),
                        ],
                      ),
                    ),
                  if (appState.activeCrisisBanner)
                    StickyCrisisBanner(
                      alert: appState.activeCrisisAlert,
                      onBookCounselor: () => widget.onNavigateTab(3),
                      onOpenSafetyScreen: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SafetySupportScreen(),
                        ),
                      ),
                      onDismiss: () => ref
                          .read(mindCheckProvider.notifier)
                          .dismissActiveCrisisBanner(),
                    ),
                  if (!isCompactHeight && !appState.activeCrisisBanner)
                    ScheduleAwareCheckinBanner(
                      greeting: appState.checkinGreeting,
                      upcomingEvents: appState.upcomingScheduleEvents,
                      companionNickname: appState.companionPref.nickname,
                      onSelectPrompt: _send,
                    ),
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 780),
                        child: ListView.builder(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          controller: _scrollCtrl,
                          padding: EdgeInsets.symmetric(
                            horizontal: isCompactWidth ? 12 : 18,
                            vertical: 12,
                          ),
                          itemCount: sessionMessages.length +
                              (appState.isAiTyping ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index == sessionMessages.length) {
                              return Align(
                                alignment: Alignment.centerLeft,
                                child: Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      RuriStickerView.byId(
                                        'phan_van',
                                        size: 42,
                                        radius: 14,
                                      ),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 9,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isDark
                                                ? const Color(0xFF1D3534)
                                                : AppColors.healingTealSoft,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              SizedBox(
                                                width: 13,
                                                height: 13,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: cs.primary,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Flexible(
                                                child: Text(
                                                  '${appState.companionPref.nickname} đang lắng nghe...',
                                                  style: TextStyle(
                                                    color: cs.primary,
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                  overflow:
                                                      TextOverflow.ellipsis,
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
                            }

                            final msg = sessionMessages[index];
                            final isUser = msg.role == 'user';
                            final isSafety =
                                msg.suggestedAction == 'open_safety_support';

                            return _buildMessageItem(
                              context: context,
                              msg: msg,
                              isUser: isUser,
                              isSafety: isSafety,
                              bubbleMaxWidth: bubbleMaxWidth,
                              appState: appState,
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                  if (lastMsg != null && lastMsg.quickReplies.isNotEmpty)
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        isCompactWidth ? 12 : 16,
                        2,
                        isCompactWidth ? 12 : 16,
                        isCompactHeight ? 4 : 6,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 780),
                          child: (isCompactHeight || isCompactWidth)
                              ? SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: lastMsg.quickReplies
                                        .map(
                                          (qr) => Padding(
                                            padding:
                                                const EdgeInsets.only(right: 8),
                                            child: _buildQuickReplyChip(
                                              context,
                                              qr,
                                              compact: true,
                                            ),
                                          ),
                                        )
                                        .toList(),
                                  ),
                                )
                              : Align(
                                  alignment: Alignment.centerLeft,
                                  child: Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: lastMsg.quickReplies
                                        .map(
                                          (qr) => _buildQuickReplyChip(
                                            context,
                                            qr,
                                          ),
                                        )
                                        .toList(),
                                  ),
                                ),
                        ),
                      ),
                    ),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        isCompactWidth ? 12 : 16,
                        4,
                        isCompactWidth ? 12 : 16,
                        8,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 780),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF17262B)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(
                                color: isDark
                                    ? const Color(0xFF283E45)
                                    : AppColors.healingBorder,
                              ),
                              boxShadow: AppShadows.softCard(isDark: isDark),
                            ),
                            child: Row(
                              children: [
                                IconButton.filledTonal(
                                  tooltip: 'Gửi Sticker Rù Rì',
                                  style: IconButton.styleFrom(
                                    backgroundColor: isDark
                                        ? const Color(0xFF1F3E3B)
                                        : AppColors.healingTealSoft,
                                    foregroundColor: isDark
                                        ? const Color(0xFF63E6D1)
                                        : AppColors.healingTealDeep,
                                    minimumSize: const Size(40, 40),
                                    padding: const EdgeInsets.all(9),
                                  ),
                                  onPressed: () => showRuriStickerPickerSheet(
                                    context,
                                    onSelectSticker: _sendSticker,
                                  ),
                                  icon: const Icon(
                                    Icons.emoji_emotions_outlined,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: TextField(
                                    controller: _msgCtrl,
                                    textInputAction: TextInputAction.send,
                                    minLines: 1,
                                    maxLines: 3,
                                    decoration: InputDecoration(
                                      hintText:
                                          'Tâm sự cùng ${appState.companionPref.nickname}...',
                                      filled: false,
                                      isDense: true,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 10,
                                      ),
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                    ),
                                    onSubmitted: _send,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                IconButton.filled(
                                  tooltip: 'Gửi tin nhắn',
                                  style: IconButton.styleFrom(
                                    backgroundColor: AppColors.healingTeal,
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size(42, 42),
                                    padding: const EdgeInsets.all(10),
                                  ),
                                  onPressed: () => _send(_msgCtrl.text),
                                  icon: const Icon(
                                    Icons.arrow_upward_rounded,
                                    size: 20,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (showSidePanel) ...[
              Container(
                width: 1,
                color: isDark
                    ? const Color(0xFF23373D)
                    : AppColors.healingBorder,
              ),
              SizedBox(
                width: 316,
                child: _buildDesktopCompanionSidePanel(appState),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildQuickReplyChip(
    BuildContext context,
    String qr, {
    bool compact = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cs = Theme.of(context).colorScheme;
    final lower = qr.toLowerCase();
    final isUrgent =
        lower.contains('hỗ trợ an toàn') || lower.contains('khẩn cấp');
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        visualDensity: VisualDensity.compact,
        minimumSize: const Size(44, 34),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 14,
          vertical: 6,
        ),
        foregroundColor: isUrgent
            ? AppColors.riskHigh
            : (isDark ? const Color(0xFF63E6D1) : AppColors.healingTealDeep),
        backgroundColor: isUrgent
            ? (isDark ? const Color(0xFF3E1820) : AppColors.riskHighBg)
            : (isDark ? const Color(0xFF17272C) : Colors.white),
        side: BorderSide(
          color: isUrgent
              ? AppColors.riskHigh.withValues(alpha: 0.7)
              : (isDark
                  ? const Color(0xFF284249)
                  : cs.primary.withValues(alpha: 0.3)),
        ),
        shape: const StadiumBorder(),
      ),
      onPressed: () => _handleQuickReply(context, qr),
      child: Text(
        qr,
        style: TextStyle(
          fontSize: compact ? 12 : 12.5,
          fontWeight: isUrgent ? FontWeight.w700 : FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildMessageItem({
    required BuildContext context,
    required ChatMessageModel msg,
    required bool isUser,
    required bool isSafety,
    required double bubbleMaxWidth,
    required MindCheckAppState appState,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cs = Theme.of(context).colorScheme;
    final userSticker = isUser
        ? (RuriStickerCatalog.byId(msg.stickerId) ??
            RuriStickerCatalog.extractStickerFromText(msg.text))
        : null;
    final aiSticker =
        !isUser ? RuriStickerCatalog.pickForAssistantMessage(msg) : null;

    final bubble = Container(
      margin: const EdgeInsets.symmetric(vertical: 5),
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
      constraints: BoxConstraints(maxWidth: bubbleMaxWidth),
      decoration: BoxDecoration(
        gradient: isUser && msg.state != 'failed'
            ? const LinearGradient(
                colors: [Color(0xFF30AB9D), Color(0xFF249084)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: isUser
            ? (msg.state == 'failed' ? AppColors.riskCritical : null)
            : (isSafety
                ? (isDark ? const Color(0xFF3A161D) : AppColors.riskHighBg)
                : (isDark ? const Color(0xFF17262B) : Colors.white)),
        border: isUser
            ? null
            : Border.all(
                color: isSafety
                    ? const Color(0xFFFCA5A5)
                    : (isDark
                        ? const Color(0xFF263B42)
                        : AppColors.healingBorder),
              ),
        boxShadow: isUser ? null : AppShadows.softCard(isDark: isDark),
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(22),
          topRight: const Radius.circular(22),
          bottomLeft: Radius.circular(isUser ? 22 : 7),
          bottomRight: Radius.circular(isUser ? 7 : 22),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (userSticker != null) ...[
            Center(
              child: RuriStickerView(
                sticker: userSticker,
                size: 112,
                radius: 18,
              ),
            ),
            const SizedBox(height: 6),
            Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  userSticker.label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ] else if (isUser)
            Text(
              msg.text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14.5,
                height: 1.48,
              ),
            )
          else ...[
            if (aiSticker != null) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  RuriStickerView(
                    sticker: aiSticker,
                    size: 54,
                    radius: 16,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isSafety
                            ? Colors.white.withValues(alpha: isDark ? 0.14 : 0.7)
                            : (isDark
                                ? const Color(0xFF1F3E3B)
                                : AppColors.healingTealSoft),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        aiSticker.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: isSafety
                              ? AppColors.riskHigh
                              : (isDark
                                  ? const Color(0xFF63E6D1)
                                  : AppColors.healingTealDeep),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            RichChatText(
              text: msg.text,
              baseStyle: TextStyle(
                color: cs.onSurface,
                fontSize: 14.5,
                height: 1.5,
              ),
            ),
          ],
          const SizedBox(height: 6),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!isUser) ...[
                Flexible(
                  child: Text(
                    isSafety
                        ? '🛡️ Hỗ trợ An toàn Khẩn cấp'
                        : '✨ ${_cleanTopicLabel(msg.providerBadge, appState.companionPref.nickname)}',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: cs.onSurfaceVariant,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  ' • ',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
              Text(
                _formatTime(msg.createdAt),
                style: TextStyle(
                  fontSize: 10.5,
                  color: isUser ? Colors.white70 : cs.onSurfaceVariant,
                ),
              ),
            ],
          ),
          if (msg.state == 'failed') ...[
            const SizedBox(height: 8),
            const Text(
              '⚠️ Chưa gửi được do mất kết nối mạng',
              style: TextStyle(
                color: Colors.amberAccent,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            FilledButton.tonalIcon(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.riskCritical,
                visualDensity: VisualDensity.compact,
              ),
              onPressed: () => _retryMessage(msg.messageId),
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text(
                'Thử gửi lại (Retry)',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ],
      ),
    );

    return Column(
      crossAxisAlignment:
          isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        if (isUser)
          bubble
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 6, right: 8),
                child: isSafety
                    ? const CircleAvatar(
                        radius: 14,
                        backgroundColor: AppColors.riskHighBg,
                        child: Icon(
                          Icons.health_and_safety_rounded,
                          size: 16,
                          color: AppColors.riskHigh,
                        ),
                      )
                    : const RuriMascotAvatar(
                        size: 28,
                        isCircle: true,
                      ),
              ),
              Flexible(child: bubble),
            ],
          ),
        if (msg.memoryProposal != null &&
            msg.memoryProposal!.status == 'proposed')
          Container(
            margin: const EdgeInsets.only(bottom: 8, left: 36, top: 4),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.healingWarmSand,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.healingBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.bookmark_add_outlined,
                      size: 18,
                      color: AppColors.healingTeal,
                    ),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Bạn có muốn AI ghi nhớ điều này cho lần sau không?',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: AppColors.slateText,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '"${msg.memoryProposal!.candidateText}"',
                  style: const TextStyle(
                    fontStyle: FontStyle.italic,
                    color: AppColors.slateText,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    FilledButton(
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: () => ref
                          .read(mindCheckProvider.notifier)
                          .respondToMemoryProposal(
                            msg.messageId,
                            msg.memoryProposal!,
                            true,
                          ),
                      child: const Text('Cho phép ghi nhớ'),
                    ),
                    TextButton(
                      onPressed: () => ref
                          .read(mindCheckProvider.notifier)
                          .respondToMemoryProposal(
                            msg.messageId,
                            msg.memoryProposal!,
                            false,
                          ),
                      child: const Text('Không lưu'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        if (msg.suggestedAction == 'suggest_screening' &&
            !appState.suppressScreeningSuggestion)
          Container(
            margin: const EdgeInsets.only(bottom: 8, left: 36, top: 4),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.healingTealSoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: AppColors.healingTeal.withValues(alpha: 0.35),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '🌿 Gợi ý bài sàng lọc tự nguyện (PHQ-9 / GAD-7)',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: AppColors.healingTeal,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Dành 2 phút thực hiện bảng hỏi chuẩn hóa để hiểu rõ hơn mức độ căng thẳng của bạn nhé.',
                  style: TextStyle(fontSize: 12.8, color: AppColors.slateText),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    FilledButton(
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: () => widget.onNavigateTab(2),
                      child: const Text('Thực hiện bài sàng lọc'),
                    ),
                    TextButton(
                      onPressed: () => ref
                          .read(mindCheckProvider.notifier)
                          .dismissScreeningSuggestion(),
                      child: const Text('Để sau'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        if (!isUser && msg.scheduleProposals.isNotEmpty)
          ...msg.scheduleProposals.map(
            (prop) => ScheduleProposalCard(
              proposal: prop,
              calendarMode: appState.calendarStatus.calendarMode,
              onConfirm: (edited) => ref
                  .read(mindCheckProvider.notifier)
                  .confirmScheduleProposal(
                    messageId: msg.messageId,
                    editedProposal: edited,
                  ),
              onDismiss: () => ref
                  .read(mindCheckProvider.notifier)
                  .dismissScheduleProposal(
                    messageId: msg.messageId,
                    proposalId: prop.proposalId,
                  ),
            ),
          ),
        if (!isUser &&
            msg.softNudge != null &&
            msg.suggestedAction != 'open_safety_support' &&
            msg.suggestedAction != 'suggest_screening')
          SoftNudgeChipBar(
            nudge: msg.softNudge!,
            onNavigateTab: widget.onNavigateTab,
          ),
        if (msg.suggestedAction == 'open_safety_support' || msg.crisisTriggered)
          Padding(
            padding: const EdgeInsets.only(bottom: 8, left: 36, top: 4),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.riskHigh,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () =>
                      launchSafeEmergencyCall(context, '115', 'Cấp cứu 115'),
                  icon: const Icon(Icons.call_rounded),
                  label: const Text('Gọi 115'),
                ),
                FilledButton.tonalIcon(
                  onPressed: () =>
                      launchSafeEmergencyCall(context, '111', 'Tổng đài 111'),
                  icon: const Icon(Icons.support_agent_rounded),
                  label: const Text('Gọi 111'),
                ),
                OutlinedButton.icon(
                  onPressed: () => widget.onNavigateTab(3),
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: const Text('Đặt lịch với chuyên gia trường'),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildDesktopCompanionSidePanel(MindCheckAppState appState) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cs = Theme.of(context).colorScheme;
    final completedActs = appState.dailyActivities
        .where((a) => a.status == 'completed')
        .length;

    return Container(
      color: isDark ? const Color(0xFF132024) : AppColors.healingCanvas,
      padding: const EdgeInsets.all(18),
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF1B3433)
                  : AppColors.healingTealSoft,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: isDark
                    ? const Color(0xFF28504D)
                    : const Color(0xFFC9EFE5),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    RuriStickerView.byId('nhay_mat', size: 46, radius: 14),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Góc nhỏ của ${appState.companionPref.userPronoun}',
                            style: TextStyle(
                              color: isDark
                                  ? const Color(0xFFEAF7F5)
                                  : AppColors.studentInk,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Check-in: ${appState.moodEntries.length} • CBT: $completedActs/${appState.dailyActivities.length}',
                            style: TextStyle(
                              color: cs.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.black.withValues(alpha: 0.22)
                        : Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    '🛡️ ${appState.emergencyShareMode.displayLabel}',
                    style: TextStyle(
                      color: isDark
                          ? const Color(0xFF63E6D1)
                          : AppColors.healingTealDeep,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF1F3E3B)
                      : AppColors.healingTealSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.spa_outlined,
                  color: cs.primary,
                  size: 19,
                ),
              ),
              title: const Text(
                'Thở & CBT 5 phút',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
              ),
              subtitle: const Text(
                'Thở hộp 4-4-4-4 • Grounding',
                style: TextStyle(fontSize: 12),
              ),
              onTap: () => widget.onNavigateTab(1),
            ),
          ),
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF3A2A1E)
                      : AppColors.healingPeachSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.assignment_turned_in_outlined,
                  color: AppColors.healingPeachAccent,
                  size: 19,
                ),
              ),
              title: const Text(
                'Sàng lọc tự nguyện',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
              ),
              subtitle: const Text(
                'PHQ-9 • GAD-7 • DASS-21',
                style: TextStyle(fontSize: 12),
              ),
              onTap: () => widget.onNavigateTab(2),
            ),
          ),
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Trí nhớ AI đang bật',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton(
                onPressed: () => widget.onNavigateTab(4),
                child: const Text('Quản lý'),
              ),
            ],
          ),
          if (appState.memories.isEmpty)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF17262B)
                    : Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFF23373D)
                      : AppColors.healingBorder,
                ),
              ),
              child: Row(
                children: [
                  RuriStickerView.byId('chup_anh', size: 36, radius: 10),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Chưa lưu mục nào. Rù Rì chỉ nhớ khi bạn đồng ý nhé.',
                      style: TextStyle(
                        fontSize: 12,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            ...appState.memories.map(
              (m) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: ListTile(
                  dense: true,
                  tileColor: isDark
                      ? const Color(0xFF1B3332)
                      : AppColors.healingTealSoft,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  title: Text(m.text, style: const TextStyle(fontSize: 12.5)),
                  trailing: IconButton(
                    icon: const Icon(Icons.close_rounded, size: 16),
                    onPressed: () => ref
                        .read(mindCheckProvider.notifier)
                        .deleteApprovedMemory(m.memoryId),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Lớp phủ Hỗ trợ Khẩn cấp Tức thì (7C Hybrid Escalation)
class _CrisisSupportOverlaySheet extends StatefulWidget {
  final CrisisAlertModel alert;
  final List<SafetyHotlineModel> hotlines;
  final VoidCallback onOpenFullSafetyScreen;
  final VoidCallback onBookPriorityCounseling;

  const _CrisisSupportOverlaySheet({
    required this.alert,
    required this.hotlines,
    required this.onOpenFullSafetyScreen,
    required this.onBookPriorityCounseling,
  });

  @override
  State<_CrisisSupportOverlaySheet> createState() =>
      _CrisisSupportOverlaySheetState();
}

class _CrisisSupportOverlaySheetState
    extends State<_CrisisSupportOverlaySheet> {
  Timer? _breathTimer;
  int _phaseIndex = 0;
  int _secondsLeft = 4;
  bool _breathingActive = false;

  static const List<String> _phases = [
    'Hít vào chậm bằng mũi',
    'Giữ nhẹ hơi thở',
    'Thở ra thật chậm',
    'Thả lỏng vai & nghỉ',
  ];

  @override
  void dispose() {
    _breathTimer?.cancel();
    super.dispose();
  }

  void _toggleBreathing() {
    if (_breathingActive) {
      _breathTimer?.cancel();
      setState(() => _breathingActive = false);
      return;
    }
    setState(() {
      _breathingActive = true;
      _phaseIndex = 0;
      _secondsLeft = 4;
    });
    _breathTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (_secondsLeft > 1) {
          _secondsLeft--;
        } else {
          _phaseIndex = (_phaseIndex + 1) % _phases.length;
          _secondsLeft = 4;
        }
      });
    });
  }

  Future<void> _callHotline(SafetyHotlineModel h) async {
    await launchSafeEmergencyCall(context, h.phone, h.name);
  }

  @override
  Widget build(BuildContext context) {
    final isIdentified =
        widget.alert.shareMode == EmergencyShareMode.identifiedEmergency;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.riskHighBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.emergency_rounded,
                      color: AppColors.riskHigh,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Bạn không một mình — Hỗ trợ khẩn cấp 24/7',
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.riskCritical,
                          ),
                        ),
                        Text(
                          'Mã ca hỗ trợ: ${widget.alert.caseCode} • ${widget.alert.shareMode.displayLabel}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.portalMutedText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.healingTealSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isIdentified
                      ? 'Theo cài đặt Định danh khẩn cấp bạn đã chọn, phiếu cảnh báo (${widget.alert.caseCode}) kèm thông tin liên hệ đã được đẩy đến Chuyên viên tâm lý trực ca để hỗ trợ kịp thời.'
                      : 'Theo cài đặt Ẩn danh có mã ca bạn đã chọn, phiếu cảnh báo (${widget.alert.caseCode}) đã được gửi ẩn danh (không lộ tên/SĐT) đến Chuyên viên tâm lý trực ca.',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.healingTeal,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Gọi hỗ trợ ngay lập tức (1 chạm):',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                  color: AppColors.slateText,
                ),
              ),
              const SizedBox(height: 8),
              ...widget.hotlines.take(3).map(
                    (h) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        dense: true,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: const BorderSide(color: AppColors.healingBorder),
                        ),
                        tileColor: AppColors.healingCanvas,
                        leading: const CircleAvatar(
                          backgroundColor: AppColors.riskHighBg,
                          child: Icon(
                            Icons.call_rounded,
                            color: AppColors.riskHigh,
                            size: 18,
                          ),
                        ),
                        title: Text(
                          '${h.phone} — ${h.name}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        subtitle: Text(
                          h.hours,
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        trailing: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.riskHigh,
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () => _callHotline(h),
                          child: const Text('Gọi ngay'),
                        ),
                      ),
                    ),
                  ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.healingWarmSand,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.healingBorder),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.air_rounded,
                      color: AppColors.healingTeal,
                      size: 24,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _breathingActive
                                ? '${_phases[_phaseIndex]} (${_secondsLeft}s)'
                                : 'Neo cảm xúc nhanh: Nhịp thở 4-4-4-4',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: AppColors.slateText,
                            ),
                          ),
                          const Text(
                            'Cùng hít thở chậm vài nhịp để ổn định nhịp tim.',
                            style: TextStyle(
                              fontSize: 11.8,
                              color: AppColors.portalMutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton(
                      onPressed: _toggleBreathing,
                      child: Text(_breathingActive ? 'Dừng' : 'Bắt đầu'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: widget.onOpenFullSafetyScreen,
                      icon: const Icon(Icons.shield_outlined, size: 17),
                      label: const Text('Danh bạ S21'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: widget.onBookPriorityCounseling,
                      icon: const Icon(Icons.calendar_month_rounded, size: 17),
                      label: const Text('Đặt lịch ưu tiên'),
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