import React, { useEffect, useState } from 'react';

export const SparkleStar: React.FC<{
  className?: string;
  fill?: string;
  size?: number;
}> = ({ className = '', fill = '#ffd93b', size = 26 }) => (
  <svg
    width={size}
    height={size}
    viewBox="0 0 32 32"
    fill="none"
    aria-hidden="true"
    className={className}
  >
    <path
      d="M16 2.5L19.4 12.1L29 15.5L19.4 18.9L16 28.5L12.6 18.9L3 15.5L12.6 12.1L16 2.5Z"
      fill={fill}
      stroke="#1b1b1b"
      strokeWidth="2.4"
      strokeLinejoin="round"
    />
  </svg>
);

export const HandDrawnArrow: React.FC<{
  className?: string;
  flip?: boolean;
}> = ({ className = '', flip = false }) => (
  <svg
    width="68"
    height="44"
    viewBox="0 0 68 44"
    fill="none"
    aria-hidden="true"
    className={`${flip ? '-scale-x-100' : ''} ${className}`}
  >
    <path
      d="M6 10C21 4 42 8 53 28"
      stroke="currentColor"
      strokeWidth="2.8"
      strokeLinecap="round"
      strokeDasharray="1 0"
    />
    <path
      d="M42 27L55 30L56 17"
      stroke="currentColor"
      strokeWidth="2.8"
      strokeLinecap="round"
      strokeLinejoin="round"
    />
  </svg>
);

export const SpeechBubble: React.FC<{
  children: React.ReactNode;
  bgClass?: string;
  className?: string;
  tailSide?: 'left' | 'bottom' | 'right' | 'none';
}> = ({ children, bgClass = 'bg-white', className = '', tailSide = 'bottom' }) => (
  <div
    className={`relative inline-block rounded-2xl px-4 py-2.5 text-ink sticker-pill font-hand text-base sm:text-lg leading-snug ${bgClass} ${className}`}
  >
    {children}
    {tailSide === 'bottom' && (
      <span
        aria-hidden="true"
        className={`absolute -bottom-2.5 left-7 h-4 w-4 rotate-45 border-b-[2.5px] border-r-[2.5px] border-ink ${bgClass}`}
      />
    )}
    {tailSide === 'left' && (
      <span
        aria-hidden="true"
        className={`absolute -left-2.5 top-1/2 -translate-y-1/2 h-4 w-4 rotate-45 border-b-[2.5px] border-l-[2.5px] border-ink ${bgClass}`}
      />
    )}
  </div>
);

export const WavyButterDivider: React.FC<{ fill?: string }> = ({ fill = '#ffe680' }) => (
  <div className="w-full overflow-hidden leading-none select-none pointer-events-none -mb-1">
    <svg
      viewBox="0 0 1440 84"
      fill="none"
      xmlns="http://www.w3.org/2000/svg"
      className="w-full h-12 sm:h-20"
      preserveAspectRatio="none"
    >
      <path
        d="M0 38C120 12 240 64 360 42C480 20 600 4 720 28C840 52 960 66 1080 38C1200 10 1320 24 1440 44V84H0V38Z"
        fill={fill}
      />
      <path
        d="M0 38C120 12 240 64 360 42C480 20 600 4 720 28C840 52 960 66 1080 38C1200 10 1320 24 1440 44"
        stroke="#1b1b1b"
        strokeWidth="3"
        strokeLinecap="round"
      />
    </svg>
  </div>
);

const STATIONS = [
  { threshold: 0, label: 'Giảng đường' },
  { threshold: 0.16, label: '20 biểu cảm' },
  { threshold: 0.34, label: '5 việc Rù Rì lo' },
  { threshold: 0.66, label: 'Hộp bí mật' },
  { threshold: 0.8, label: 'Cổng trường' },
  { threshold: 0.92, label: 'Đệm ấm' },
];

export const ScrollCalmGauge: React.FC = () => {
  const [progress, setProgress] = useState(0);

  useEffect(() => {
    const updateScroll = () => {
      const docHeight = document.documentElement.scrollHeight - window.innerHeight;
      if (docHeight <= 0) {
        setProgress(0);
        return;
      }
      const next = Math.min(1, Math.max(0, window.scrollY / docHeight));
      setProgress(next);
    };
    updateScroll();
    window.addEventListener('scroll', updateScroll, { passive: true });
    window.addEventListener('resize', updateScroll);
    return () => {
      window.removeEventListener('scroll', updateScroll);
      window.removeEventListener('resize', updateScroll);
    };
  }, []);

  const currentStation =
    [...STATIONS].reverse().find((s) => progress >= s.threshold)?.label ?? STATIONS[0].label;

  return (
    <aside
      aria-label="Thước đo hành trình bình yên"
      className="fixed right-3 top-1/2 -translate-y-1/2 z-30 hidden xl:flex flex-col items-end pointer-events-none select-none"
    >
      <div className="relative h-64 flex items-center">
        {/* Đường kẻ đứt đoạn giống thước đo độ sâu của Memodory */}
        <div className="h-full border-r-[2.5px] border-dashed border-ink/35 dark:border-stickerHalo/40 mr-2.5" />

        {/* Con chạy vị trí hiện tại */}
        <div
          style={{ top: `calc(${Math.round(progress * 84)}% )` }}
          className="absolute right-0 flex items-center gap-2 transition-all duration-150"
        >
          <span className="rounded-full bg-white/95 dark:bg-ruri-nightCard px-2.5 py-0.5 text-xs font-bold text-ink dark:text-stickerHalo border-2 border-ink dark:border-stickerHalo whitespace-nowrap shadow-sm">
            {currentStation}
          </span>
          <span className="h-8 w-3.5 rounded-full bg-ruri-coral border-2 border-ink shadow-[0_0_0_2px_#fff4dc]" />
        </div>
      </div>
    </aside>
  );
};
