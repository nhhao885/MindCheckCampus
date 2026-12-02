import React, { useState } from 'react';
import {
  AlertTriangle,
  Download,
  ExternalLink,
  Globe,
  Heart,
  Monitor,
  PhoneCall,
  Plus,
  Smartphone,
  Sparkles,
  X,
} from 'lucide-react';
import { QRCodeSVG } from 'qrcode.react';
import { APP_LINKS, FAQ_ITEMS, WARM_HEADPAT_NOTES } from '../data/ruriLandingData';
import { WavyButterDivider } from './DoodleElements';

interface FaqAndCtaFooterProps {
  onLaunchStudentApp: () => void;
  onOpenSafetyModal: () => void;
}

export const FaqAndCtaFooter: React.FC<FaqAndCtaFooterProps> = ({
  onLaunchStudentApp,
  onOpenSafetyModal,
}) => {
  const [openFaqIdx, setOpenFaqIdx] = useState<number | null>(0);
  const [headpatIdx, setHeadpatIdx] = useState<number | null>(null);
  const [showApkGuide, setShowApkGuide] = useState(false);

  const hasDirectApk = Boolean(
    APP_LINKS.androidApkUrl &&
      APP_LINKS.androidApkUrl !== '#start' &&
      /^https?:\/\//i.test(APP_LINKS.androidApkUrl)
  );
  const [qrMode, setQrMode] = useState<'apk' | 'web'>(hasDirectApk ? 'apk' : 'web');

  const webTargetUrl =
    typeof window !== 'undefined' && APP_LINKS.studentWebUrl.startsWith('/')
      ? `${window.location.origin}${APP_LINKS.studentWebUrl}`
      : APP_LINKS.studentWebUrl;

  const qrTargetUrl = qrMode === 'apk' && hasDirectApk ? APP_LINKS.androidApkUrl : webTargetUrl;

  const handleHeadpat = () => {
    setHeadpatIdx((prev) => (prev === null ? 0 : (prev + 1) % WARM_HEADPAT_NOTES.length));
  };

  const handleApkClick = () => {
    if (hasDirectApk) {
      window.open(APP_LINKS.androidApkUrl, '_blank', 'noopener,noreferrer');
    } else {
      setShowApkGuide(true);
    }
  };

  return (
    <>
      {/* PHẦN 1: FAQ ACCORDION KIỂU VIÊN THUỐC PASTEL NGHIÊNG NHẸ CỦA MEMODORY */}
      <section id="faq" className="py-12 sm:py-20 px-3.5 sm:px-6">
        <div className="mx-auto max-w-5xl grid grid-cols-1 lg:grid-cols-12 gap-6 sm:gap-8 items-start">
          <div className="lg:col-span-5 lg:sticky lg:top-28 text-center lg:text-left">
            <span className="inline-block rounded-full bg-ruri-butter px-3.5 py-1 text-xs font-extrabold text-ink border-2 border-ink sm:-rotate-1 mb-3">
              Giải đáp nhanh gọn
            </span>
            <h2 className="font-hand text-3xl sm:text-5xl text-ink dark:text-stickerHalo leading-tight">
              Mấy câu các bạn hay hỏi Rù Rì
            </h2>
            <p className="mt-2 text-sm sm:text-base text-ink/75 dark:text-stickerHalo/80">
              Còn băn khoăn chuyện bảo mật hay cách Rù Rì hoạt động? Bấm mở từng thẻ bên dưới coi liền nha!
            </p>
            <div className="mt-4 sm:mt-5 inline-flex items-center gap-3 max-w-full">
              <img
                src="/stickers/Ru-ri_04_Phan-van.gif"
                alt="Rù Rì giải đáp thắc mắc"
                loading="lazy"
                className="h-16 w-16 sm:h-24 sm:w-24 object-contain ruri-cutout shrink-0"
              />
              <span className="rounded-2xl bg-ruri-mint px-3 sm:px-3.5 py-2 font-hand text-sm sm:text-base text-ink border-2 border-ink sm:rotate-2 text-left">
                Hỏi gì Rù Rì cũng trả lời rõ ràng hết!
              </span>
            </div>
          </div>

          <div className="lg:col-span-7 space-y-3 sm:space-y-3.5">
            {FAQ_ITEMS.map((item, idx) => {
              const isOpen = openFaqIdx === idx;
              return (
                <div
                  key={item.q}
                  className={`sticker-card rounded-2xl sm:rounded-3xl ${item.pillColor} ${item.tilt} text-ink overflow-hidden transition-all`}
                >
                  <button
                    type="button"
                    onClick={() => setOpenFaqIdx(isOpen ? null : idx)}
                    aria-expanded={isOpen}
                    className="w-full px-4 py-3.5 sm:px-5 sm:py-4 text-left flex items-center justify-between gap-3"
                  >
                    <span className="font-hand text-base sm:text-xl leading-snug">{item.q}</span>
                    <span
                      className={`h-8 w-8 rounded-full bg-white border-2 border-ink flex items-center justify-center shrink-0 transition-transform ${
                        isOpen ? 'rotate-45' : ''
                      }`}
                    >
                      <Plus className="h-4 w-4 stroke-[2.8]" />
                    </span>
                  </button>

                  {isOpen && (
                    <div className="px-4 sm:px-5 pb-4 pt-2 border-t-2 border-dashed border-ink/25 bg-white/55 text-sm sm:text-base font-semibold text-ink/90 leading-relaxed">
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
      <section id="start" className="py-12 sm:py-24 px-3.5 sm:px-6">
        <div className="mx-auto max-w-5xl">
          <div className="grid grid-cols-1 lg:grid-cols-12 gap-8 items-center">
            {/* Cột trái: Tiêu đề ấm áp + Nút Mở Web App + Nút Tải APK */}
            <div className="lg:col-span-7 text-center lg:text-left space-y-4 sm:space-y-5">
              <span className="inline-block rounded-full bg-white px-4 py-1 text-xs sm:text-sm font-extrabold text-ink border-2 border-ink sm:-rotate-2 shadow-sm">
                🐾 Mở cửa 24/7 cho sinh viên
              </span>

              <h2 className="font-hand text-3xl min-[390px]:text-4xl sm:text-5xl text-ink dark:text-stickerHalo leading-tight">
                Mệt lúc nào thì ghé,{' '}
                <span className="marker-butter inline sm:inline-block sm:rotate-1">
                  có Rù Rì đợi bạn rồi.
                </span>
              </h2>

              <p className="text-sm sm:text-lg text-ink/80 dark:text-stickerHalo/85 max-w-xl mx-auto lg:mx-0">
                Chọn cách dùng thuận tiện nhất cho bạn — hoàn toàn miễn phí cho sinh viên, hỗ trợ
                vào trò chuyện ẩn danh ngay không cần đăng ký:
              </p>

              {/* 3 Lựa chọn nổi bật: Web ngay · Android APK · Windows ZIP */}
              <div className="grid grid-cols-1 sm:grid-cols-3 gap-3 pt-1 text-left">
                <button
                  type="button"
                  onClick={onLaunchStudentApp}
                  className="sticker-card rounded-2xl bg-ruri-coral p-3.5 sm:p-4 text-ink flex flex-row sm:flex-col items-center sm:items-stretch justify-between gap-3 sm:gap-2 hover:-translate-y-0.5 transition-transform"
                >
                  <div className="flex items-center justify-between sm:w-full gap-2 shrink-0">
                    <span className="h-10 w-10 sm:h-9 sm:w-9 rounded-xl bg-white border-2 border-ink flex items-center justify-center shrink-0">
                      <Globe className="h-4 w-4 stroke-[2.4]" />
                    </span>
                    <span className="hidden sm:inline-block rounded-full bg-white px-2 py-0.5 text-[11px] font-extrabold border border-ink">
                      Nhanh nhất
                    </span>
                  </div>
                  <div className="flex-1 min-w-0">
                    <div className="flex items-center justify-between gap-2">
                      <p className="font-hand text-lg sm:text-xl font-bold leading-tight">Dùng Web ngay</p>
                      <span className="sm:hidden rounded-full bg-white px-2 py-0.5 text-[11px] font-extrabold border border-ink shrink-0">
                        Nhanh nhất
                      </span>
                    </div>
                    <p className="text-xs font-semibold text-ink/85 mt-0.5">
                      Mở trên trình duyệt mọi máy, không cần cài đặt
                    </p>
                  </div>
                </button>

                <button
                  type="button"
                  onClick={handleApkClick}
                  className="sticker-card rounded-2xl bg-ruri-leaf p-3.5 sm:p-4 text-ink flex flex-row sm:flex-col items-center sm:items-stretch justify-between gap-3 sm:gap-2 hover:-translate-y-0.5 transition-transform"
                >
                  <div className="flex items-center justify-between sm:w-full gap-2 shrink-0">
                    <span className="h-10 w-10 sm:h-9 sm:w-9 rounded-xl bg-white border-2 border-ink flex items-center justify-center shrink-0">
                      <Smartphone className="h-4 w-4 stroke-[2.4]" />
                    </span>
                    <span className="hidden sm:inline-block rounded-full bg-white px-2 py-0.5 text-[11px] font-extrabold border border-ink">
                      .APK
                    </span>
                  </div>
                  <div className="flex-1 min-w-0">
                    <div className="flex items-center justify-between gap-2">
                      <p className="font-hand text-lg sm:text-xl font-bold leading-tight">Tải Android</p>
                      <span className="sm:hidden rounded-full bg-white px-2 py-0.5 text-[11px] font-extrabold border border-ink shrink-0">
                        .APK
                      </span>
                    </div>
                    <p className="text-xs font-semibold text-ink/85 mt-0.5">
                      Cài trực tiếp lên điện thoại Android miễn phí
                    </p>
                  </div>
                </button>

                {APP_LINKS.windowsZipUrl ? (
                  <a
                    href={APP_LINKS.windowsZipUrl}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="sticker-card rounded-2xl bg-ruri-sky p-3.5 sm:p-4 text-ink flex flex-row sm:flex-col items-center sm:items-stretch justify-between gap-3 sm:gap-2 hover:-translate-y-0.5 transition-transform"
                  >
                    <div className="flex items-center justify-between sm:w-full gap-2 shrink-0">
                      <span className="h-10 w-10 sm:h-9 sm:w-9 rounded-xl bg-white border-2 border-ink flex items-center justify-center shrink-0">
                        <Monitor className="h-4 w-4 stroke-[2.4]" />
                      </span>
                      <span className="hidden sm:inline-block rounded-full bg-white px-2 py-0.5 text-[11px] font-extrabold border border-ink">
                        .ZIP
                      </span>
                    </div>
                    <div className="flex-1 min-w-0">
                      <div className="flex items-center justify-between gap-2">
                        <p className="font-hand text-lg sm:text-xl font-bold leading-tight">Tải Windows</p>
                        <span className="sm:hidden rounded-full bg-white px-2 py-0.5 text-[11px] font-extrabold border border-ink shrink-0">
                          .ZIP
                        </span>
                      </div>
                      <p className="text-xs font-semibold text-ink/85 mt-0.5">
                        Giải nén và chạy ngay trên máy tính Windows
                      </p>
                    </div>
                  </a>
                ) : (
                  <button
                    type="button"
                    onClick={onLaunchStudentApp}
                    className="sticker-card rounded-2xl bg-ruri-sky p-3.5 sm:p-4 text-ink flex flex-row sm:flex-col items-center sm:items-stretch justify-between gap-3 sm:gap-2 hover:-translate-y-0.5 transition-transform"
                  >
                    <div className="flex items-center justify-between sm:w-full gap-2 shrink-0">
                      <span className="h-10 w-10 sm:h-9 sm:w-9 rounded-xl bg-white border-2 border-ink flex items-center justify-center shrink-0">
                        <Sparkles className="h-4 w-4 stroke-[2.4]" />
                      </span>
                      <span className="hidden sm:inline-block rounded-full bg-white px-2 py-0.5 text-[11px] font-extrabold border border-ink">
                        PC / Mac
                      </span>
                    </div>
                    <div className="flex-1 min-w-0">
                      <div className="flex items-center justify-between gap-2">
                        <p className="font-hand text-lg sm:text-xl font-bold leading-tight">Mở bản Máy tính</p>
                        <span className="sm:hidden rounded-full bg-white px-2 py-0.5 text-[11px] font-extrabold border border-ink shrink-0">
                          PC / Mac
                        </span>
                      </div>
                      <p className="text-xs font-semibold text-ink/85 mt-0.5">
                        Trải nghiệm đầy đủ trên màn hình rộng
                      </p>
                    </div>
                  </button>
                )}
              </div>

              {/* Hướng dẫn cài đặt APK ngắn gọn 3 bước */}
              <div className="rounded-2xl bg-white/90 dark:bg-ruri-nightCard border-2 border-dashed border-ink dark:border-stickerHalo/60 p-3.5 sm:p-4 text-left space-y-1.5">
                <p className="font-hand text-base sm:text-lg font-bold text-ink dark:text-stickerHalo flex items-center gap-1.5">
                  <Download className="h-4 w-4 stroke-[2.5] text-ruri-teal shrink-0" />
                  <span>Hướng dẫn cài Android (.APK) nhanh trong 3 bước:</span>
                </p>
                <ol className="list-decimal list-inside text-xs sm:text-sm font-semibold text-ink/85 dark:text-stickerHalo/85 space-y-1 break-words">
                  <li>
                    Bấm <strong>Tải Android</strong> (hoặc quét mã QR bên cạnh) để tải tệp{' '}
                    <code className="rounded bg-ruri-butter/80 px-1 py-0.5 text-ink font-mono text-[11px] break-all">
                      MindCheckCampus-Android.apk
                    </code>
                    .
                  </li>
                  <li>
                    Mở tệp vừa tải trong mục <strong>Tải xuống</strong>; nếu máy hỏi quyền, bật{' '}
                    <strong>Cho phép cài đặt từ nguồn này</strong>.
                  </li>
                  <li>
                    Nhấn <strong>Cài đặt</strong> và mở ứng dụng <strong>Rù Rì</strong> → bấm{' '}
                    <strong>Dùng thử ẩn danh ngay</strong> hoặc đăng ký tài khoản sinh viên.
                  </li>
                </ol>
              </div>

              {/* 4 Viên thuốc cam kết nghiêng nhẹ giống hệt bố cục cuối trang Memodory */}
              <div className="pt-1 sm:pt-2 flex flex-wrap items-center justify-center lg:justify-start gap-2 sm:gap-3">
                <span className="sticker-pill rounded-full bg-ruri-sky px-3 sm:px-4 py-1 sm:py-1.5 font-hand text-xs sm:text-base text-ink sm:-rotate-2">
                  Miễn phí cho sinh viên
                </span>
                <span className="sticker-pill rounded-full bg-ruri-pink px-3 sm:px-4 py-1 sm:py-1.5 font-hand text-xs sm:text-base text-ink sm:rotate-1">
                  Ẩn danh ngay không cần MSSV
                </span>
                <span className="sticker-pill rounded-full bg-ruri-leaf px-3 sm:px-4 py-1 sm:py-1.5 font-hand text-xs sm:text-base text-ink sm:-rotate-1">
                  Đa nền tảng Web · Android · Windows
                </span>
                <span className="sticker-pill rounded-full bg-ruri-butter px-3 sm:px-4 py-1 sm:py-1.5 font-hand text-xs sm:text-base text-ink sm:rotate-2">
                  Tách biệt dữ liệu 2 lớp
                </span>
              </div>
            </div>

            {/* Cột phải: Thẻ Sticker Xanh Da Trời chứa mã QR chuyển đổi 2 chế độ (Tải APK / Mở Web) */}
            <div className="lg:col-span-5 flex justify-center pt-4 lg:pt-0">
              <div className="relative max-w-[290px] sm:max-w-xs w-full">
                <div className="sticker-card rounded-[1.75rem] sm:rounded-[2rem] bg-ruri-sky p-5 sm:p-6 text-center text-ink sm:rotate-2">
                  <p className="font-hand text-xl sm:text-2xl leading-snug">Quét QR trên điện thoại</p>

                  {/* Nút chuyển đổi 2 chế độ QR: Tải APK Android / Mở bản Web */}
                  <div className="mt-2.5 inline-flex items-center rounded-full bg-white/85 p-1 border-2 border-ink gap-1">
                    <button
                      type="button"
                      onClick={() => setQrMode('apk')}
                      disabled={!hasDirectApk}
                      className={`rounded-full px-3 py-1 text-xs font-extrabold transition-colors ${
                        qrMode === 'apk' && hasDirectApk
                          ? 'bg-ink text-stickerHalo'
                          : 'text-ink/80 hover:bg-ruri-leaf/60 disabled:opacity-40'
                      }`}
                    >
                      📱 Tải APK
                    </button>
                    <button
                      type="button"
                      onClick={() => setQrMode('web')}
                      className={`rounded-full px-3 py-1 text-xs font-extrabold transition-colors ${
                        qrMode === 'web' || !hasDirectApk
                          ? 'bg-ink text-stickerHalo'
                          : 'text-ink/80 hover:bg-ruri-butter/70'
                      }`}
                    >
                      🌐 Mở Web
                    </button>
                  </div>

                  <div className="mt-3 mx-auto inline-block rounded-2xl bg-white p-3 sm:p-4 border-[2.5px] border-ink shadow-sm [&>svg]:w-[152px] [&>svg]:h-[152px] sm:[&>svg]:w-[176px] sm:[&>svg]:h-[176px]">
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
                  <p className="mt-3 font-hand text-sm sm:text-lg text-ink/90 leading-snug">
                    {qrMode === 'apk' && hasDirectApk
                      ? 'Quét để tải thẳng tệp cài đặt Android (.APK) về điện thoại nhé!'
                      : 'Quét để mở ngay Rù Rì trên trình duyệt điện thoại không cần cài đặt!'}
                  </p>
                </div>

                {/* Sticker Rù Rì thò đầu ở 2 góc thẻ QR giống cua & rùa bên Memodory */}
                <img
                  src="/stickers/Ru-ri_20_Kinh-ram.gif"
                  alt="Rù Rì đeo kính râm cực ngầu"
                  loading="lazy"
                  className="h-14 w-14 sm:h-20 sm:w-20 object-contain ruri-cutout absolute -bottom-4 -left-2 sm:-bottom-6 sm:-left-6 -rotate-6 pointer-events-none"
                />
                <img
                  src="/stickers/Ru-ri_13_Duoi-buom.gif"
                  alt="Rù Rì đuổi bướm"
                  loading="lazy"
                  className="h-14 w-14 sm:h-20 sm:w-20 object-contain ruri-cutout absolute -top-5 -right-2 sm:-top-7 sm:-right-5 rotate-6 pointer-events-none"
                />
              </div>
            </div>
          </div>
        </div>
      </section>

      {/* PHẦN 3: DẢI CAM KẾT AN TOÀN 2 LỚP, MIỄN TRỪ Y KHOA & HOTLINE KHẨN CẤP 115 / 111 */}
      <section aria-label="Cam kết an toàn và đường dây nóng khẩn cấp" className="px-3.5 sm:px-6 pb-10 sm:pb-12">
        <div className="mx-auto max-w-5xl">
          <div className="sticker-card rounded-2xl sm:rounded-3xl bg-[#fff4dc] p-4 sm:p-7 text-ink border-[2.5px] border-ink">
            <div className="flex flex-col lg:flex-row lg:items-center justify-between gap-4 sm:gap-5">
              <div className="space-y-1.5 max-w-2xl">
                <div className="inline-flex items-center gap-2 rounded-full bg-[#ff9c94] px-3 py-0.5 text-xs font-extrabold border-2 border-ink">
                  <AlertTriangle className="h-3.5 w-3.5 stroke-[2.5] shrink-0" />
                  <span>An toàn 2 lớp & Miễn trừ chẩn đoán y khoa</span>
                </div>
                <p className="font-hand text-xl sm:text-2xl text-ink leading-snug">
                  Rù Rì là người bạn đồng hành lắng nghe — không thay thế bác sĩ hay hỗ trợ cấp cứu.
                </p>
                <p className="text-xs sm:text-sm font-semibold text-ink/85 leading-relaxed">
                  AI chỉ gợi mở kỹ năng tự hỗ trợ theo định hướng CBT tiếng Việt, <strong>không</strong>{' '}
                  chẩn đoán bệnh lý tâm thần và <strong>không</strong> kê đơn thuốc. Nếu bạn hoặc người
                  xung quanh đang trong tình huống khủng hoảng hoặc nguy hiểm tức thời, hãy gọi ngay
                  đường dây nóng miễn phí 24/7 bên dưới:
                </p>
              </div>

              <div className="grid grid-cols-1 sm:flex sm:flex-wrap items-center gap-2.5 sm:gap-3 shrink-0 w-full lg:w-auto">
                <a
                  href="tel:115"
                  className="sticker-pill inline-flex items-center justify-center gap-2 rounded-full bg-[#ff9c94] px-4 py-2.5 font-hand text-base sm:text-lg font-bold text-ink"
                >
                  <PhoneCall className="h-4 w-4 stroke-[2.5] shrink-0" />
                  <span>Cấp cứu Y tế: 115</span>
                </a>
                <a
                  href="tel:111"
                  className="sticker-pill inline-flex items-center justify-center gap-2 rounded-full bg-ruri-butter px-4 py-2.5 font-hand text-base sm:text-lg font-bold text-ink"
                >
                  <PhoneCall className="h-4 w-4 stroke-[2.5] shrink-0" />
                  <span>Tổng đài Quốc gia: 111</span>
                </a>
                <button
                  type="button"
                  onClick={onOpenSafetyModal}
                  className="rounded-full bg-white px-4 py-2.5 sm:py-2 text-xs sm:text-sm font-extrabold text-ink border-2 border-ink hover:bg-ruri-mintSoft transition-colors"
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
        <footer className="bg-ruri-butter text-ink pt-6 pb-10 sm:pb-12 px-3.5 sm:px-6">
          <div className="mx-auto max-w-5xl space-y-8 sm:space-y-10">
            {/* Góc nhỏ tương tác cuối trang: Xoa đầu Rù Rì nhận lời nhắn ấm áp */}
            <div className="rounded-2xl sm:rounded-3xl bg-white/85 border-[2.5px] border-ink p-4 sm:p-6 flex flex-col sm:flex-row items-center justify-between gap-4 text-center sm:text-left">
              <div className="flex flex-col sm:flex-row items-center gap-3 sm:gap-4">
                <img
                  src="/stickers/Ru-ri_11_Choi-cuon-len.gif"
                  alt="Rù Rì chơi cuộn len ở cuối trang"
                  loading="lazy"
                  className="h-16 w-16 sm:h-20 sm:w-20 object-contain ruri-cutout shrink-0"
                />
                <div>
                  <p className="font-hand text-xl sm:text-2xl text-ink">
                    Cuộn tới tận đáy góc nhỏ rồi nè!
                  </p>
                  <p className="text-sm font-semibold text-ink/80 mt-0.5">
                    {headpatIdx === null
                      ? 'Bấm xoa đầu Rù Rì một cái để nhận lời nhắn nhỏ hôm nay nha.'
                      : WARM_HEADPAT_NOTES[headpatIdx]}
                  </p>
                </div>
              </div>

              <button
                type="button"
                onClick={handleHeadpat}
                className="sticker-pill w-full sm:w-auto inline-flex items-center justify-center gap-2 rounded-full bg-ruri-pink px-5 py-2.5 font-hand text-lg text-ink shrink-0"
              >
                <Heart className="h-4 w-4 fill-current shrink-0" />
                <span>{headpatIdx === null ? 'Xoa đầu Rù Rì' : 'Xoa thêm cái nữa'}</span>
              </button>
            </div>

            {/* Liên kết điều hướng & Thông tin dự án */}
            <div className="flex flex-col md:flex-row items-start md:items-center justify-between gap-5 sm:gap-6 border-b-2 border-ink/20 pb-6 sm:pb-8">
              <div className="space-y-1">
                <p className="font-hand text-lg sm:text-xl">
                  Giữ lại bình yên trước khi áp lực giảng đường cuốn trôi.
                </p>
                <p className="text-xs sm:text-sm font-semibold text-ink/75">
                  © 2026 MindCheck Campus · Nền tảng đồng hành sức khỏe tinh thần sinh viên ưu tiên ẩn danh.
                </p>
              </div>

              <div className="flex flex-wrap items-center gap-x-4 sm:gap-x-5 gap-y-2 text-sm font-extrabold">
                <button
                  type="button"
                  onClick={onLaunchStudentApp}
                  className="underline decoration-2 underline-offset-4 hover:text-ruri-tealDeep inline-flex items-center gap-1"
                >
                  <span>Web App Sinh viên</span>
                  <ExternalLink className="h-3.5 w-3.5" />
                </button>
                <a
                  href="#start"
                  className="underline decoration-2 underline-offset-4 hover:text-ruri-tealDeep inline-flex items-center gap-1"
                >
                  <span>Tải APK / Windows</span>
                  <Download className="h-3.5 w-3.5" />
                </a>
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
            <div className="flex flex-col sm:flex-row items-center justify-between gap-3 sm:gap-4 pt-1 select-none text-center sm:text-left">
              <span className="font-hand text-4xl min-[400px]:text-5xl sm:text-7xl md:text-8xl tracking-tight text-ink leading-none">
                MindCheck Campus
              </span>
              <div className="flex items-center gap-2">
                <img
                  src="/stickers/Ru-ri_10_An-banh.gif"
                  alt="Rù Rì ăn bánh"
                  loading="lazy"
                  className="h-14 w-14 sm:h-20 sm:w-20 object-contain ruri-cutout"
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
          onClick={() => setShowApkGuide(false)}
          className="fixed inset-0 z-50 flex items-center justify-center bg-black/55 p-3 sm:p-4"
        >
          <div
            onClick={(e) => e.stopPropagation()}
            className="sticker-card max-w-md w-full max-h-[90dvh] overflow-y-auto rounded-2xl sm:rounded-3xl bg-cream p-5 sm:p-6 text-ink space-y-4"
          >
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
