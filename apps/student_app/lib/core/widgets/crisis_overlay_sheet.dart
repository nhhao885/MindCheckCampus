import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_models/models.dart';
import '../../shared/local_preferences.dart';
import '../theme/app_tokens.dart';

Future<void> showCrisisSupportOverlaySheet({
  required BuildContext context,
  required CrisisAlertModel alert,
  required List<SafetyHotlineModel> hotlines,
  required VoidCallback onOpenFullSafetyScreen,
  required VoidCallback onBookPriorityCounseling,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (sheetCtx) {
      return CrisisSupportOverlaySheet(
        alert: alert,
        hotlines: hotlines,
        onOpenFullSafetyScreen: () {
          Navigator.pop(sheetCtx);
          onOpenFullSafetyScreen();
        },
        onBookPriorityCounseling: () {
          Navigator.pop(sheetCtx);
          onBookPriorityCounseling();
        },
      );
    },
  );
}

class CrisisSupportOverlaySheet extends StatefulWidget {
  final CrisisAlertModel alert;
  final List<SafetyHotlineModel> hotlines;
  final VoidCallback onOpenFullSafetyScreen;
  final VoidCallback onBookPriorityCounseling;

  const CrisisSupportOverlaySheet({
    super.key,
    required this.alert,
    required this.hotlines,
    required this.onOpenFullSafetyScreen,
    required this.onBookPriorityCounseling,
  });

  @override
  State<CrisisSupportOverlaySheet> createState() =>
      _CrisisSupportOverlaySheetState();
}

class _CrisisSupportOverlaySheetState extends State<CrisisSupportOverlaySheet> {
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
                          'Mã ca: ${widget.alert.caseCode} • ${widget.alert.shareMode.displayLabel}',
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
                      ? 'Theo chế độ Định danh khẩn cấp bạn đã chọn, phiếu cảnh báo (${widget.alert.caseCode}) kèm liên hệ đã được gửi đến Chuyên viên tâm lý trực ca.'
                      : 'Theo chế độ Ẩn danh có mã ca bạn đã chọn, phiếu cảnh báo (${widget.alert.caseCode}) đã được gửi ẩn danh (không lộ danh tính) đến Chuyên viên tâm lý trực ca.',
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
                            'Hít thở chậm vài nhịp để ổn định nhịp tim ngay lúc này.',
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
                      label: const Text('Danh bạ khẩn cấp'),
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