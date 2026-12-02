import React, { useEffect, useState } from 'react';
import { AlertTriangle, HeartHandshake, PhoneCall, ShieldCheck, X } from 'lucide-react';
import { APP_LINKS } from './data/ruriLandingData';
import { ScrollCalmGauge } from './components/DoodleElements';
import { FloatingNavbar } from './components/FloatingNavbar';
import { HeroSection } from './components/HeroSection';
import { StickerGallerySection } from './components/StickerGallerySection';
import { StackedFeaturesSection } from './components/StackedFeaturesSection';
import { PrivacyAndCampusSection } from './components/PrivacyAndCampusSection';
import { FaqAndCtaFooter } from './components/FaqAndCtaFooter';

export const App: React.FC = () => {
  // Mặc định Sáng ấm áp (A5), hỗ trợ lưu lựa chọn chế độ Đêm
  const [isDark, setIsDark] = useState<boolean>(() => {
    if (typeof window === 'undefined') return false;
    return window.localStorage.getItem('ruri_landing_theme') === 'dark';
  });
  const [safetyModalOpen, setSafetyModalOpen] = useState(false);

  useEffect(() => {
    const root = document.documentElement;
    if (isDark) {
      root.classList.add('dark');
      window.localStorage.setItem('ruri_landing_theme', 'dark');
    } else {
      root.classList.remove('dark');
      window.localStorage.setItem('ruri_landing_theme', 'light');
    }
  }, [isDark]);

  // Đánh thức ngầm Backend FastAPI (/v1/ping không chạm DB) ngay khi khách mở trang giới thiệu
  useEffect(() => {
    if (!APP_LINKS.apiBaseUrl || typeof window === 'undefined') return;
    fetch(`${APP_LINKS.apiBaseUrl}/v1/ping`, {
      method: 'GET',
      mode: 'no-cors',
      cache: 'no-store',
    }).catch(() => {
      // Bỏ qua lỗi mạng yên lặng để không ảnh hưởng trải nghiệm đọc trang
    });
  }, []);

  const handleLaunchStudentApp = () => {
    window.open(APP_LINKS.studentWebUrl, '_blank', 'noopener,noreferrer');
  };

  const handleOpenSchoolPortal = () => {
    window.open(APP_LINKS.schoolPortalUrl, '_blank', 'noopener,noreferrer');
  };

  const handleScrollToQr = () => {
    const el = document.getElementById('start');
    if (el) el.scrollIntoView({ behavior: 'smooth' });
  };

  return (
    <div
      className={`min-h-screen transition-colors duration-300 ${
        isDark
          ? 'bg-gradient-to-b from-[#171d2e] via-[#131722] to-[#0e111a] text-stickerHalo'
          : 'bg-gradient-to-b from-[#fcfbf7] via-[#f3fcf9] to-[#fff9ea] text-ink'
      }`}
    >
      {/* Thanh điều hướng nổi hình viên thuốc giống Memodory */}
      <FloatingNavbar
        isDark={isDark}
        onToggleTheme={() => setIsDark((d) => !d)}
        onOpenSafetyModal={() => setSafetyModalOpen(true)}
        onLaunchStudentApp={handleLaunchStudentApp}
      />

      {/* Thước đo hành trình bình yên dọc mép phải */}
      <ScrollCalmGauge />

      <main>
        <HeroSection
          onLaunchStudentApp={handleLaunchStudentApp}
          onScrollToQr={handleScrollToQr}
        />
        <StickerGallerySection />
        <StackedFeaturesSection />
        <PrivacyAndCampusSection onOpenSchoolPortal={handleOpenSchoolPortal} />
        <FaqAndCtaFooter
          onLaunchStudentApp={handleLaunchStudentApp}
          onOpenSchoolPortal={handleOpenSchoolPortal}
          onOpenSafetyModal={() => setSafetyModalOpen(true)}
        />
      </main>

      {/* MODAL HỖ TRỢ AN TOÀN 2 LỚP 24/7 (Quy tắc R3: Mở tức thì không cần đăng nhập) */}
      {safetyModalOpen && (
        <div
          role="dialog"
          aria-modal="true"
          aria-label="Hỗ trợ an toàn khẩn cấp 24/7"
          className="fixed inset-0 z-50 flex items-center justify-center bg-black/60 p-4"
        >
          <div className="sticker-card max-w-lg w-full rounded-[2rem] bg-cream p-6 sm:p-7 text-ink space-y-4">
            <div className="flex items-start justify-between gap-3">
              <div className="flex items-center gap-2.5">
                <span className="h-10 w-10 rounded-2xl bg-[#ff9c94] border-2 border-ink flex items-center justify-center shrink-0">
                  <AlertTriangle className="h-5 w-5 stroke-[2.5]" />
                </span>
                <div>
                  <h2 className="font-hand text-2xl leading-tight">
                    Hỗ trợ An toàn & Khẩn cấp 24/7
                  </h2>
                  <p className="text-xs font-bold text-ink/70">
                    Hoạt động tức thì · Không yêu cầu đăng nhập
                  </p>
                </div>
              </div>

              <button
                type="button"
                onClick={() => setSafetyModalOpen(false)}
                aria-label="Đóng cửa sổ hỗ trợ an toàn"
                className="h-8 w-8 rounded-full bg-warmSand border-2 border-ink flex items-center justify-center"
              >
                <X className="h-4 w-4" />
              </button>
            </div>

            <p className="text-sm font-semibold text-ink/85 leading-relaxed">
              Nếu bạn đang cảm thấy quá sức chịu đựng, có ý nghĩ tự làm hại bản thân hoặc cần sự trợ
              giúp khẩn cấp ngay lúc này, đừng ở một mình nhé — hãy kết nối ngay với người thật qua
              các kênh hỗ trợ đã xác minh dưới đây:
            </p>

            <div className="space-y-2.5">
              <a
                href="tel:115"
                className="sticker-pill w-full rounded-2xl bg-[#ff9c94] px-4 py-3 flex items-center justify-between text-ink"
              >
                <div className="flex items-center gap-3">
                  <PhoneCall className="h-5 w-5 stroke-[2.5]" />
                  <div className="text-left">
                    <p className="font-hand text-lg font-bold leading-none">
                      Cấp cứu Y tế Toàn quốc — 115
                    </p>
                    <p className="text-xs font-semibold mt-0.5">Hỗ trợ y tế khẩn cấp 24/7</p>
                  </div>
                </div>
                <span className="rounded-full bg-white px-3 py-1 text-xs font-extrabold border border-ink">
                  Gọi 115
                </span>
              </a>

              <a
                href="tel:111"
                className="sticker-pill w-full rounded-2xl bg-ruri-butter px-4 py-3 flex items-center justify-between text-ink"
              >
                <div className="flex items-center gap-3">
                  <PhoneCall className="h-5 w-5 stroke-[2.5]" />
                  <div className="text-left">
                    <p className="font-hand text-lg font-bold leading-none">
                      Tổng đài Quốc gia — 111
                    </p>
                    <p className="text-xs font-semibold mt-0.5">
                      Đường dây nóng bảo vệ & tư vấn miễn phí 24/7
                    </p>
                  </div>
                </div>
                <span className="rounded-full bg-white px-3 py-1 text-xs font-extrabold border border-ink">
                  Gọi 111
                </span>
              </a>

              <button
                type="button"
                onClick={() => {
                  setSafetyModalOpen(false);
                  handleLaunchStudentApp();
                }}
                className="sticker-pill w-full rounded-2xl bg-ruri-mint px-4 py-3 flex items-center justify-between text-ink"
              >
                <div className="flex items-center gap-3">
                  <HeartHandshake className="h-5 w-5 stroke-[2.4]" />
                  <div className="text-left">
                    <p className="font-hand text-lg font-bold leading-none">
                      Đặt lịch Tư vấn viên Tâm lý của Trường
                    </p>
                    <p className="text-xs font-semibold mt-0.5">
                      Gặp trực tiếp tại phòng tư vấn hoặc Google Meet riêng tư
                    </p>
                  </div>
                </div>
                <span className="rounded-full bg-white px-3 py-1 text-xs font-extrabold border border-ink">
                  Mở lịch
                </span>
              </button>
            </div>

            <div className="rounded-xl bg-warmSand p-3 border border-ink/30 flex items-center gap-2 text-xs font-bold text-ink/80">
              <ShieldCheck className="h-4 w-4 shrink-0 text-ruri-tealDeep" />
              <span>
                Lưu ý: Trò chuyện AI không thay thế cấp cứu y khoa hay tham vấn chuyên gia trực tiếp.
              </span>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};

export default App;
