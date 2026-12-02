import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 1. Thẻ chuyển đổi Chế độ Sáng / Tối / Hệ thống (Responsive không tràn nhãn)
class ThemeModeSelectorCard extends StatelessWidget {
  final ThemeMode currentMode;
  final ValueChanged<ThemeMode> onChanged;

  const ThemeModeSelectorCard({
    super.key,
    required this.currentMode,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: cs.primaryContainer.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.contrast_rounded,
                    color: cs.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Giao diện hiển thị',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Chuyển đổi chế độ Sáng dịu mắt hoặc Tối bảo vệ mắt buổi đêm.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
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
                        label: Text('Sáng', overflow: TextOverflow.ellipsis),
                      ),
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.dark,
                        icon: Icon(Icons.dark_mode_outlined, size: 16),
                        label: Text('Tối', overflow: TextOverflow.ellipsis),
                      ),
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.system,
                        icon: Icon(Icons.brightness_auto_outlined, size: 16),
                        label: Text('Auto', overflow: TextOverflow.ellipsis),
                      ),
                    ],
                    selected: {currentMode},
                    onSelectionChanged: (sel) => onChanged(sel.first),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// 2. Hiển thị tin nhắn AI có định dạng (in đậm, gạch đầu dòng, khung code cuộn ngang)
class RichChatText extends StatelessWidget {
  final String text;
  final TextStyle? baseStyle;

  const RichChatText({
    super.key,
    required this.text,
    this.baseStyle,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final style = baseStyle ??
        TextStyle(
          fontSize: 14.5,
          height: 1.5,
          color: cs.onSurface,
        );

    final segments = _splitCodeBlocks(text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < segments.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          if (segments[i].isCode)
            _buildCodeBox(context, segments[i].content, isDark)
          else
            _buildFormattedParagraphs(segments[i].content, style, cs),
        ],
      ],
    );
  }

  Widget _buildCodeBox(BuildContext context, String code, bool isDark) {
    final bg = isDark ? const Color(0xFF0E161B) : const Color(0xFFF1F5F4);
    final border = isDark ? const Color(0xFF283A42) : const Color(0xFFD9E5E2);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.code_rounded, size: 14, color: Colors.teal),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Đoạn mã / Công thức',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white70 : Colors.black54,
                  ),
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: () {
                  Clipboard.setData(ClipboardData(text: code));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Đã sao chép đoạn mã'),
                      duration: Duration(milliseconds: 1200),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.copy_rounded,
                        size: 13,
                        color: isDark ? Colors.tealAccent : Colors.teal,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Chép',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.tealAccent : Colors.teal,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Text(
              code,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 12.5,
                height: 1.45,
                color: isDark ? const Color(0xFFD6F3EE) : const Color(0xFF1E293B),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormattedParagraphs(
    String raw,
    TextStyle style,
    ColorScheme cs,
  ) {
    final lines = raw.split('\n');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < lines.length; i++) ...[
          if (lines[i].trim().isEmpty)
            const SizedBox(height: 6)
          else if (_isBulletLine(lines[i]))
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 6, right: 8),
                    child: Container(
                      width: 5.5,
                      height: 5.5,
                      decoration: BoxDecoration(
                        color: cs.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        style: style,
                        children: _parseInlineSpans(
                          _stripBulletPrefix(lines[i]),
                          style,
                          cs,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: EdgeInsets.only(bottom: i == lines.length - 1 ? 0 : 4),
              child: Text.rich(
                TextSpan(
                  style: style,
                  children: _parseInlineSpans(lines[i], style, cs),
                ),
              ),
            ),
        ],
      ],
    );
  }

  bool _isBulletLine(String line) {
    final t = line.trimLeft();
    return t.startsWith('• ') || t.startsWith('- ') || t.startsWith('* ');
  }

  String _stripBulletPrefix(String line) {
    final t = line.trimLeft();
    return t.length >= 2 ? t.substring(2).trimLeft() : t;
  }

  List<InlineSpan> _parseInlineSpans(
    String line,
    TextStyle base,
    ColorScheme cs,
  ) {
    final spans = <InlineSpan>[];
    final exp = RegExp(r'(\*\*[^*]+\*\*|`[^`]+`)');
    int cursor = 0;
    for (final m in exp.allMatches(line)) {
      if (m.start > cursor) {
        spans.add(TextSpan(text: line.substring(cursor, m.start)));
      }
      final token = m.group(0)!;
      if (token.startsWith('**') && token.endsWith('**')) {
        spans.add(
          TextSpan(
            text: token.substring(2, token.length - 2),
            style: base.copyWith(fontWeight: FontWeight.w700),
          ),
        );
      } else if (token.startsWith('`') && token.endsWith('`')) {
        spans.add(
          TextSpan(
            text: ' ${token.substring(1, token.length - 1)} ',
            style: base.copyWith(
              fontFamily: 'monospace',
              fontSize: (base.fontSize ?? 14) - 1,
              backgroundColor: cs.primaryContainer.withValues(alpha: 0.45),
            ),
          ),
        );
      }
      cursor = m.end;
    }
    if (cursor < line.length) {
      spans.add(TextSpan(text: line.substring(cursor)));
    }
    return spans;
  }

  List<_ChatSegment> _splitCodeBlocks(String input) {
    final result = <_ChatSegment>[];
    final exp = RegExp(r'```(?:[a-zA-Z0-9_+-]*)\n?([\s\S]*?)```');
    int cursor = 0;
    for (final m in exp.allMatches(input)) {
      if (m.start > cursor) {
        final before = input.substring(cursor, m.start).trim();
        if (before.isNotEmpty) result.add(_ChatSegment(before, false));
      }
      final code = (m.group(1) ?? '').trim();
      if (code.isNotEmpty) result.add(_ChatSegment(code, true));
      cursor = m.end;
    }
    if (cursor < input.length) {
      final tail = input.substring(cursor).trim();
      if (tail.isNotEmpty) result.add(_ChatSegment(tail, false));
    }
    if (result.isEmpty) result.add(_ChatSegment(input, false));
    return result;
  }
}

class _ChatSegment {
  final String content;
  final bool isCode;
  const _ChatSegment(this.content, this.isCode);
}

/// 3. Chỉ báo "đang trả lời" gọn nhẹ
class CompactTypingIndicator extends StatelessWidget {
  final String nickname;
  const CompactTypingIndicator({super.key, required this.nickname});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: cs.primary,
              ),
            ),
            const SizedBox(width: 9),
            Flexible(
              child: Text(
                '$nickname đang trả lời...',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: cs.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 4. Thẻ tóm tắt nhanh đầu khung Chat (chip cuộn ngang 1 dòng gọn gàng trên Mobile)
class QuickChatSummaryCard extends StatefulWidget {
  final int streakDays;
  final int weeklyCheckins;
  final int approvedMemoriesCount;
  final void Function(String moodChoice, int moodLevel)? onQuickMood;
  final VoidCallback? onOpenMoodTab;

  const QuickChatSummaryCard({
    super.key,
    required this.streakDays,
    required this.weeklyCheckins,
    required this.approvedMemoriesCount,
    this.onQuickMood,
    this.onOpenMoodTab,
  });

  @override
  State<QuickChatSummaryCard> createState() => _QuickChatSummaryCardState();
}

class _QuickChatSummaryCardState extends State<QuickChatSummaryCard> {
  bool _expanded = false;
  String? _checkedTodayLabel;

  String _greetingByHour() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Chào buổi sáng';
    if (h < 18) return 'Chào buổi chiều';
    return 'Chào buổi tối';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF19262B) : const Color(0xFFEEF7F5);

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                children: [
                  Icon(Icons.wb_sunny_outlined, size: 17, color: cs.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${_greetingByHour()} • Chuỗi ${widget.streakDays} ngày • ${widget.weeklyCheckins} check-in/tuần',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: cs.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _expanded ? 'Thu gọn' : 'Check-in',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: cs.primary,
                    ),
                  ),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: cs.primary,
                  ),
                ],
              ),
            ),
          ),
          if (_expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _checkedTodayLabel != null
                        ? 'Đã ghi nhận nhanh: $_checkedTodayLabel'
                        : 'Cảm giác hiện tại của bạn thế nào? (Chạm 1 lần để lưu)',
                    style: TextStyle(
                      fontSize: 12,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _moodChip(context, '😊 Ổn định', 4),
                        const SizedBox(width: 8),
                        _moodChip(context, '😐 Hơi mệt', 3),
                        const SizedBox(width: 8),
                        _moodChip(context, '😟 Lo lắng', 2),
                        const SizedBox(width: 8),
                        _moodChip(context, '😔 Căng thẳng', 1),
                        if (widget.onOpenMoodTab != null) ...[
                          const SizedBox(width: 8),
                          ActionChip(
                            visualDensity: VisualDensity.compact,
                            avatar: const Icon(Icons.show_chart_rounded, size: 15),
                            label: const Text(
                              'Biểu đồ',
                              style: TextStyle(fontSize: 12),
                            ),
                            onPressed: widget.onOpenMoodTab,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _moodChip(BuildContext context, String label, int level) {
    final selected = _checkedTodayLabel == label;
    return ChoiceChip(
      visualDensity: VisualDensity.compact,
      label: Text(label, style: const TextStyle(fontSize: 12)),
      selected: selected,
      onSelected: (_) {
        setState(() => _checkedTodayLabel = label);
        if (widget.onQuickMood != null) {
          widget.onQuickMood!(label, level);
        } else if (widget.onOpenMoodTab != null) {
          widget.onOpenMoodTab!();
        }
      },
    );
  }
}

/// 5. Biểu đồ đường cảm xúc 7 ngày
class MoodTrendPoint {
  final DateTime date;
  final int level;
  const MoodTrendPoint({required this.date, required this.level});
}

class MoodTrendLineChart extends StatelessWidget {
  final List<MoodTrendPoint> points;

  const MoodTrendLineChart({super.key, required this.points});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final recent = List<MoodTrendPoint>.from(points)
      ..sort((a, b) => a.date.compareTo(b.date));
    final display = recent.length > 7
        ? recent.sublist(recent.length - 7)
        : recent;

    if (display.length < 2) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Ghi nhận ít nhất 2 lượt check-in để vẽ đường xu hướng cảm xúc 7 ngày.',
            style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
          ),
        ),
      );
    }

    return Card(
      color: isDark ? const Color(0xFF152026) : const Color(0xFFF7FBF9),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.trending_up_rounded, size: 18, color: cs.primary),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    'Đường biến thiên cảm xúc gần nhất',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'Thang 1–5',
                  style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 146,
              width: double.infinity,
              child: CustomPaint(
                painter: _MoodLinePainter(
                  points: display,
                  lineColor: cs.primary,
                  gridColor: cs.outlineVariant.withValues(alpha: 0.4),
                  labelColor: cs.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoodLinePainter extends CustomPainter {
  final List<MoodTrendPoint> points;
  final Color lineColor;
  final Color gridColor;
  final Color labelColor;

  _MoodLinePainter({
    required this.points,
    required this.lineColor,
    required this.gridColor,
    required this.labelColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 24.0;
    const rightPad = 14.0;
    const topPad = 10.0;
    const bottomPad = 24.0;
    final chartW = math.max(10.0, size.width - leftPad - rightPad);
    final chartH = math.max(10.0, size.height - topPad - bottomPad);

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    for (int lvl = 1; lvl <= 5; lvl++) {
      final y = topPad + chartH - ((lvl - 1) / 4.0) * chartH;
      canvas.drawLine(
        Offset(leftPad, y),
        Offset(size.width - rightPad, y),
        gridPaint,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: '$lvl',
          style: TextStyle(fontSize: 10, color: labelColor),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(4, y - tp.height / 2));
    }

    final offsets = <Offset>[];
    for (int i = 0; i < points.length; i++) {
      final x = points.length == 1
          ? leftPad + chartW / 2
          : leftPad + (i / (points.length - 1)) * chartW;
      final clamped = points[i].level.clamp(1, 5);
      final y = topPad + chartH - ((clamped - 1) / 4.0) * chartH;
      offsets.add(Offset(x, y));
    }

    final areaPath = Path()..moveTo(offsets.first.dx, topPad + chartH);
    for (final pt in offsets) {
      areaPath.lineTo(pt.dx, pt.dy);
    }
    areaPath
      ..lineTo(offsets.last.dx, topPad + chartH)
      ..close();

    final areaPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withValues(alpha: 0.24),
          lineColor.withValues(alpha: 0.02),
        ],
      ).createShader(Rect.fromLTWH(leftPad, topPad, chartW, chartH));
    canvas.drawPath(areaPath, areaPaint);

    final linePath = Path()..moveTo(offsets.first.dx, offsets.first.dy);
    for (int i = 1; i < offsets.length; i++) {
      linePath.lineTo(offsets[i].dx, offsets[i].dy);
    }
    canvas.drawPath(
      linePath,
      Paint()
        ..color = lineColor
        ..strokeWidth = 2.6
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    for (int i = 0; i < offsets.length; i++) {
      final pt = offsets[i];
      canvas.drawCircle(pt, 5, Paint()..color = lineColor);
      canvas.drawCircle(pt, 2.5, Paint()..color = Colors.white);

      final d = points[i].date;
      final dateLabel = '${d.day}/${d.month}';
      final tp = TextPainter(
        text: TextSpan(
          text: dateLabel,
          style: TextStyle(fontSize: 10, color: labelColor),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(pt.dx - tp.width / 2, topPad + chartH + 6));
    }
  }

  @override
  bool shouldRepaint(covariant _MoodLinePainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.lineColor != lineColor;
}

/// 6. Vòng tròn thở hộp 4-4-4-4 tự xếp cột trên màn hình hẹp để chống tràn
class BreathingCircleGuide extends StatefulWidget {
  const BreathingCircleGuide({super.key});

  @override
  State<BreathingCircleGuide> createState() => _BreathingCircleGuideState();
}

class _BreathingCircleGuideState extends State<BreathingCircleGuide> {
  static const _phases = [
    ('Hít vào nhẹ nhàng', 118.0),
    ('Giữ hơi nhẹ', 118.0),
    ('Thở ra chậm rãi', 74.0),
    ('Thả lỏng vai', 74.0),
  ];

  Timer? _timer;
  bool _running = false;
  int _phaseIdx = 0;
  int _secLeft = 4;

  void _toggle() {
    if (_running) {
      _timer?.cancel();
      setState(() {
        _running = false;
        _phaseIdx = 0;
        _secLeft = 4;
      });
      return;
    }
    setState(() {
      _running = true;
      _phaseIdx = 0;
      _secLeft = 4;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (_secLeft > 1) {
          _secLeft--;
        } else {
          _phaseIdx = (_phaseIdx + 1) % _phases.length;
          _secLeft = 4;
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final phase = _phases[_phaseIdx];
    final targetSize = _running ? phase.$2 : 88.0;

    final circleWidget = SizedBox(
      width: 124,
      height: 124,
      child: Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeInOut,
          width: targetSize,
          height: targetSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: cs.primary.withValues(alpha: _running ? 0.22 : 0.12),
            border: Border.all(
              color: cs.primary.withValues(alpha: 0.7),
              width: 2.5,
            ),
          ),
          child: Center(
            child: Text(
              _running ? '${_secLeft}s' : '4-4-4-4',
              style: TextStyle(
                fontSize: _running ? 23 : 14.5,
                fontWeight: FontWeight.w800,
                color: cs.primary,
              ),
            ),
          ),
        ),
      ),
    );

    final infoWidget = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Nhịp thở hộp 4-4-4-4',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          _running
              ? phase.$1
              : 'Hạ nhịp tim và thả lỏng căng thẳng trong 1 phút.',
          style: TextStyle(
            fontSize: 13,
            color: _running ? cs.primary : cs.onSurfaceVariant,
            fontWeight: _running ? FontWeight.w700 : FontWeight.w400,
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.tonalIcon(
          onPressed: _toggle,
          icon: Icon(
            _running ? Icons.stop_rounded : Icons.play_arrow_rounded,
            size: 18,
          ),
          label: Text(_running ? 'Dừng nhịp thở' : 'Bắt đầu hít thở'),
        ),
      ],
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, c) {
            if (c.maxWidth < 330) {
              return Column(
                children: [
                  circleWidget,
                  const SizedBox(height: 12),
                  infoWidget,
                ],
              );
            }
            return Row(
              children: [
                circleWidget,
                const SizedBox(width: 16),
                Expanded(child: infoWidget),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// 7. Biểu đồ tròn Donut phân tầng rủi ro cho Phòng QLSV (tự xếp cột nếu hẹp)
class RiskDonutChart extends StatelessWidget {
  final int lowCount;
  final int moderateCount;
  final int highCount;

  const RiskDonutChart({
    super.key,
    required this.lowCount,
    required this.moderateCount,
    required this.highCount,
  });

  @override
  Widget build(BuildContext context) {
    final total = lowCount + moderateCount + highCount;
    final cs = Theme.of(context).colorScheme;
    if (total == 0) return const SizedBox.shrink();

    String pct(int v) => '${((v / total) * 100).round()}%';

    final donut = SizedBox(
      width: 120,
      height: 120,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(120, 120),
            painter: _DonutPainter(
              segments: [
                (lowCount.toDouble(), const Color(0xFF2E9E7D)),
                (moderateCount.toDouble(), const Color(0xFFE09F3E)),
                (highCount.toDouble(), const Color(0xFFD64550)),
              ],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$total',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: cs.onSurface,
                ),
              ),
              Text(
                'lượt sàng lọc',
                style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant),
              ),
            ],
          ),
        ],
      ),
    );

    final legend = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _legendRow(
          const Color(0xFF2E9E7D),
          'Ổn định / Nhẹ',
          '$lowCount (${pct(lowCount)})',
        ),
        const SizedBox(height: 8),
        _legendRow(
          const Color(0xFFE09F3E),
          'Trung bình',
          '$moderateCount (${pct(moderateCount)})',
        ),
        const SizedBox(height: 8),
        _legendRow(
          const Color(0xFFD64550),
          'Cần ưu tiên hỗ trợ',
          '$highCount (${pct(highCount)})',
        ),
      ],
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tỷ lệ phân tầng mức độ (Ẩn danh)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, c) {
                if (c.maxWidth < 310) {
                  return Column(
                    children: [
                      donut,
                      const SizedBox(height: 14),
                      legend,
                    ],
                  );
                }
                return Row(
                  children: [
                    donut,
                    const SizedBox(width: 16),
                    Expanded(child: legend),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _legendRow(Color color, String title, String value) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          value,
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<(double, Color)> segments;
  _DonutPainter({required this.segments});

  @override
  void paint(Canvas canvas, Size size) {
    final total = segments.fold<double>(0, (s, e) => s + e.$1);
    if (total <= 0) return;
    final rect = Rect.fromLTWH(10, 10, size.width - 20, size.height - 20);
    double start = -math.pi / 2;
    for (final seg in segments) {
      if (seg.$1 <= 0) continue;
      final sweep = (seg.$1 / total) * math.pi * 2;
      canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        Paint()
          ..color = seg.$2
          ..style = PaintingStyle.stroke
          ..strokeWidth = 17
          ..strokeCap = StrokeCap.butt,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) => true;
}

/// 8. Biểu đồ cột xu hướng 4 tuần cho Phòng QLSV
class WeeklyTrendMiniChart extends StatelessWidget {
  final List<(String, int)> buckets;
  const WeeklyTrendMiniChart({super.key, required this.buckets});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final maxVal = buckets.fold<int>(1, (m, e) => e.$2 > m ? e.$2 : m);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Xu hướng lượt sàng lọc 4 tuần gần nhất',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 124,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final b in buckets)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              '${b.$2}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: cs.primary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              height: math.max(12.0, (b.$2 / maxVal) * 74.0),
                              decoration: BoxDecoration(
                                color: cs.primary.withValues(alpha: 0.8),
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(9),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              b.$1,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}


/// Hình đại diện linh vật Rù Rì (hiển thị sắc nét trên AppBar, Login, Onboarding & Chat)
class RuriMascotAvatar extends StatelessWidget {
  final double size;
  final double radius;
  final bool isCircle;
  final bool showBorder;

  const RuriMascotAvatar({
    super.key,
    this.size = 40,
    this.radius = 12,
    this.isCircle = false,
    this.showBorder = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderRadius =
        isCircle ? BorderRadius.circular(size / 2) : BorderRadius.circular(radius);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFFBDF7EA),
        borderRadius: borderRadius,
        border: showBorder
            ? Border.all(
                color: isDark
                    ? const Color(0xFF4FD5C1).withValues(alpha: 0.55)
                    : const Color(0xFF9DE6D6),
                width: 2.0,
              )
            : null,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF289D8F).withValues(alpha: isDark ? 0.22 : 0.14),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Image.asset(
          'assets/images/ruri_avatar.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Icon(
            Icons.pets_rounded,
            size: size * 0.56,
            color: const Color(0xFF289D8F),
          ),
        ),
      ),
    );
  }
}
