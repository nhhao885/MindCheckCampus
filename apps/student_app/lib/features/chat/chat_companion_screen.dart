import 'dart:async';
import '../../core/widgets/ux_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/state_provider.dart';
import '../../app/theme.dart';
import '../../shared/local_preferences.dart';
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
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _openChatHistoryBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return Consumer(
          builder: (context, refSheet, _) {
            final state = refSheet.watch(mindCheckProvider);
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Các phiên trò chuyện của bạn',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.slateText,
                            ),
                          ),
                        ),
                        FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () {
                            refSheet
                                .read(mindCheckProvider.notifier)
                                .createNewChatSession();
                            Navigator.pop(sheetCtx);
                          },
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Phiên mới'),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 320),
                      child: ListView.builder(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                        shrinkWrap: true,
                        itemCount: state.chatSessions.length,
                        itemBuilder: (ctx, idx) {
                          final s = state.chatSessions[idx];
                          final isSelected =
                              s.sessionId == state.activeChatSessionId;
                          return ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            selected: isSelected,
                            leading: Icon(
                              isSelected
                                  ? Icons.chat_bubble_rounded
                                  : Icons.chat_bubble_outline_rounded,
                              color: isSelected
                                  ? AppColors.healingTeal
                                  : AppColors.portalMutedText,
                              size: 19,
                            ),
                            title: Text(
                              s.title,
                              style: TextStyle(
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isSelected
                                    ? AppColors.healingTeal
                                    : AppColors.slateText,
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
                                  icon: const Icon(Icons.edit_outlined, size: 18),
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
        latest.suggestedAction == 'open_safety_support' &&
        !_escalatedMessageIds.contains(latest.messageId)) {
      _escalatedMessageIds.add(latest.messageId);
      final alert =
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
    final sessionMessages = appState.messages
        .where((m) => m.sessionId == appState.activeChatSessionId)
        .toList();
    final lastMsg = sessionMessages.isNotEmpty ? sessionMessages.last : null;

    final keyboardInset = MediaQuery.of(context).viewInsets.bottom;
    final isKeyboardOpen = keyboardInset > 60;

    return LayoutBuilder(
      builder: (context, constraints) {
        final showSidePanel =
            MindCheckBreakpoints.isDesktop(constraints.maxWidth);
        final isCompactWidth = constraints.maxWidth < 460;
        final isCompactHeight = constraints.maxHeight < 520 || isKeyboardOpen;
        final bubbleMaxWidth =
            (constraints.maxWidth * (isCompactWidth ? 0.82 : 0.68))
                .clamp(220.0, 500.0);

        return Row(
          children: [
            Expanded(
              child: Column(
                children: [
                  // Thanh trạng thái Người bạn số (Warm & Healing Presence Bar)
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: isCompactWidth ? 12 : 16,
                      vertical: 8,
                    ),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        bottom: BorderSide(color: AppColors.healingBorder),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Stack(
                              children: [
                                const CircleAvatar(
                                  radius: 18,
                                  backgroundColor: AppColors.healingTealSoft,
                                  child: Icon(
                                    Icons.spa_rounded,
                                    size: 19,
                                    color: AppColors.healingTeal,
                                  ),
                                ),
                                Positioned(
                                  right: 0,
                                  bottom: 0,
                                  child: Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: appState.simulateOfflineMode
                                          ? AppColors.riskHigh
                                          : AppColors.riskLow,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: GestureDetector(
                                onTap: () => showCompanionPersonalizationModal(
                                  context,
                                  ref,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${appState.companionPref.nickname} • ${appState.companionPref.tone}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13.5,
                                        color: AppColors.slateText,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      '${appState.chatMode == "study" ? "Chế độ Học tập & Kỹ năng" : (appState.chatMode == "cbt" ? "Chế độ Tâm sự & CBT" : (appState.chatMode == "casual" ? "Chế độ Đời sống & Tán gẫu" : "Trợ lý AI đa năng • Tự nhận diện chủ đề"))} • Xưng "${appState.companionPref.aiPronoun}" - gọi "${appState.companionPref.userPronoun}"',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.portalMutedText,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip:
                                  'Lịch sử (${appState.chatSessions.length})',
                              onPressed: () =>
                                  _openChatHistoryBottomSheet(context),
                              icon: Badge(
                                label: Text('${appState.chatSessions.length}'),
                                backgroundColor: AppColors.healingTeal,
                                child: const Icon(
                                  Icons.history_rounded,
                                  size: 20,
                                  color: AppColors.slateText,
                                ),
                              ),
                            ),
                            IconButton.filledTonal(
                              style: IconButton.styleFrom(
                                backgroundColor: AppColors.healingTealSoft,
                                foregroundColor: AppColors.healingTeal,
                              ),
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Cuộc trò chuyện mới',
                              onPressed: () => ref
                                  .read(mindCheckProvider.notifier)
                                  .createNewChatSession(),
                              icon: const Icon(
                                Icons.add_comment_outlined,
                                size: 18,
                              ),
                            ),
                          ],
                        ),
                        if (!isKeyboardOpen) ...[
                          const SizedBox(height: 6),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                ChoiceChip(
                                  visualDensity: VisualDensity.compact,
                                  avatar: const Icon(Icons.auto_awesome_rounded, size: 14),
                                  label: const Text('Đa năng', style: TextStyle(fontSize: 11.5)),
                                  selected: appState.chatMode == 'auto',
                                  onSelected: (_) => ref
                                      .read(mindCheckProvider.notifier)
                                      .setChatMode('auto'),
                                ),
                                const SizedBox(width: 6),
                                ChoiceChip(
                                  visualDensity: VisualDensity.compact,
                                  avatar: const Icon(Icons.school_outlined, size: 14),
                                  label: const Text('Học tập', style: TextStyle(fontSize: 11.5)),
                                  selected: appState.chatMode == 'study',
                                  onSelected: (_) => ref
                                      .read(mindCheckProvider.notifier)
                                      .setChatMode('study'),
                                ),
                                const SizedBox(width: 6),
                                ChoiceChip(
                                  visualDensity: VisualDensity.compact,
                                  avatar: const Icon(Icons.favorite_border_rounded, size: 14),
                                  label: const Text('Tâm sự CBT', style: TextStyle(fontSize: 11.5)),
                                  selected: appState.chatMode == 'cbt',
                                  onSelected: (_) => ref
                                      .read(mindCheckProvider.notifier)
                                      .setChatMode('cbt'),
                                ),
                                const SizedBox(width: 6),
                                ChoiceChip(
                                  visualDensity: VisualDensity.compact,
                                  avatar: const Icon(Icons.coffee_outlined, size: 14),
                                  label: const Text('Đời sống', style: TextStyle(fontSize: 11.5)),
                                  selected: appState.chatMode == 'casual',
                                  onSelected: (_) => ref
                                      .read(mindCheckProvider.notifier)
                                      .setChatMode('casual'),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                ActionChip(
                                  visualDensity: VisualDensity.compact,
                                  avatar: const Icon(
                                    Icons.shield_outlined,
                                    size: 14,
                                    color: AppColors.healingTeal,
                                  ),
                                  label: Text(
                                    'Bảo vệ: ${appState.emergencyShareMode.displayLabel}',
                                    style: const TextStyle(fontSize: 11.5),
                                  ),
                                  onPressed: () => widget.onNavigateTab(4),
                                ),
                                const SizedBox(width: 6),
                                ActionChip(
                                  visualDensity: VisualDensity.compact,
                                  avatar: const Icon(
                                    Icons.mood_rounded,
                                    size: 14,
                                    color: AppColors.healingAccentAmber,
                                  ),
                                  label: Text(
                                    appState.moodEntries.isEmpty
                                        ? 'Check-in cảm xúc'
                                        : appState.moodEntries.first.moodChoice,
                                    style: const TextStyle(fontSize: 11.5),
                                  ),
                                  onPressed: () => widget.onNavigateTab(1),
                                ),
                                const SizedBox(width: 6),
                                ActionChip(
                                  visualDensity: VisualDensity.compact,
                                  avatar: const Icon(
                                    Icons.memory_rounded,
                                    size: 14,
                                    color: AppColors.healingTeal,
                                  ),
                                  label: Text(
                                    'Trí nhớ: ${appState.memories.length}',
                                    style: const TextStyle(fontSize: 11.5),
                                  ),
                                  onPressed: () => widget.onNavigateTab(4),
                                ),
                                
                              ],
                            ),
                          ),
                        ],
                      ],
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
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 780),
                        child: ListView.builder(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                          controller: _scrollCtrl,
                          padding: EdgeInsets.symmetric(
                            horizontal: isCompactWidth ? 12 : 16,
                            vertical: 14,
                          ),
                          itemCount: sessionMessages.length +
                              (appState.isAiTyping ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index == sessionMessages.length) {
                              return Align(
                                alignment: Alignment.centerLeft,
                                child: Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Chip(
                                    backgroundColor: AppColors.healingTealSoft,
                                    avatar: const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.healingTeal,
                                      ),
                                    ),
                                    label: Text(
                                      '${appState.companionPref.nickname} đang lắng nghe...',
                                      style: const TextStyle(
                                        color: AppColors.healingTeal,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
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
                    Container(
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        border: Border(
                          top: BorderSide(color: AppColors.healingBorder),
                        ),
                      ),
                      padding: EdgeInsets.symmetric(
                        horizontal: isCompactWidth ? 12 : 16,
                        vertical: isCompactHeight ? 6 : 10,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 780),
                          child: isCompactHeight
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
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Gợi ý phản hồi nhanh:',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.portalMutedText,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Wrap(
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
                                  ],
                                ),
                        ),
                      ),
                    ),
                  SafeArea(
                    top: false,
                    child: Container(
                      color: Colors.white,
                      padding: EdgeInsets.symmetric(
                        horizontal: isCompactWidth ? 10 : 14,
                        vertical: 10,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 780),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _msgCtrl,
                                  textInputAction: TextInputAction.send,
                                  minLines: 1,
                                  maxLines: 3,
                                  decoration: InputDecoration(
                                    hintText:
                                        'Hỏi bất cứ điều gì hoặc tâm sự cùng ${appState.companionPref.nickname}...',
                                    filled: true,
                                    fillColor: AppColors.healingCanvas,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 12,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(28),
                                      borderSide: const BorderSide(
                                        color: AppColors.healingBorder,
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(28),
                                      borderSide: const BorderSide(
                                        color: AppColors.healingBorder,
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(28),
                                      borderSide: const BorderSide(
                                        color: AppColors.healingTeal,
                                        width: 1.6,
                                      ),
                                    ),
                                  ),
                                  onSubmitted: _send,
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton.filled(
                                tooltip: 'Gửi tin nhắn',
                                style: IconButton.styleFrom(
                                  backgroundColor: AppColors.healingTeal,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.all(13),
                                ),
                                onPressed: () => _send(_msgCtrl.text),
                                icon: const Icon(Icons.send_rounded),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (showSidePanel) ...[
              const VerticalDivider(width: 1),
              SizedBox(
                width: 320,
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
    final lower = qr.toLowerCase();
    final isUrgent =
        lower.contains('hỗ trợ an toàn') || lower.contains('khẩn cấp');
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        visualDensity: VisualDensity.compact,
        foregroundColor: isUrgent ? AppColors.riskHigh : AppColors.healingTeal,
        backgroundColor: isUrgent ? AppColors.riskHighBg : Colors.white,
        side: BorderSide(
          color: isUrgent ? AppColors.riskHigh : AppColors.healingTeal,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      onPressed: () => _handleQuickReply(context, qr),
      child: Text(
        qr,
        style: TextStyle(
          fontSize: compact ? 12.2 : 12.8,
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
    final bubble = Container(
      margin: const EdgeInsets.symmetric(vertical: 5),
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
      constraints: BoxConstraints(maxWidth: bubbleMaxWidth),
      decoration: BoxDecoration(
        color: isUser
            ? (msg.state == 'failed'
                ? AppColors.riskCritical
                : AppColors.healingTeal)
            : (isSafety ? AppColors.riskHighBg : Colors.white),
        border: isUser
            ? null
            : Border.all(
                color: isSafety
                    ? const Color(0xFFFCA5A5)
                    : AppColors.healingBorder,
              ),
        boxShadow: isUser
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.025),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(20),
          topRight: const Radius.circular(20),
          bottomLeft: Radius.circular(isUser ? 20 : 6),
          bottomRight: Radius.circular(isUser ? 6 : 20),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          isUser
              ? Text(msg.text, style: TextStyle(
              color: isUser ? Colors.white : AppColors.slateText,
              fontSize: 14.6,
              height: 1.48,
            ))
              : RichChatText(text: msg.text, baseStyle: TextStyle(
              color: isUser ? Colors.white : AppColors.slateText,
              fontSize: 14.6,
              height: 1.48,
            )),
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
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.portalMutedText,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Text(
                  ' • ',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: AppColors.portalMutedText,
                  ),
                ),
              ],
              Text(
                _formatTime(msg.createdAt),
                style: TextStyle(
                  fontSize: 10.5,
                  color: isUser ? Colors.white70 : AppColors.portalMutedText,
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
                child: CircleAvatar(
                  radius: 14,
                  backgroundColor: isSafety
                      ? AppColors.riskHighBg
                      : AppColors.healingTealSoft,
                  child: Icon(
                    isSafety
                        ? Icons.health_and_safety_rounded
                        : Icons.spa_rounded,
                    size: 16,
                    color: isSafety
                        ? AppColors.riskHigh
                        : AppColors.healingTeal,
                  ),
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
        if (msg.suggestedAction == 'open_safety_support')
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
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SafetySupportScreen(),
                    ),
                  ),
                  icon: const Icon(Icons.emergency_rounded),
                  label: const Text('Mở Hỗ trợ An toàn & Khẩn cấp'),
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
    final completedActs = appState.dailyActivities
        .where((a) => a.status == 'completed')
        .length;

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(18),
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.healingTeal, Color(0xFF399E96)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Không gian của ${appState.companionPref.userPronoun}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Check-in tuần: ${appState.moodEntries.length} lần • Bài tập CBT: $completedActs/${appState.dailyActivities.length}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    'Bảo vệ khẩn cấp: ${appState.emergencyShareMode.displayLabel}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: AppColors.healingCanvas,
            child: ListTile(
              leading: const Icon(
                Icons.spa_outlined,
                color: AppColors.healingTeal,
              ),
              title: const Text(
                'Bài tập Thở & CBT 5 phút',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
              ),
              subtitle: const Text('Thở hộp 4-4-4-4 • CBT • Grounding'),
              onTap: () => widget.onNavigateTab(1),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            color: AppColors.healingCanvas,
            child: ListTile(
              leading: const Icon(
                Icons.assignment_turned_in_outlined,
                color: AppColors.healingAccentAmber,
              ),
              title: const Text(
                'Sàng lọc tự nguyện',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
              ),
              subtitle: const Text('PHQ-9 • GAD-7 • DASS-21'),
              onTap: () => widget.onNavigateTab(2),
            ),
          ),
          const Divider(height: 28),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Trí nhớ AI đang bật',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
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
            const Text(
              'Chưa có thông tin nào được lưu. AI chỉ ghi nhớ khi bạn bấm cho phép.',
              style: TextStyle(fontSize: 12, color: AppColors.portalMutedText),
            )
          else
            ...appState.memories.map(
              (m) => Container(
                margin: const EdgeInsets.only(bottom: 6),
                decoration: BoxDecoration(
                  color: AppColors.healingTealSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  dense: true,
                  title: Text(m.text, style: const TextStyle(fontSize: 12.5)),
                  trailing: IconButton(
                    icon: const Icon(Icons.close, size: 16),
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
    final dialed = await MindCheckDeviceLauncher.dialEmergencyNumber(h.phone);
    if (!mounted) return;
    if (!dialed) {
      await Clipboard.setData(ClipboardData(text: h.phone));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Đã sao chép số ${h.phone} (${h.name}). Hãy gọi ngay từ điện thoại của bạn.',
          ),
        ),
      );
    }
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