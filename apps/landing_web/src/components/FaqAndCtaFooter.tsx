import React, { useState } from 'react';
import {
  AlertTriangle,
  Download,
  ExternalLink,
  Heart,
  PhoneCall,
  Plus,
  Sparkles,
  X,
} from 'lucide-react';
import { QRCodeSVG } from 'qrcode.react';
import { APP_LINKS, FAQ_ITEMS, WARM_HEADPAT_NOTES } from '../data/ruriLandingData';
import { WavyButterDivider } from './DoodleElements';

interface FaqAndCtaFooterProps {
  onLaunchStudentApp: () => void;
  onOpenSchoolPortal: () => void;
  onOpenSafetyModal: () => void;
}

export const FaqAndCtaFooter: React.FC<FaqAndCtaFooterProps> = ({
  onLaunchStudentApp,
  onOpenSchoolPortal,
  onOpenSafetyModal,
}) => {
  const [openFaqIdx, setOpenFaqIdx] = useState<number | null>(0);
  const [headpatIdx, setHeadpatIdx] = useState<number | null>(null);
  const [showApkGuide, setShowApkGuide] = useState(false);

  const qrTargetUrl =
    typeof window !== 'undefined' && APP_LINKS.studentWebUrl.startsWith('/')
      ? `${window.location.origin}${APP_LINKS.studentWebUrl}`
      : APP_LINKS.studentWebUrl;

  const handleHeadpat = () => {
    setHeadpatIdx((prev) => (prev === null ? 0 : (prev + 1) % WARM_HEADPAT_NOTES.length));
  };

  const handleApkClick = () => {
    if (APP_LINKS.androidApkUrl && APP_LINKS.androidApkUrl !== '#start') {
      window.open(APP_LINKS.androidApkUrl, '_blank', 'noopener,noreferrer');
    } else {
      setShowApkGuide(true);
    }
  };

  return (
    <>
      {/* PHẦN 1: FAQ ACCORDION KIỂU VIÊN THUỐC PASTEL NGHIÊNG NHẸ CỦA MEMODORY */}
      <section id="faq" className="py-14 sm:py-22 px-4 sm:px-6">
        <div className="mx-auto max-w-5xl grid grid-cols-1 lg:grid-cols-12 gap-8 items-start">
          <div className="lg:col-span-5 lg:sticky lg:top-28 text-center lg:text-left">
            <span className="inline-block rounded-full bg-ruri-butter px-3.5 py-1 text-xs font-extrabold text-ink border-2 border-ink -rotate-1 mb-3">
              Giải đáp nhanh gọn
            </span>
            <h2 className="font-hand text-3xl sm:text-5xl text-ink dark:text-stickerHalo leading-tight">
              Mấy câu các bạn hay hỏi Rù Rì
            </h2>
            <p className="mt-2 text-sm sm:text-base text-ink/75 dark:text-stickerHalo/80">
              Còn băn khoăn chuyện bảo mật hay cách Rù Rì hoạt động? Bấm mở từng thẻ bên cạnh coi liền nha!
            </p>
            <div className="mt-5 inline-flex items-center gap-3">
              <img
                src="/stickers/Ru-ri_04_Phan-van.gif"
                alt="Rù Rì giải đáp thắc mắc"
                loading="lazy"
                className="h-24 w-24 object-contain ruri-cutout"
              />
              <span className="rounded-2xl bg-ruri-mint px-3.5 py-2 font-hand text-base text-ink border-2 border-ink rotate-2">
                Hỏi gì Rù Rì cũng trả lời rõ ràng hết!
              </span>
            </div>
          </div>

          <div className="lg:col-span-7 space-y-3.5">
            {FAQ_ITEMS.map((item, idx) => {
              const isOpen = openFaqIdx === idx;
              return (
                <div
                  key={item.q}
                  className={`sticker-card rounded-3xl ${item.pillColor} ${item.tilt} text-ink overflow-hidden transition-all`}
                >
                  <button
                    type="button"
                    onClick={() => setOpenFaqIdx(isOpen ? null : idx)}
                    aria-expanded={isOpen}
                    className="w-full px-5 py-4 text-left flex items-center justify-between gap-3"
                  >
                    <span className="font-hand text-lg sm:text-xl leading-snug">{item.q}</span>
                    <span
                      className={`h-8 w-8 rounded-full bg-white border-2 border-ink flex items-center justify-center shrink-0 transition-transform ${
                        isOpen ? 'rotate-45' : ''
                      }`}
                    >
                      <Plus className="h-4 w-4 stroke-[2.8]" />
                    </span>
                  </button>

                  {isOpen && (
                    <div className="px-5 pb-4 pt-1 border-t-2 border-dashed border-ink/25 bg-white/55 text-sm sm:text-base font-semibold text-ink/90 leading-relaxed">
                      {item.a}
                    </div>
                  )}
                </div>
              );
            })}
          </div>
        </div>
      </section>

      {/* PHẦN 2: KHU VỰC KÊU GỌI HÀNH ĐỘNG CUỐI TRANG + THẺ QUÉT QR ĐIỆN THOẠI (KIỂU MEMODORY) */}
      <section id="start" className="py-16 sm:py-24 px-4 sm:px-6">
        <div className="mx-auto max-w-5xl">
          <div className="grid grid-cols-1 lg:grid-cols-12 gap-8 items-center">
            {/* Cột trái: Tiêu đề ấm áp + Nút Mở Web App + Nút Tải APK */}
            <div className="lg:col-span-7 text-center lg:text-left space-y-5">
              <span className="inline-block rounded-full bg-white px-4 py-1 text-xs sm:text-sm font-extrabold text-ink border-2 border-ink -rotate-2 shadow-sm">
                🐾 Mở cửa 24/7 cho sinh viên
              </span>

              <h2 className="font-hand text-4xl sm:text-5xl text-ink dark:text-stickerHalo leading-tight">
                Mệt lúc nào thì ghé,{' '}
                <span className="marker-butter inline-block rotate-1">
                  có Rù Rì đợi bạn rồi.
                </span>
              </h2>

              <p className="text-base sm:text-lg text-ink/80 dark:text-stickerHalo/85 max-w-xl mx-auto lg:mx-0">
                Trò chuyện ẩn danh ngay trên trình duyệt mà không cần tạo tài khoản, hoặc cài ứng
                dụng lên điện thoại để mang góc nhỏ bình yên theo bên mình.
              </p>

              <div className="flex flex-wrap items-center justify-center lg:justify-start gap-4 pt-2">
                <button
                  type="button"
                  onClick={onLaunchStudentApp}
                  className="sticker-pill inline-flex items-center gap-2.5 rounded-full bg-ruri-coral px-7 py-4 font-hand text-xl sm:text-2xl text-ink"
                >
                  <Sparkles className="h-6 w-6 stroke-[2.4]" />
                  <span>Trò chuyện ẩn danh ngay</span>
                </button>

                <button
                  type="button"
                  onClick={handleApkClick}
                  className="sticker-pill inline-flex items-center gap-2 rounded-full bg-ruri-leaf px-5 py-3.5 font-hand text-lg sm:text-xl text-ink rotate-1"
                >
                  <Download className="h-5 w-5 stroke-[2.4]" />
                  <span>Tải ứng dụng Android (.APK)</span>
                </button>

                {APP_LINKS.windowsZipUrl && (
                  <a
                    href={APP_LINKS.windowsZipUrl}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="sticker-pill inline-flex items-center gap-2 rounded-full bg-ruri-sky px-5 py-3.5 font-hand text-lg sm:text-xl text-ink -rotate-1"
                  >
                    <Download className="h-5 w-5 stroke-[2.4]" />
                    <span>Tải bản Windows (.ZIP)</span>
                  </a>
                )}
              </div>

              {/* 4 Viên thuốc cam kết nghiêng nhẹ giống hệt bố cục cuối trang Memodory */}
              <div className="pt-5 flex flex-wrap items-center justify-center lg:justify-start gap-3">
                <span className="sticker-pill rounded-full bg-ruri-sky px-4 py-1.5 font-hand text-sm sm:text-base text-ink -rotate-2">
                  Miễn phí cho sinh viên
                </span>
                <span className="sticker-pill rounded-full bg-ruri-pink px-4 py-1.5 font-hand text-sm sm:text-base text-ink rotate-1">
                  Ẩn danh ngay không cần MSSV
                </span>
                <span className="sticker-pill rounded-full bg-ruri-leaf px-4 py-1.5 font-hand text-sm sm:text-base text-ink -rotate-1">
                  Đa nền tảng Web & Android
                </span>
                <span className="sticker-pill rounded-full bg-ruri-butter px-4 py-1.5 font-hand text-sm sm:text-base text-ink rotate-2">
                  Tách biệt dữ liệu 2 lớp
                </span>
              </div>
            </div>

            {/* Cột phải: Thẻ Sticker Xanh Da Trời nghiêng nhẹ chứa mã QR thật + Rù Rì đeo kính râm */}
            <div className="lg:col-span-5 flex justify-center">
              <div className="relative max-w-xs w-full">
                <div className="sticker-card rounded-[2rem] bg-ruri-sky p-6 text-center text-ink rotate-2">
                  <p className="font-hand text-2xl leading-snug">Đang ngồi máy tính hả?</p>
                  <div className="mt-3 mx-auto inline-block rounded-2xl bg-white p-4 border-[2.5px] border-ink shadow-sm">
                    <QRCodeSVG
                      value={qrTargetUrl}
                      size={176}
                      level="M"
                      bgColor="#ffffff"
                      fgColor="#1b1b1b"
                      imageSettings={{
                        src: '/images/ruri_avatar.png',
                        height: 36,
                        width: 36,
                        excavate: true,
                      }}
                    />
                  </div>
                  <p className="mt-3 font-hand text-base sm:text-lg text-ink/90 leading-snug">
                    Lấy điện thoại quét cái này, Rù Rì chạy qua màn hình nhỏ liền nè!
                  </p>
                </div>

                {/* Sticker Rù Rì thò đầu ở 2 góc thẻ QR giống cua & rùa bên Memodory */}
                <img
                  src="/stickers/Ru-ri_20_Kinh-ram.gif"
                  alt="Rù Rì đeo kính râm cực ngầu"
                  loading="lazy"
                  className="h-20 w-20 object-contain ruri-cutout absolute -bottom-6 -left-6 -rotate-6 pointer-events-none"
                />
                <img
                  src="/stickers/Ru-ri_13_Duoi-buom.gif"
                  alt="Rù Rì đuổi bướm"
                  loading="lazy"
                  className="h-20 w-20 object-contain ruri-cutout absolute -top-7 -right-5 rotate-6 pointer-events-none"
                />
              </div>
            </div>
          </div>
        </div>
      </section>

      {/* PHẦN 3: DẢI CAM KẾT AN TOÀN 2 LỚP, MIỄN TRỪ Y KHOA & HOTLINE KHẨN CẤP 115 / 111 */}
      <section aria-label="Cam kết an toàn và đường dây nóng khẩn cấp" className="px-4 sm:px-6 pb-12">
        <div className="mx-auto max-w-5xl">
          <div className="sticker-card rounded-3xl bg-[#fff4dc] p-5 sm:p-7 text-ink border-[2.5px] border-ink">
            <div className="flex flex-col lg:flex-row lg:items-center justify-between gap-5">
              <div className="space-y-1.5 max-w-2xl">
                <div className="inline-flex items-center gap-2 rounded-full bg-[#ff9c94] px-3 py-0.5 text-xs font-extrabold border-2 border-ink">
                  <AlertTriangle className="h-3.5 w-3.5 stroke-[2.5]" />
                  <span>An toàn 2 lớp & Miễn trừ chẩn đoán y khoa</span>
                </div>
                <p className="font-hand text-xl sm:text-2xl text-ink">
                  Rù Rì là người bạn đồng hành lắng nghe — không thay thế bác sĩ hay hỗ trợ cấp cứu.
                </p>
                <p className="text-xs sm:text-sm font-semibold text-ink/85 leading-relaxed">
                  AI chỉ gợi mở kỹ năng tự hỗ trợ theo định hướng CBT tiếng Việt, <strong>không</strong>{' '}
                  chẩn đoán bệnh lý tâm thần và <strong>không</strong> kê đơn thuốc. Nếu bạn hoặc người
                  xung quanh đang trong tình huống khủng hoảng hoặc nguy hiểm tức thời, hãy gọi ngay
                  đường dây nóng miễn phí 24/7 bên cạnh:
                </p>
              </div>

              <div className="flex flex-wrap items-center gap-3 shrink-0">
                <a
                  href="tel:115"
                  className="sticker-pill inline-flex items-center gap-2 rounded-full bg-[#ff9c94] px-4 py-2.5 font-hand text-base sm:text-lg font-bold text-ink"
                >
                  <PhoneCall className="h-4 w-4 stroke-[2.5]" />
                  <span>Cấp cứu Y tế: 115</span>
                </a>
                <a
                  href="tel:111"
                  className="sticker-pill inline-flex items-center gap-2 rounded-full bg-ruri-butter px-4 py-2.5 font-hand text-base sm:text-lg font-bold text-ink"
                >
                  <PhoneCall className="h-4 w-4 stroke-[2.5]" />
                  <span>Tổng đài Quốc gia: 111</span>
                </a>
                <button
                  type="button"
                  onClick={onOpenSafetyModal}
                  className="rounded-full bg-white px-3.5 py-2 text-xs sm:text-sm font-extrabold text-ink border-2 border-ink hover:bg-ruri-mintSoft transition-colors"
                >
                  Xem hướng dẫn an toàn
                </button>
              </div>
            </div>
          </div>
        </div>
      </section>

      {/* PHẦN 4: CHÂN TRANG ĐỆM VÀNG BƠ ẤM ÁP (LẤY CẢM HỨNG TỪ ĐÁY CÁT VÀNG MEMODORY) */}
      <div className="mt-4">
        <WavyButterDivider fill="#ffe680" />
        <footer className="bg-ruri-butter text-ink pt-6 pb-12 px-4 sm:px-6">
          <div className="mx-auto max-w-5xl space-y-10">
            {/* Góc nhỏ tương tác cuối trang: Xoa đầu Rù Rì nhận lời nhắn ấm áp */}
            <div className="rounded-3xl bg-white/85 border-[2.5px] border-ink p-5 sm:p-6 flex flex-col sm:flex-row items-center justify-between gap-4">
              <div className="flex items-center gap-4">
                <img
                  src="/stickers/Ru-ri_11_Choi-cuon-len.gif"
                  alt="Rù Rì chơi cuộn len ở cuối trang"
                  loading="lazy"
                  className="h-20 w-20 object-contain ruri-cutout shrink-0"
                />
                <div>
                  <p className="font-hand text-xl sm:text-2xl text-ink">
                    Cuộn tới tận đáy góc nhỏ rồi nè!
                  </p>
                  <p className="text-sm font-semibold text-ink/80">
                    {headpatIdx === null
                      ? 'Bấm xoa đầu Rù Rì một cái để nhận lời nhắn nhỏ hôm nay nha.'
                      : WARM_HEADPAT_NOTES[headpatIdx]}
                  </p>
                </div>
              </div>

              <button
                type="button"
                onClick={handleHeadpat}
                className="sticker-pill inline-flex items-center gap-2 rounded-full bg-ruri-pink px-5 py-2.5 font-hand text-lg text-ink shrink-0"
              >
                <Heart className="h-4 w-4 fill-current" />
                <span>{headpatIdx === null ? 'Xoa đầu Rù Rì' : 'Xoa thêm cái nữa'}</span>
              </button>
            </div>

            {/* Liên kết điều hướng & Thông tin dự án */}
            <div className="flex flex-col md:flex-row items-start md:items-center justify-between gap-6 border-b-2 border-ink/20 pb-8">
              <div className="space-y-1">
                <p className="font-hand text-xl">
                  Giữ lại bình yên trước khi áp lực giảng đường cuốn trôi.
                </p>
                <p className="text-xs sm:text-sm font-semibold text-ink/75">
                  © 2026 MindCheck Campus · Nền tảng đồng hành sức khỏe tinh thần sinh viên ưu tiên ẩn danh.
                </p>
              </div>

              <div className="flex flex-wrap items-center gap-x-5 gap-y-2 text-sm font-extrabold">
                <button
                  type="button"
                  onClick={onLaunchStudentApp}
                  className="underline decoration-2 underline-offset-4 hover:text-ruri-tealDeep inline-flex items-center gap-1"
                >
                  <span>Web App Sinh viên</span>
                  <ExternalLink className="h-3.5 w-3.5" />
                </button>
                <button
                  type="button"
                  onClick={onOpenSchoolPortal}
                  className="underline decoration-2 underline-offset-4 hover:text-ruri-tealDeep inline-flex items-center gap-1"
                >
                  <span>Cổng Nhà trường</span>
                  <ExternalLink className="h-3.5 w-3.5" />
                </button>
                <button
                  type="button"
                  onClick={onOpenSafetyModal}
                  className="underline decoration-2 underline-offset-4 hover:text-ruri-tealDeep"
                >
                  Hỗ trợ khẩn cấp 115 / 111
                </button>
              </div>
            </div>

            {/* Chữ nghệ thuật khổ lớn cuối trang kiểu Memodory */}
            <div className="flex flex-col sm:flex-row items-center justify-between gap-4 pt-1 select-none">
              <span className="font-hand text-5xl sm:text-7xl md:text-8xl tracking-tight text-ink leading-none">
                MindCheck Campus
              </span>
              <div className="flex items-center gap-2">
                <img
                  src="/stickers/Ru-ri_10_An-banh.gif"
                  alt="Rù Rì ăn bánh"
                  loading="lazy"
                  className="h-16 w-16 sm:h-20 sm:w-20 object-contain ruri-cutout"
                />
              </div>
            </div>
          </div>
        </footer>
      </div>

      {/* Modal hướng dẫn tải APK khi chưa gắn file build tĩnh */}
      {showApkGuide && (
        <div
          role="dialog"
          aria-modal="true"
          aria-label="Hướng dẫn cài đặt ứng dụng Android"
          className="fixed inset-0 z-50 flex items-center justify-center bg-black/55 p-4"
        >
          <div className="sticker-card max-w-md w-full rounded-3xl bg-cream p-6 text-ink space-y-4">
            <div className="flex items-center justify-between">
              <span className="font-hand text-2xl">Cài MindCheck lên Android 📱</span>
              <button
                type="button"
                onClick={() => setShowApkGuide(false)}
                className="h-8 w-8 rounded-full bg-warmSand border-2 border-ink flex items-center justify-center"
              >
                <X className="h-4 w-4" />
              </button>
            </div>
            <p className="text-sm font-semibold text-ink/85 leading-relaxed">
              Bạn có thể dùng ngay bản Web mượt trên mọi trình duyệt di động bằng cách quét mã QR,
              hoặc đặt đường dẫn bản build Flutter APK vào biến môi trường{' '}
              <code className="rounded bg-ruri-butter px-1.5 py-0.5 font-mono text-xs border border-ink/40">
                VITE_ANDROID_APK_URL
              </code>{' '}
              khi triển khai thực tế!
            </p>
            <div className="flex justify-end gap-2.5 pt-1">
              <button
                type="button"
                onClick={() => {
                  setShowApkGuide(false);
                  onLaunchStudentApp();
                }}
                className="sticker-pill rounded-full bg-ruri-coral px-4 py-2 font-hand text-base text-ink"
              >
                Mở bản Web ngay
              </button>
              <button
                type="button"
                onClick={() => setShowApkGuide(false)}
                className="rounded-full bg-white px-4 py-2 text-sm font-bold border-2 border-ink"
              >
                Đóng
              </button>
            </div>
          </div>
        </div>
      )}
    </>
  );
};
