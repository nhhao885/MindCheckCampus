import React from 'react';
import { Moon, PhoneCall, Sparkles, Sun } from 'lucide-react';

interface FloatingNavbarProps {
  isDark: boolean;
  onToggleTheme: () => void;
  onOpenSafetyModal: () => void;
  onLaunchStudentApp: () => void;
}

export const FloatingNavbar: React.FC<FloatingNavbarProps> = ({
  isDark,
  onToggleTheme,
  onOpenSafetyModal,
  onLaunchStudentApp,
}) => {
  return (
    <header className="fixed top-3.5 inset-x-0 z-50 flex justify-center px-3 pointer-events-none">
      <nav
        aria-label="Điều hướng chính"
        className="pointer-events-auto flex items-center gap-1.5 sm:gap-2.5 rounded-full bg-ink px-2.5 py-1.5 text-stickerHalo border-[2.5px] border-stickerHalo shadow-[0_10px_28px_rgba(0,0,0,0.28)]"
      >
        {/* Nút về đầu trang kèm avatar mèo Rù Rì */}
        <a
          href="#top"
          title="Về đầu góc nhỏ của Rù Rì"
          className="group flex items-center gap-2 rounded-full bg-ruri-mint px-2.5 py-1 text-ink border-2 border-ink hover:-rotate-2 transition-transform"
        >
          <img
            src="/images/ruri_avatar.png"
            alt="Mèo Rù Rì"
            className="h-7 w-7 rounded-full object-cover border border-ink"
          />
          <span className="font-hand text-base font-bold tracking-tight pr-1">
            Rù Rì
          </span>
        </a>

        {/* Liên kết neo nhanh trên màn hình rộng */}
        <div className="hidden md:flex items-center gap-1 text-sm font-semibold px-1">
          <a
            href="#stickers"
            className="rounded-full px-3 py-1.5 text-stickerHalo/90 hover:bg-white/10 hover:text-ruri-butter transition-colors"
          >
            20 biểu cảm
          </a>
          <a
            href="#features"
            className="rounded-full px-3 py-1.5 text-stickerHalo/90 hover:bg-white/10 hover:text-ruri-butter transition-colors"
          >
            Tính năng
          </a>
          <a
            href="#privacy"
            className="rounded-full px-3 py-1.5 text-stickerHalo/90 hover:bg-white/10 hover:text-ruri-butter transition-colors"
          >
            Ẩn danh
          </a>
          <a
            href="#campus"
            className="rounded-full px-3 py-1.5 text-stickerHalo/90 hover:bg-white/10 hover:text-ruri-butter transition-colors"
          >
            Nhà trường
          </a>
        </div>

        {/* Nút Hỗ trợ khẩn cấp 24/7 (Quy tắc bất biến R3 - không cần đăng nhập) */}
        <button
          type="button"
          onClick={onOpenSafetyModal}
          title="Đường dây nóng Hỗ trợ an toàn 24/7 (115 / 111)"
          className="flex items-center gap-1.5 rounded-full bg-[#ff9c94] px-3 py-1.5 text-xs sm:text-sm font-bold text-ink border-2 border-ink hover:scale-105 active:scale-95 transition-transform"
        >
          <PhoneCall className="h-3.5 w-3.5 stroke-[2.5]" />
          <span>SOS 115/111</span>
        </button>

        {/* Nút mở nhanh Web App Sinh viên */}
        <button
          type="button"
          onClick={onLaunchStudentApp}
          className="hidden sm:inline-flex items-center gap-1.5 rounded-full bg-ruri-coral px-3.5 py-1.5 text-sm font-bold text-ink border-2 border-ink hover:-rotate-1 hover:brightness-105 active:scale-95 transition-all"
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
          className="flex h-9 w-9 items-center justify-center rounded-full bg-[#252b42] text-ruri-butter border-2 border-stickerHalo/80 hover:rotate-12 active:scale-90 transition-transform"
        >
          {isDark ? <Sun className="h-4 w-4" /> : <Moon className="h-4 w-4" />}
        </button>
      </nav>
    </header>
  );
};
