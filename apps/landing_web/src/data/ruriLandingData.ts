export interface RuriStickerItem {
  id: string;
  fileName: string;
  label: string;
  category: 'fun' | 'emotion' | 'relax' | 'study';
  promptText: string;
  ruriReply: string;
}

export interface QuickWorryDemo {
  id: string;
  chipLabel: string;
  tiltClass: string;
  bgClass: string;
  userText: string;
  stickerFile: string;
  stickerLabel: string;
  ruriReply: string;
  cbtHint: string;
  memoryProposal: string;
}

export interface StackedFeatureItem {
  id: string;
  badge: string;
  title: string;
  subtitle: string;
  bullets: string[];
  bgClass: string;
  tilt: string;
  stickerFile: string;
  stickerCaption: string;
  mockupType: 'chat' | 'breathing' | 'screening' | 'calendar' | 'counselor';
}

export interface FaqItem {
  q: string;
  a: string;
  pillColor: string;
  tilt: string;
}

const DEFAULT_STUDENT_APP_URL = 'https://mindcheckcampus-studentapp.vercel.app';
const DEFAULT_API_BASE_URL = 'https://mindcheck-campus-api.onrender.com';
const DEFAULT_RELEASES_PAGE_URL =
  'https://github.com/nhhao885/MindCheckCampus/releases/latest';
const DEFAULT_ANDROID_APK_URL =
  'https://github.com/nhhao885/MindCheckCampus/releases/latest/download/MindCheckCampus-Android.apk';
const DEFAULT_WINDOWS_ZIP_URL =
  'https://github.com/nhhao885/MindCheckCampus/releases/latest/download/MindCheckCampus-Windows-x64.zip';

function normalizeExternalUrl(raw: string | undefined, fallback: string): string {
  const trimmed = (raw || '').trim();
  if (!trimmed) return fallback;
  if (trimmed.startsWith('/')) return trimmed.replace(/\/+$/, '') || '/';
  if (/^https?:\/\//i.test(trimmed)) return trimmed.replace(/\/+$/, '');
  return `https://${trimmed.replace(/^\/+/, '').replace(/\/+$/, '')}`;
}

const _rawStudentUrl = normalizeExternalUrl(
  import.meta.env.VITE_STUDENT_APP_URL,
  DEFAULT_STUDENT_APP_URL,
);

const _rawSchoolPortalUrl = (import.meta.env.VITE_SCHOOL_PORTAL_URL || '').trim()
  ? normalizeExternalUrl(import.meta.env.VITE_SCHOOL_PORTAL_URL, `${_rawStudentUrl}/#/portal`)
  : `${_rawStudentUrl}/#/portal`;

export const APP_LINKS = {
  studentWebUrl: _rawStudentUrl,
  schoolPortalUrl: _rawSchoolPortalUrl,
  releasesPageUrl: normalizeExternalUrl(
    import.meta.env.VITE_APP_DOWNLOAD_URL,
    DEFAULT_RELEASES_PAGE_URL,
  ),
  androidApkUrl: normalizeExternalUrl(
    import.meta.env.VITE_ANDROID_APK_URL,
    DEFAULT_ANDROID_APK_URL,
  ),
  windowsZipUrl: normalizeExternalUrl(
    import.meta.env.VITE_WINDOWS_ZIP_URL,
    DEFAULT_WINDOWS_ZIP_URL,
  ),
  apiBaseUrl: normalizeExternalUrl(
    import.meta.env.VITE_API_BASE_URL,
    DEFAULT_API_BASE_URL,
  ).replace(/\/v1$/, ''),
};

/**
 * Trọn bộ 20 Sticker động chính thức của mèo Rù Rì (đồng bộ 1:1 từ ruri_stickers.dart)
 */
export const RURI_STICKERS: RuriStickerItem[] = [
  {
    id: 'nhay_mat',
    fileName: 'Ru-ri_01_Nhay-mat.gif',
    label: 'Nháy mắt',
    category: 'fun',
    promptText: 'Chào Rù Rì nhé! Hôm nay mình muốn trò chuyện cùng bạn.',
    ruriReply: 'Chào bạn nha! Ghế đệm ấm sẵn rồi, hôm nay của bạn trôi qua thế nào kể Rù Rì nghe với nè!',
  },
  {
    id: 'cuoi_khuc_khich',
    fileName: 'Ru-ri_02_Cuoi-khuc-khich.gif',
    label: 'Cười khúc khích',
    category: 'fun',
    promptText: 'Hôm nay tâm trạng mình khá vui và thoải mái nè!',
    ruriReply: 'Yay, nghe ké năng lượng vui vẻ của bạn làm tai Rù Rì cũng rung rinh luôn đó!',
  },
  {
    id: 'bat_ngo',
    fileName: 'Ru-ri_03_Bat-ngo.gif',
    label: 'Bất ngờ',
    category: 'fun',
    promptText: 'Ồ, bất ngờ thật đấy! Mình có chuyện muốn kể cho bạn nghe.',
    ruriReply: 'Ôi chuyện gì thế?! Rù Rì vểnh tai nghe chăm chú 100% đây nè!',
  },
  {
    id: 'phan_van',
    fileName: 'Ru-ri_04_Phan-van.gif',
    label: 'Phân vân',
    category: 'study',
    promptText: 'Mình đang hơi phân vân chưa biết nên quyết định hay sắp xếp thế nào.',
    ruriReply: 'Không sao đâu, khi nhiều ngã rẽ quá mình cứ viết từng ý nhỏ ra giấy cùng Rù Rì nha.',
  },
  {
    id: 'ngai_ngung',
    fileName: 'Ru-ri_05_Ngai-ngung.gif',
    label: 'Ngại ngùng',
    category: 'emotion',
    promptText: 'Cảm ơn Rù Rì nha, tự nhiên mình thấy hơi ngại một chút.',
    ruriReply: 'Ở góc nhỏ ẩn danh này không ai phán xét đâu, bạn cứ thoải mái là chính mình nha!',
  },
  {
    id: 'mit_uot',
    fileName: 'Ru-ri_06_Mit-uot.gif',
    label: 'Mít ướt',
    category: 'emotion',
    promptText: 'Hôm nay mình thấy buồn và hơi tủi thân, bạn lắng nghe mình nhé.',
    ruriReply: 'Lại đây Rù Rì ngồi cạnh nè. Hôm nay mệt rồi, buồn một chút cũng không sao cả đâu.',
  },
  {
    id: 'phung_phiu',
    fileName: 'Ru-ri_07_Phung-phiu.gif',
    label: 'Phụng phịu',
    category: 'emotion',
    promptText: 'Hôm nay có vài chuyện làm mình hơi bực bội và khó chịu.',
    ruriReply: 'Xì hơi cục tức ra đây cho nhẹ bụng nè! Chuyện gì làm bạn bực thế?',
  },
  {
    id: 'ngu_gat',
    fileName: 'Ru-ri_08_Ngu-gat.gif',
    label: 'Ngủ gật',
    category: 'relax',
    promptText: 'Mình đang thấy rất mệt và buồn ngủ, dạo này ngủ chưa đủ giấc.',
    ruriReply: 'Mắt díu lại rồi kìa... Tối nay mình bật giờ yên tĩnh 22:00 rồi đi ngủ sớm một bữa nha.',
  },
  {
    id: 'nham_nhi_tra',
    fileName: 'Ru-ri_09_Nham-nhi-tra.gif',
    label: 'Nhâm nhi trà',
    category: 'relax',
    promptText: 'Mình muốn nghỉ ngơi thư giãn một chút cho đầu óc dịu lại.',
    ruriReply: 'Uống một ngụm nước ấm rồi thở nhịp vuông 4-4-4-4 với Rù Rì cho vai mềm ra nha.',
  },
  {
    id: 'an_banh',
    fileName: 'Ru-ri_10_An-banh.gif',
    label: 'Ăn bánh',
    category: 'relax',
    promptText: 'Mình vừa tự thưởng cho bản thân một chút đồ ngon sau giờ học!',
    ruriReply: 'Quá xứng đáng luôn! Học vất vả xong nhớ nạp năng lượng đầy đủ nha!',
  },
  {
    id: 'choi_cuon_len',
    fileName: 'Ru-ri_11_Choi-cuon-len.gif',
    label: 'Chơi cuộn len',
    category: 'fun',
    promptText: 'Đang rảnh một xíu, mình muốn tán gẫu giải trí với Rù Rì nè.',
    ruriReply: 'Tới luôn! Cuộn rối trong đầu cũng gỡ từ từ như gỡ cuộn len vậy đó!',
  },
  {
    id: 'tron_trong_hop',
    fileName: 'Ru-ri_12_Tron-trong-hop.gif',
    label: 'Trốn trong hộp',
    category: 'emotion',
    promptText: 'Mình đang thấy lo lắng và hơi quá tải, chỉ muốn thu mình lại một chút.',
    ruriReply: 'Chui vô chiếc hộp an toàn nghỉ một lát cũng tốt mà. Khi nào sẵn sàng mình bước ra từng bước nhỏ thôi.',
  },
  {
    id: 'duoi_buom',
    fileName: 'Ru-ri_13_Duoi-buom.gif',
    label: 'Đuổi bướm',
    category: 'fun',
    promptText: 'Hôm nay mình cảm thấy rất tích cực và tràn đầy năng lượng!',
    ruriReply: 'Nhớ lưu khoảnh khắc tươi rói này vào Nhật ký cảm xúc để cuối tuần nhìn lại nha!',
  },
  {
    id: 'tuoi_cay',
    fileName: 'Ru-ri_14_Tuoi-cay.gif',
    label: 'Tưới cây',
    category: 'relax',
    promptText: 'Mình đang cố gắng chăm sóc bản thân và duy trì thói quen tốt mỗi ngày.',
    ruriReply: 'Mỗi ngày tưới một chút dịu dàng, tâm trí mình cũng xanh mát lên từng ngày đó!',
  },
  {
    id: 'che_o',
    fileName: 'Ru-ri_15_Che-o.gif',
    label: 'Che ô',
    category: 'emotion',
    promptText: 'Mình cần một chút sự an ủi và đồng hành nhẹ nhàng lúc này.',
    ruriReply: 'Ngoài kia có mưa rào áp lực thì Rù Rì cầm ô đứng đợi bạn ở đây, không vội gì hết nha.',
  },
  {
    id: 'kinh_lup',
    fileName: 'Ru-ri_16_Kinh-lup.gif',
    label: 'Kính lúp',
    category: 'study',
    promptText: 'Mình muốn tìm hiểu rõ hơn cảm xúc và nguyên nhân căng thẳng của bản thân.',
    ruriReply: 'Mình có thể thử bài tập CBT 3 bước hoặc bảng hỏi tự nguyện GAD-7 / PHQ-9 để lắng nghe bản thân rõ hơn nè.',
  },
  {
    id: 'nay_y_tuong',
    fileName: 'Ru-ri_17_Nay-y-tuong.gif',
    label: 'Nảy ý tưởng',
    category: 'study',
    promptText: 'Mình vừa nghĩ ra ý tưởng mới cho bài học và lịch trình tuần này!',
    ruriReply: 'Bắt lấy liền! Để Rù Rì giúp bạn gắn khung giờ vào Google Calendar kẻo trôi mất nha!',
  },
  {
    id: 'lai_ten_lua',
    fileName: 'Ru-ri_18_Lai-ten-lua.gif',
    label: 'Lái tên lửa',
    category: 'study',
    promptText: 'Sẵn sàng bứt phá deadline và hoàn thành mục tiêu hôm nay thôi!',
    ruriReply: 'Chia deadline to thành 3 chặng 25 phút nhỏ xíu là bay vèo qua liền! Cố lên bạn ơi!',
  },
  {
    id: 'chup_anh',
    fileName: 'Ru-ri_19_Chup-anh.gif',
    label: 'Chụp ảnh',
    category: 'fun',
    promptText: 'Mình muốn lưu lại một khoảnh khắc đáng nhớ hôm nay.',
    ruriReply: 'Tách! Rù Rì chỉ lưu vào Trí nhớ AI khi nào bạn bấm nút "Cho phép lưu" thôi đó nha!',
  },
  {
    id: 'kinh_ram',
    fileName: 'Ru-ri_20_Kinh-ram.gif',
    label: 'Kính râm',
    category: 'fun',
    promptText: 'Mọi chuyện rồi sẽ ổn thôi, mình cảm thấy tự tin hơn nhiều rồi!',
    ruriReply: 'Đỉnh chóp! Chậm rãi mà vững vàng, Rù Rì tự hào về bạn lắm luôn!',
  },
];

export const QUICK_WORRY_DEMOS: QuickWorryDemo[] = [
  {
    id: 'exam',
    chipLabel: '📚 Sắp thi cuối kỳ lo quá',
    tiltClass: 'sm:-rotate-2',
    bgClass: 'bg-ruri-butter',
    userText: 'Tuần sau thi 3 môn liền, mình cứ sợ học không kịp rồi trượt mất...',
    stickerFile: 'Ru-ri_15_Che-o.gif',
    stickerLabel: 'Rù Rì Che ô',
    ruriReply:
      'Nghe 3 môn dồn một tuần thì ai cũng thấy ngợp thiệt đó. Mình khoan nghĩ tới chuyện trượt nha — tối nay bạn với Rù Rì chỉ chọn đúng 1 chương gọn nhất để mở đầu 25 phút thôi, chịu hông?',
    cbtHint: 'Góc nhìn CBT: Tách "dự đoán bi quan" khỏi bước hành động nhỏ trước mắt',
    memoryProposal: 'Tuần sau có kỳ thi cuối kỳ 3 môn liên tiếp (cần nhắc nghỉ giải lao)',
  },
  {
    id: 'sleep',
    chipLabel: '🌙 Trằn trọc 2h sáng chưa ngủ',
    tiltClass: 'sm:rotate-1',
    bgClass: 'bg-ruri-sky',
    userText: 'Cứ đặt lưng xuống là đầu mình lại chạy đủ thứ chuyện trên lớp, 2h sáng vẫn tỉnh queo.',
    stickerFile: 'Ru-ri_08_Ngu-gat.gif',
    stickerLabel: 'Rù Rì Ngủ gật',
    ruriReply:
      'Đầu óc làm việc cả ngày chưa kịp phanh lại đó mà. Bạn đặt điện thoại xa một xíu rồi thử 4 nhịp thở vuông 4-4-4-4 chậm rãi với Rù Rì cho nhịp tim dịu xuống nha.',
    cbtHint: 'Kỹ năng tự hỗ trợ: Thở hộp 4-4-4-4 & vệ sinh giấc ngủ ban đêm',
    memoryProposal: 'Hay khó ngủ khuya do suy nghĩ nhiều sau giờ học',
  },
  {
    id: 'overload',
    chipLabel: '📦 Quá tải đồ án & việc làm thêm',
    tiltClass: 'sm:-rotate-1',
    bgClass: 'bg-ruri-pink',
    userText: 'Vừa chạy đồ án nhóm vừa đi làm thêm, mình thấy kiệt sức chỉ muốn chui vào góc trốn thôi.',
    stickerFile: 'Ru-ri_12_Tron-trong-hop.gif',
    stickerLabel: 'Rù Rì Trốn trong hộp',
    ruriReply:
      'Ôm hai việc nặng cùng lúc bảo sao vai bạn mỏi nhừ. Nghỉ trong "chiếc hộp ấm" 15 phút không làm bạn tệ đi đâu — uống miếng nước ấm rồi mình gỡ từng đầu việc ưu tiên nhé.',
    cbtHint: 'Tự trắc ẩn & Grounding 5-4-3-2-1 khi căng thẳng chồng chéo',
    memoryProposal: 'Đang song song làm đồ án nhóm và đi làm thêm',
  },
  {
    id: 'calm',
    chipLabel: '🍵 Muốn ghé ngồi thở một nhịp',
    tiltClass: 'sm:rotate-2',
    bgClass: 'bg-ruri-mint',
    userText: 'Hôm nay không có biến gì lớn, mình chỉ muốn ghé góc nhỏ check-in cảm xúc một xíu thôi.',
    stickerFile: 'Ru-ri_09_Nham-nhi-tra.gif',
    stickerLabel: 'Rù Rì Nhâm nhi trà',
    ruriReply:
      'Ghé lúc bình yên lại càng quý luôn! Rù Rì pha trà ấm đợi sẵn nè — nhớ thả một biểu tượng cảm xúc vào sổ hôm nay để cuối tuần xem lại hành trình của mình nha!',
    cbtHint: 'Duy trì thói quen Check-in cảm xúc hằng ngày (>= 3 lần/tuần)',
    memoryProposal: 'Thích dành vài phút cuối ngày để check-in thư giãn',
  },
];

export const STACKED_FEATURES: StackedFeatureItem[] = [
  {
    id: 'chat-cbt',
    badge: '01 · Tâm sự ẩn danh & Trí nhớ có xin phép',
    title: 'Bạn trải lòng tự nhiên, Rù Rì lắng nghe mà không phán xét',
    subtitle:
      'Mở ứng dụng là trò chuyện ẩn danh ngay (không bắt nhập tên thật, email hay MSSV). Rù Rì trò chuyện theo định hướng Nhận thức – Hành vi (CBT), cho phép bạn tự chọn cách xưng hô "bạn – mình" hoặc "em – mình".',
    bullets: [
      'Không chẩn đoán bệnh lý, không tự ý chấm điểm tâm lý từ tin nhắn của bạn',
      'Thẻ "Đề xuất lưu Trí nhớ AI" luôn hỏi ý kiến — chỉ lưu khi bạn bấm Cho phép',
      'Tích hợp trọn bộ 20 sticker biểu cảm động của mèo Rù Rì ngay trong khung chat',
    ],
    bgClass: 'bg-ruri-mint',
    tilt: 'sm:-rotate-[0.8deg]',
    stickerFile: 'Ru-ri_19_Chup-anh.gif',
    stickerCaption: 'Chỉ nhớ điều bạn gật đầu cho phép!',
    mockupType: 'chat',
  },
  {
    id: 'mood-breathing',
    badge: '02 · Nhật ký cảm xúc & Bài tập tự hỗ trợ',
    title: 'Đầu óc căng như dây đàn? Dừng 2 phút thở cùng Rù Rì nha',
    subtitle:
      'Ghi lại 5 sắc thái cảm xúc mỗi ngày kèm ghi chú nhỏ. Khi lo âu ập tới trước giờ thuyết trình hay lúc khuya muộn, mở ngay 3 bài tập tương tác trực quan để kéo tâm trí về thực tại.',
    bullets: [
      'Đồng hồ Thở hộp 4-4-4-4 (Hít vào 4s – Giữ 4s – Thở ra 4s – Nghỉ 4s) trực quan',
      'Thực hành CBT 3 bước gỡ suy nghĩ tự động & bài tập 5 giác quan Grounding 5-4-3-2-1',
      'Tổng kết trung bình tuần khách quan khi bạn có từ 3 lần check-in trở lên',
    ],
    bgClass: 'bg-ruri-pink',
    tilt: 'sm:rotate-[0.9deg]',
    stickerFile: 'Ru-ri_14_Tuoi-cay.gif',
    stickerCaption: 'Tưới mát tâm trí từng nhịp thở nhỏ',
    mockupType: 'breathing',
  },
  {
    id: 'screening',
    badge: '03 · Sàng lọc tự nguyện chuẩn quốc tế',
    title: 'Lắng nghe tín hiệu bên trong một cách khoa học và tôn trọng',
    subtitle:
      'Ba bảng hỏi chuẩn hóa quốc tế giúp bạn tự nhìn lại sức khỏe tinh thần trong 2 tuần qua — hoàn toàn tự nguyện, có giải thích miễn trừ y khoa rõ ràng trước khi bắt đầu.',
    bullets: [
      'Đầy đủ GAD-7 (7 câu lo âu), PHQ-9 (9 câu khí sắc) và DASS-21 (21 câu 3 chiều)',
      'Đổi linh hoạt chế độ "Từng câu tập trung" hoặc "Xem tất cả"; thoát giữa chừng không chấm điểm dở dang',
      'Tự động hiển thị thẻ Hỗ trợ an toàn 2 lớp khi phát hiện dấu hiệu nguy cơ cao',
    ],
    bgClass: 'bg-ruri-butter',
    tilt: 'sm:-rotate-[0.7deg]',
    stickerFile: 'Ru-ri_16_Kinh-lup.gif',
    stickerCaption: 'Tham khảo khoa học, không dán nhãn bệnh lý',
    mockupType: 'screening',
  },
  {
    id: 'calendar',
    badge: '04 · Lịch học, Lịch thi & Google Calendar',
    title: 'Việc trường lớp xếp gọn gàng, bớt hẳn nỗi lo quên lịch',
    subtitle:
      'Khi bạn kể về kỳ thi hay buổi học nhóm sắp tới, Rù Rì gợi ý tạo lịch gọn đẹp theo từng nhóm Học tập, Thi cử, Công việc hoặc Tự chăm sóc và đồng bộ sang Google Calendar.',
    bullets: [
      'Đề xuất khung giờ thông minh ngay từ cuộc trò chuyện để bạn duyệt trước khi thêm',
      'Hỗ trợ đồng bộ Google Calendar và nhắc giờ nghỉ ngơi cân bằng giữa mùa thi',
      'Chế độ khung giờ yên tĩnh ban đêm (22:00 – 07:00) & ẩn nội dung nhạy cảm trên màn hình khóa',
    ],
    bgClass: 'bg-ruri-sky',
    tilt: 'sm:rotate-[0.8deg]',
    stickerFile: 'Ru-ri_17_Nay-y-tuong.gif',
    stickerCaption: 'Lịch rõ ràng là đầu nhẹ đi một nửa!',
    mockupType: 'calendar',
  },
  {
    id: 'counselor',
    badge: '05 · Đặt lịch Tư vấn Học đường & SOS 24/7',
    title: 'Khi cần một người thầy cô lắng nghe thật sự, kết nối thật êm',
    subtitle:
      'Xem trực tiếp khung giờ trống của chuyên gia tư vấn tâm lý tại trường, chọn gặp trực tiếp tại phòng tư vấn hoặc trực tuyến qua Google Meet với sự riêng tư tuyệt đối.',
    bullets: [
      'Lịch sử chat AI và điểm sàng lọc của bạn TUYỆT ĐỐI không tự động đính kèm vào phiếu hẹn',
      'Theo dõi tiến trình 3 bước minh bạch (Đã gửi → Đã xác nhận → Hoàn tất) và chủ động hủy lịch dễ dàng',
      'Nút Hỗ trợ khẩn cấp SOS (115 / 111) hoạt động 24/7 ngay góc màn hình mà không cần đăng nhập',
    ],
    bgClass: 'bg-ruri-peach',
    tilt: 'sm:-rotate-[0.6deg]',
    stickerFile: 'Ru-ri_15_Che-o.gif',
    stickerCaption: 'An toàn 2 lớp luôn ở ngay cạnh bạn',
    mockupType: 'counselor',
  },
];

export const FAQ_ITEMS: FaqItem[] = [
  {
    q: 'Mình vào tâm sự thì nhà trường hay thầy cô có đọc được tin nhắn của mình không?',
    a: 'Tuyệt đối không nha! Hệ thống tách rời hoàn toàn vùng định danh (Identity Vault) và vùng dữ liệu lâm sàng ẩn danh (Anon_Clinical). Ngay cả Tư vấn viên hay Quản trị viên hệ thống cũng bị khóa quyền đọc hội thoại cá nhân của sinh viên.',
    pillColor: 'bg-ruri-mint',
    tilt: 'sm:-rotate-[0.8deg]',
  },
  {
    q: 'Mình có cần dùng email sinh viên hay MSSV mới dùng được không?',
    a: 'Không cần luôn! Vừa mở MindCheck Campus là bạn nhận một mã phiên ẩn danh riêng để trò chuyện với Rù Rì, check-in cảm xúc và tập thở ngay. Khi nào muốn đồng bộ tài khoản, hệ thống mới hỏi ý kiến bạn.',
    pillColor: 'bg-ruri-pink',
    tilt: 'sm:rotate-[0.7deg]',
  },
  {
    q: 'Rù Rì có chẩn đoán trầm cảm hay kê đơn thuốc không?',
    a: 'Không bao giờ nha. Rù Rì chỉ là người bạn đồng hành lắng nghe và gợi mở kỹ năng tự hỗ trợ theo định hướng CBT bằng tiếng Việt. Các thang đo PHQ-9, GAD-7, DASS-21 chỉ mang tính sàng lọc tham khảo, không thay thế chẩn đoán chuyên khoa.',
    pillColor: 'bg-ruri-butter',
    tilt: 'sm:-rotate-[0.6deg]',
  },
  {
    q: 'Khi mình đặt lịch gặp Tư vấn viên trường, đoạn chat với Rù Rì có bị gửi kèm không?',
    a: 'Không hề! Phiếu đặt lịch chỉ gửi thông tin liên hệ xác nhận hẹn và ghi chú do chính tay bạn viết (sau khi bạn chủ động tích ô đồng ý chia sẻ). Nội dung chat AI và điểm sàng lọc luôn tách biệt riêng tư.',
    pillColor: 'bg-ruri-sky',
    tilt: 'sm:rotate-[0.8deg]',
  },
  {
    q: 'Lỡ một ngày mình muốn xóa sạch toàn bộ những gì từng viết thì sao?',
    a: 'Trong mục Cài đặt có nút "Yêu cầu xóa dữ liệu cá nhân". Chỉ cần xác nhận, toàn bộ hội thoại AI, trí nhớ AI, nhật ký cảm xúc, lịch sử sàng lọc và lịch hẹn của bạn sẽ được xóa vĩnh viễn trên cả thiết bị lẫn máy chủ.',
    pillColor: 'bg-ruri-leaf',
    tilt: 'sm:-rotate-[0.5deg]',
  },
];

export const WARM_HEADPAT_NOTES: string[] = [
  'Hôm nay bạn đã cố gắng nhiều rồi, nhớ uống một ngụm nước ấm nha! 🐾',
  'Đi chậm một chút cũng vẫn là đang tiến về phía trước đó bạn ơi! 🌱',
  'Deadline có dài tới đâu cũng không quan trọng bằng giấc ngủ tối nay của bạn đâu nè! 🌙',
  'Hít sâu 4 giây... thở ra từ từ... vai bạn đang gồng kìa, thả lỏng xíu nha! 🍵',
  'Không cần phải giỏi giang suốt 24/7 đâu, làm một sinh viên bình thường biết thương mình là siêu tuyệt rồi! ✨',
];
