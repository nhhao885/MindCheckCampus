import 'package:flutter/material.dart';
import '../../shared/models.dart';
import '../theme/app_tokens.dart';

class RuriSticker {
  final String id;
  final String fileName;
  final String label;
  final String category; // fun | emotion | relax | study
  final String promptText;

  const RuriSticker({
    required this.id,
    required this.fileName,
    required this.label,
    required this.category,
    required this.promptText,
  });

  String get assetPath => 'assets/stickers/$fileName';
}

/// Danh mục đầy đủ 20 sticker động chính thức của Rù Rì
class RuriStickerCatalog {
  static const String tokenPrefix = '[ruri_sticker:';

  static const List<RuriSticker> all = [
    RuriSticker(
      id: 'nhay_mat',
      fileName: 'Ru-ri_01_Nhay-mat.gif',
      label: 'Nháy mắt',
      category: 'fun',
      promptText: 'Chào Rù Rì nhé! Hôm nay mình muốn trò chuyện cùng bạn.',
    ),
    RuriSticker(
      id: 'cuoi_khuc_khich',
      fileName: 'Ru-ri_02_Cuoi-khuc-khich.gif',
      label: 'Cười khúc khích',
      category: 'fun',
      promptText: 'Hôm nay tâm trạng mình khá vui và thoải mái nè!',
    ),
    RuriSticker(
      id: 'bat_ngo',
      fileName: 'Ru-ri_03_Bat-ngo.gif',
      label: 'Bất ngờ',
      category: 'fun',
      promptText: 'Ồ, bất ngờ thật đấy! Mình có chuyện muốn kể cho bạn nghe.',
    ),
    RuriSticker(
      id: 'phan_van',
      fileName: 'Ru-ri_04_Phan-van.gif',
      label: 'Phân vân',
      category: 'study',
      promptText: 'Mình đang hơi phân vân chưa biết nên quyết định hay sắp xếp thế nào.',
    ),
    RuriSticker(
      id: 'ngai_ngung',
      fileName: 'Ru-ri_05_Ngai-ngung.gif',
      label: 'Ngại ngùng',
      category: 'emotion',
      promptText: 'Cảm ơn Rù Rì nha, tự nhiên mình thấy hơi ngại một chút.',
    ),
    RuriSticker(
      id: 'mit_uot',
      fileName: 'Ru-ri_06_Mit-uot.gif',
      label: 'Mít ướt',
      category: 'emotion',
      promptText: 'Hôm nay mình thấy buồn và hơi tủi thân, bạn lắng nghe mình nhé.',
    ),
    RuriSticker(
      id: 'phung_phiu',
      fileName: 'Ru-ri_07_Phung-phiu.gif',
      label: 'Phụng phịu',
      category: 'emotion',
      promptText: 'Hôm nay có vài chuyện làm mình hơi bực bội và khó chịu.',
    ),
    RuriSticker(
      id: 'ngu_gat',
      fileName: 'Ru-ri_08_Ngu-gat.gif',
      label: 'Ngủ gật',
      category: 'relax',
      promptText: 'Mình đang thấy rất mệt và buồn ngủ, dạo này ngủ chưa đủ giấc.',
    ),
    RuriSticker(
      id: 'nham_nhi_tra',
      fileName: 'Ru-ri_09_Nham-nhi-tra.gif',
      label: 'Nhâm nhi trà',
      category: 'relax',
      promptText: 'Mình muốn nghỉ ngơi thư giãn một chút cho đầu óc dịu lại.',
    ),
    RuriSticker(
      id: 'an_banh',
      fileName: 'Ru-ri_10_An-banh.gif',
      label: 'Ăn bánh',
      category: 'relax',
      promptText: 'Mình vừa tự thưởng cho bản thân một chút đồ ngon sau giờ học!',
    ),
    RuriSticker(
      id: 'choi_cuon_len',
      fileName: 'Ru-ri_11_Choi-cuon-len.gif',
      label: 'Chơi cuộn len',
      category: 'fun',
      promptText: 'Đang rảnh một xíu, mình muốn tán gẫu giải trí với Rù Rì nè.',
    ),
    RuriSticker(
      id: 'tron_trong_hop',
      fileName: 'Ru-ri_12_Tron-trong-hop.gif',
      label: 'Trốn trong hộp',
      category: 'emotion',
      promptText: 'Mình đang thấy lo lắng và hơi quá tải, chỉ muốn thu mình lại một chút.',
    ),
    RuriSticker(
      id: 'duoi_buom',
      fileName: 'Ru-ri_13_Duoi-buom.gif',
      label: 'Đuổi bướm',
      category: 'fun',
      promptText: 'Hôm nay mình cảm thấy rất tích cực và tràn đầy năng lượng!',
    ),
    RuriSticker(
      id: 'tuoi_cay',
      fileName: 'Ru-ri_14_Tuoi-cay.gif',
      label: 'Tưới cây',
      category: 'relax',
      promptText: 'Mình đang cố gắng chăm sóc bản thân và duy trì thói quen tốt mỗi ngày.',
    ),
    RuriSticker(
      id: 'che_o',
      fileName: 'Ru-ri_15_Che-o.gif',
      label: 'Che ô',
      category: 'emotion',
      promptText: 'Mình cần một chút sự an ủi và đồng hành nhẹ nhàng lúc này.',
    ),
    RuriSticker(
      id: 'kinh_lup',
      fileName: 'Ru-ri_16_Kinh-lup.gif',
      label: 'Kính lúp',
      category: 'study',
      promptText: 'Mình muốn tìm hiểu rõ hơn cảm xúc và nguyên nhân căng thẳng của bản thân.',
    ),
    RuriSticker(
      id: 'nay_y_tuong',
      fileName: 'Ru-ri_17_Nay-y-tuong.gif',
      label: 'Nảy ý tưởng',
      category: 'study',
      promptText: 'Mình vừa nghĩ ra ý tưởng mới cho bài học và lịch trình tuần này!',
    ),
    RuriSticker(
      id: 'lai_ten_lua',
      fileName: 'Ru-ri_18_Lai-ten-lua.gif',
      label: 'Lái tên lửa',
      category: 'study',
      promptText: 'Sẵn sàng bứt phá deadline và hoàn thành mục tiêu hôm nay thôi!',
    ),
    RuriSticker(
      id: 'chup_anh',
      fileName: 'Ru-ri_19_Chup-anh.gif',
      label: 'Chụp ảnh',
      category: 'fun',
      promptText: 'Mình muốn lưu lại một khoảnh khắc đáng nhớ hôm nay.',
    ),
    RuriSticker(
      id: 'kinh_ram',
      fileName: 'Ru-ri_20_Kinh-ram.gif',
      label: 'Kính râm',
      category: 'fun',
      promptText: 'Mọi chuyện rồi sẽ ổn thôi, mình cảm thấy tự tin hơn nhiều rồi!',
    ),
  ];

  static final Map<String, RuriSticker> _byIdMap = {
    for (final s in all) s.id: s,
  };

  static RuriSticker? byId(String? id) {
    if (id == null || id.isEmpty) return null;
    return _byIdMap[id];
  }

  static RuriSticker get defaultWelcome => _byIdMap['nhay_mat']!;

  static String encodeStickerMessage(RuriSticker sticker) =>
      '$tokenPrefix${sticker.id}] ${sticker.label}';

  static RuriSticker? extractStickerFromText(String text) {
    final trimmed = text.trim();
    if (!trimmed.startsWith(tokenPrefix)) return null;
    final closeIdx = trimmed.indexOf(']');
    if (closeIdx <= tokenPrefix.length) return null;
    final id = trimmed.substring(tokenPrefix.length, closeIdx).trim();
    return byId(id);
  }

  static String stripStickerToken(String text) {
    final trimmed = text.trim();
    if (!trimmed.startsWith(tokenPrefix)) return text;
    final closeIdx = trimmed.indexOf(']');
    if (closeIdx <= tokenPrefix.length) return text;
    return trimmed.substring(closeIdx + 1).trim();
  }

  static RuriSticker forMoodLevel(int moodLevel) {
    return switch (moodLevel.clamp(1, 5)) {
      5 => _byIdMap['duoi_buom']!,
      4 => _byIdMap['cuoi_khuc_khich']!,
      3 => _byIdMap['ngu_gat']!,
      2 => _byIdMap['tron_trong_hop']!,
      _ => _byIdMap['mit_uot']!,
    };
  }

  /// Tự động chọn sticker phản hồi phù hợp ngữ cảnh cho tin nhắn của Rù Rì AI
  static RuriSticker pickForAssistantMessage(ChatMessageModel msg) {
    final explicit = byId(msg.stickerId) ?? extractStickerFromText(msg.text);
    if (explicit != null) return explicit;

    if (msg.messageId == 'msg_welcome') return _byIdMap['nhay_mat']!;
    if (msg.crisisTriggered || msg.suggestedAction == 'open_safety_support') {
      return _byIdMap['che_o']!;
    }
    if (msg.scheduleProposals.isNotEmpty) return _byIdMap['nay_y_tuong']!;
    if (msg.memoryProposal != null) return _byIdMap['chup_anh']!;
    if (msg.suggestedAction == 'suggest_screening') return _byIdMap['kinh_lup']!;
    if (msg.suggestedAction == 'suggest_counselor') return _byIdMap['che_o']!;

    final lower = msg.text.toLowerCase();
    if (lower.contains('ngủ') || lower.contains('khuya') || lower.contains('mất ngủ')) {
      return _byIdMap['ngu_gat']!;
    }
    if (lower.contains('hít thở') ||
        lower.contains('4-4-4-4') ||
        lower.contains('grounding') ||
        lower.contains('thư giãn') ||
        lower.contains('nghỉ ngơi')) {
      return _byIdMap['nham_nhi_tra']!;
    }
    if (lower.contains('thi') ||
        lower.contains('deadline') ||
        lower.contains('đồ án') ||
        lower.contains('kế hoạch') ||
        lower.contains('lịch')) {
      return _byIdMap['lai_ten_lua']!;
    }
    if (lower.contains('buồn') ||
        lower.contains('áp lực') ||
        lower.contains('kiệt sức') ||
        lower.contains('mệt mỏi') ||
        lower.contains('lo âu') ||
        lower.contains('lo lắng')) {
      return _byIdMap['che_o']!;
    }
    if (lower.contains('tuyệt vời') ||
        lower.contains('tích cực') ||
        lower.contains('chúc mừng') ||
        lower.contains('cố lên') ||
        lower.contains('tự tin')) {
      return _byIdMap['kinh_ram']!;
    }
    if (lower.contains('ăn') || lower.contains('bánh') || lower.contains('uống')) {
      return _byIdMap['an_banh']!;
    }
    if (lower.contains('tự chăm sóc') || lower.contains('thói quen')) {
      return _byIdMap['tuoi_cay']!;
    }
    return _byIdMap['cuoi_khuc_khich']!;
  }
}

/// Hiển thị Sticker động Rù Rì tối ưu RAM (`cacheWidth`) và an toàn cho `flutter test` (`pumpAndSettle`)
class RuriStickerView extends StatelessWidget {
  final RuriSticker sticker;
  final double size;
  final double radius;
  final bool showBorder;

  const RuriStickerView({
    super.key,
    required this.sticker,
    this.size = 84,
    this.radius = 18,
    this.showBorder = false,
  });

  factory RuriStickerView.byId(
    String id, {
    Key? key,
    double size = 84,
    double radius = 18,
    bool showBorder = false,
  }) {
    return RuriStickerView(
      key: key,
      sticker: RuriStickerCatalog.byId(id) ?? RuriStickerCatalog.defaultWelcome,
      size: size,
      radius: radius,
      showBorder: showBorder,
    );
  }

  static bool get _isInWidgetTest {
    try {
      return WidgetsBinding.instance.runtimeType
          .toString()
          .contains('TestWidgetsFlutterBinding');
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final decodePx = (size * 2).round().clamp(96, 384);
    final br = BorderRadius.circular(radius);

    return Semantics(
      label: 'Sticker Rù Rì: ${sticker.label}',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: br,
          border: showBorder
              ? Border.all(
                  color: AppColors.healingBorder.withValues(alpha: 0.9),
                  width: 1.2,
                )
              : null,
        ),
        child: ClipRRect(
          borderRadius: br,
          child: _isInWidgetTest
              ? Image.asset(
                  'assets/images/ruri_avatar.png',
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.pets_rounded,
                    color: AppColors.healingTeal,
                  ),
                )
              : Image.asset(
                  sticker.assetPath,
                  width: size,
                  height: size,
                  cacheWidth: decodePx,
                  gaplessPlayback: true,
                  filterQuality: FilterQuality.medium,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Image.asset(
                    'assets/images/ruri_avatar.png',
                    width: size,
                    height: size,
                    fit: BoxFit.cover,
                  ),
                ),
        ),
      ),
    );
  }
}

/// Bảng chọn 20 Sticker động Rù Rì trong khung Chat (Responsive 360px -> Desktop, Sáng/Tối)
Future<void> showRuriStickerPickerSheet(
  BuildContext context, {
  required ValueChanged<RuriSticker> onSelectSticker,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _RuriStickerPickerSheet(
      onSelect: (sticker) {
        Navigator.pop(ctx);
        onSelectSticker(sticker);
      },
    ),
  );
}

class _RuriStickerPickerSheet extends StatefulWidget {
  final ValueChanged<RuriSticker> onSelect;
  const _RuriStickerPickerSheet({required this.onSelect});

  @override
  State<_RuriStickerPickerSheet> createState() => _RuriStickerPickerSheetState();
}

class _RuriStickerPickerSheetState extends State<_RuriStickerPickerSheet> {
  String _selectedCat = 'all';

  static const _categories = [
    ('all', 'Tất cả (20)'),
    ('fun', 'Vui vẻ'),
    ('emotion', 'Cảm xúc'),
    ('relax', 'Thư giãn'),
    ('study', 'Học tập'),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final filtered = _selectedCat == 'all'
        ? RuriStickerCatalog.all
        : RuriStickerCatalog.all
            .where((s) => s.category == _selectedCat)
            .toList();

    return Center(
      heightFactor: 1.0,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580, maxHeight: 540),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: cs.outlineVariant,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Row(
                children: [
                  const Icon(
                    Icons.auto_awesome_rounded,
                    color: AppColors.healingTeal,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Bộ Sticker động Rù Rì (20 biểu cảm)',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: cs.onSurface,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _categories.map((cat) {
                    final active = _selectedCat == cat.$1;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(
                          cat.$2,
                          style: const TextStyle(fontSize: 12),
                        ),
                        selected: active,
                        onSelected: (_) => setState(() => _selectedCat = cat.$1),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, c) {
                    final cols = c.maxWidth < 390 ? 3 : 4;
                    return GridView.builder(
                      itemCount: filtered.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: cols,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 0.86,
                      ),
                      itemBuilder: (context, idx) {
                        final st = filtered[idx];
                        return InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => widget.onSelect(st),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: cs.surfaceContainerHighest
                                  .withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: cs.outlineVariant.withValues(alpha: 0.45),
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Center(
                                    child: RuriStickerView(
                                      sticker: st,
                                      size: 74,
                                      radius: 14,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  st.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: cs.onSurface,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
