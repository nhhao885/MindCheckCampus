import React, { useEffect, useState } from 'react';
import { Menu, Moon, PhoneCall, Sparkles, Sun, X } from 'lucide-react';

interface FloatingNavbarProps {
  isDark: boolean;
  onToggleTheme: () => void;
  onOpenSafetyModal: () => void;
  onLaunchStudentApp: () => void;
}

const NAV_LINKS = [
  { href: '#stickers', label: '20 biểu cảm' },
  { href: '#features', label: 'Tính năng' },
  { href: '#privacy', label: 'Ẩn danh' },
  { href: '#faq', label: 'Hỏi đáp' },
  { href: '#start', label: 'Tải App' },
];

export const FloatingNavbar: React.FC<FloatingNavbarProps> = ({
  isDark,
  onToggleTheme,
  onOpenSafetyModal,
  onLaunchStudentApp,
}) => {
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);

  useEffect(() => {
    if (!mobileMenuOpen) return;
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') setMobileMenuOpen(false);
    };
    const onResize = () => {
      if (window.innerWidth >= 768) setMobileMenuOpen(false);
    };
    window.addEventListener('keydown', onKeyDown);
    window.addEventListener('resize', onResize);
    return () => {
      window.removeEventListener('keydown', onKeyDown);
      window.removeEventListener('resize', onResize);
    };
  }, [mobileMenuOpen]);

  return (
    <header className="fixed top-2.5 sm:top-3.5 inset-x-0 z-50 flex flex-col items-center px-2.5 sm:px-3 pointer-events-none">
      <nav
        aria-label="Điều hướng chính"
        className="pointer-events-auto max-w-full flex items-center gap-1.5 sm:gap-2.5 rounded-full bg-ink px-2 sm:px-2.5 py-1.5 text-stickerHalo border-[2.5px] border-stickerHalo shadow-[0_10px_28px_rgba(0,0,0,0.28)]"
      >
        {/* Nút về đầu trang kèm avatar mèo Rù Rì */}
        <a
          href="#top"
          onClick={() => setMobileMenuOpen(false)}
          title="Về đầu góc nhỏ của Rù Rì"
          className="group flex items-center gap-1.5 sm:gap-2 rounded-full bg-ruri-mint px-2 sm:px-2.5 py-1 text-ink border-2 border-ink hover:-rotate-2 transition-transform shrink-0"
        >
          <img
            src="/images/ruri_avatar.png"
            alt="Mèo Rù Rì"
            className="h-6 w-6 sm:h-7 sm:w-7 rounded-full object-cover border border-ink"
          />
          <span className="font-hand text-sm sm:text-base font-bold tracking-tight pr-0.5 sm:pr-1 whitespace-nowrap">
            Rù Rì
          </span>
        </a>

        {/* Liên kết neo nhanh trên màn hình rộng */}
        <div className="hidden md:flex items-center gap-1 text-sm font-semibold px-1">
          {NAV_LINKS.filter((l) => l.href !== '#faq').map((link) => (
            <a
              key={link.href}
              href={link.href}
              className="rounded-full px-3 py-1.5 text-stickerHalo/90 hover:bg-white/10 hover:text-ruri-butter transition-colors whitespace-nowrap"
            >
              {link.label}
            </a>
          ))}
        </div>

        {/* Nút Hỗ trợ khẩn cấp 24/7 (Quy tắc bất biến R3 - không cần đăng nhập) */}
        <button
          type="button"
          onClick={() => {
            setMobileMenuOpen(false);
            onOpenSafetyModal();
          }}
          title="Đường dây nóng Hỗ trợ an toàn 24/7 (115 / 111)"
          className="flex items-center gap-1 sm:gap-1.5 rounded-full bg-[#ff9c94] px-2.5 sm:px-3 py-1.5 text-xs sm:text-sm font-bold text-ink border-2 border-ink hover:scale-105 active:scale-95 transition-transform whitespace-nowrap shrink-0"
        >
          <PhoneCall className="h-3.5 w-3.5 stroke-[2.5] shrink-0" />
          <span>SOS 115/111</span>
        </button>

        {/* Nút mở nhanh Web App Sinh viên */}
        <button
          type="button"
          onClick={onLaunchStudentApp}
          className="hidden sm:inline-flex items-center gap-1.5 rounded-full bg-ruri-coral px-3.5 py-1.5 text-sm font-bold text-ink border-2 border-ink hover:-rotate-1 hover:brightness-105 active:scale-95 transition-all whitespace-nowrap shrink-0"
        >
          <Sparkles className="h-3.5 w-3.5 stroke-[2.5]" />
          <span>Tâm sự ngay</span>
        </button>

        {/* Nút Đổi Sáng / Đêm giống Memodory */}
        <button
          type="button"
          onClick={onToggleTheme}
          aria-label={isDark ? 'Chuyển sang giao diện Sáng ấm áp' : 'Chuyển sang giao diện Đêm dịu mắt'}
          title={isDark ? 'Đổi sang chế độ Sáng' : 'Đổi sang chế độ Đêm'}
          className="flex h-8 w-8 sm:h-9 sm:w-9 items-center justify-center rounded-full bg-[#252b42] text-ruri-butter border-2 border-stickerHalo/80 hover:rotate-12 active:scale-90 transition-transform shrink-0"
        >
          {isDark ? <Sun className="h-4 w-4" /> : <Moon className="h-4 w-4" />}
        </button>

        {/* Nút Menu điều hướng nhanh trên điện thoại (< md) */}
        <button
          type="button"
          onClick={() => setMobileMenuOpen((v) => !v)}
          aria-expanded={mobileMenuOpen}
          aria-label={mobileMenuOpen ? 'Đóng menu điều hướng' : 'Mở menu điều hướng'}
          className="flex md:hidden h-8 w-8 items-center justify-center rounded-full bg-ruri-butter text-ink border-2 border-ink active:scale-90 transition-transform shrink-0"
        >
          {mobileMenuOpen ? <X className="h-4 w-4 stroke-[2.6]" /> : <Menu className="h-4 w-4 stroke-[2.6]" />}
        </button>
      </nav>

      {/* Trình đơn thả xuống gọn đẹp trên điện thoại */}
      {mobileMenuOpen && (
        <>
          <div
            aria-hidden="true"
            onClick={() => setMobileMenuOpen(false)}
            className="fixed inset-0 -z-10 bg-black/30 pointer-events-auto md:hidden"
          />
          <div className="pointer-events-auto md:hidden mt-2.5 w-full max-w-xs rounded-[1.5rem] bg-cream dark:bg-ruri-nightCard border-[2.5px] border-ink dark:border-stickerHalo shadow-[0_14px_30px_rgba(0,0,0,0.28)] p-3.5 space-y-2.5">
            <div className="grid grid-cols-2 gap-2">
              {NAV_LINKS.map((link) => (
                <a
                  key={link.href}
                  href={link.href}
                  onClick={() => setMobileMenuOpen(false)}
                  className="rounded-2xl bg-warmSand dark:bg-[#242c46] px-3 py-2.5 text-center font-hand text-base text-ink dark:text-stickerHalo border-2 border-ink dark:border-stickerHalo/70 active:scale-95 transition-transform"
                >
                  {link.label}
                </a>
              ))}
            </div>
            <button
              type="button"
              onClick={() => {
                setMobileMenuOpen(false);
                onLaunchStudentApp();
              }}
              className="sticker-pill w-full inline-flex items-center justify-center gap-2 rounded-full bg-ruri-coral px-4 py-2.5 font-hand text-lg text-ink"
            >
              <Sparkles className="h-4 w-4 stroke-[2.5]" />
              <span>Trò chuyện ẩn danh ngay</span>
            </button>
          </div>
        </>
      )}
    </header>
  );
};
