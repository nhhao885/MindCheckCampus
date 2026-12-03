import React, { useEffect, useMemo, useRef, useState } from 'react';
import {
  Calendar,
  Check,
  HeartHandshake,
  Maximize2,
  Minimize2,
  MoonStar,
  PhoneCall,
  ShieldCheck,
  Sparkles,
} from 'lucide-react';
import { QRCodeSVG } from 'qrcode.react';
import { RURI_STICKERS } from '../data/ruriLandingData';

const LANDING_QR_URL = 'https://mind-check-campus.vercel.app';

const STAGE_WIDTH = 1920;
const STAGE_HEIGHT = 1080;

interface LedSceneConfig {
  id: string;
  durationMs: number;
  label: string;
  accentHex: string;
  qrStickerFile: string;
  qrTag: string;
}

const LED_SCENES: LedSceneConfig[] = [
  {
    id: 'welcome',
    durationMs: 7500,
    label: 'Góc nhỏ chữa lành',
    accentHex: '#c9f2e3',
    qrStickerFile: 'Ru-ri_01_Nhay-mat.gif',
    qrTag: 'Quét thử ngay nha!',
  },
  {
    id: 'chat',
    durationMs: 7000,
    label: 'Trò chuyện ẩn danh AI',
    accentHex: '#a8dcff',
    qrStickerFile: 'Ru-ri_19_Chup-anh.gif',
    qrTag: 'Tâm sự ẩn danh 24/7',
  },
  {
    id: 'breathing',
    durationMs: 7000,
    label: 'Check-in & Thở 4-4-4-4',
    accentHex: '#ffc0d6',
    qrStickerFile: 'Ru-ri_09_Nham-nhi-tra.gif',
    qrTag: 'Thở dịu cùng Rù Rì',
  },
  {
    id: 'screening',
    durationMs: 6500,
    label: 'Sàng lọc tự nguyện',
    accentHex: '#ffe680',
    qrStickerFile: 'Ru-ri_16_Kinh-lup.gif',
    qrTag: 'GAD-7 · PHQ-9 · DASS-21',
  },
  {
    id: 'calendar_counselor',
    durationMs: 7000,
    label: 'Lịch học & Tư vấn viên',
    accentHex: '#c9f2b8',
    qrStickerFile: 'Ru-ri_17_Nay-y-tuong.gif',
    qrTag: 'An toàn & Riêng tư',
  },
  {
    id: 'stickers_parade',
    durationMs: 7500,
    label: '20 biểu cảm Rù Rì',
    accentHex: '#dcd3ff',
    qrStickerFile: 'Ru-ri_20_Kinh-ram.gif',
    qrTag: 'Ghé chơi với Rù Rì!',
  },
];

const HEADER_QUOTES = [
  '✨ Mệt lúc nào thì ghé, có Rù Rì đợi bạn rồi',
  '✨ Không cần MSSV · Trò chuyện ẩn danh 100%',
  '🌙 Hít sâu 4 giây · Giữ 4 giây · Thở ra thật êm nhé',
  '💛 Định hướng CBT · Không chẩn đoán · An toàn 115 / 111',
  '🌱 Đi chậm một chút cũng vẫn là đang tiến về phía trước!',
  '🍵 Hôm nay bạn đã cố gắng nhiều rồi, nhớ uống nước ấm nha!',
  '🌙 Deadline dài mấy cũng không quan trọng bằng giấc ngủ tối nay!',
];

const BREATH_CYCLE = [
  { label: 'Hít vào thật êm...', secs: 4, scale: 1.15, color: '#c9f2e3' },
  { label: 'Giữ nhịp nhẹ nhàng...', secs: 4, scale: 1.15, color: '#ffe680' },
  { label: 'Thở ra chậm rãi...', secs: 4, scale: 0.88, color: '#a8dcff' },
  { label: 'Thả lỏng hai vai...', secs: 4, scale: 0.88, color: '#ffc0d6' },
];

/**
 * 60fps Healing Night Sky Canvas:
 * - Soft breathing pastel aurora nebulae
 * - 115 twinkling stars & 4-point sparkles
 * - Rising glowing pastel fireflies
 * - Gentle shooting stars across the upper night sky
 */
const NightSkyCanvas: React.FC = () => {
  const canvasRef = useRef<HTMLCanvasElement | null>(null);

  useEffect(() => {
    const canvas = canvasRef.current;
    if (!canvas) return;
    const ctx = canvas.getContext('2d');
    if (!ctx) return;

    canvas.width = STAGE_WIDTH;
    canvas.height = STAGE_HEIGHT;

    const stars = Array.from({ length: 115 }, (_, i) => ({
      x: ((i * 197.3) % STAGE_WIDTH) + (i % 7) * 5,
      y: ((i * 93.7) % (STAGE_HEIGHT * 0.88)),
      r: (i % 4 === 0 ? 2.6 : 1.2) + (i % 3) * 0.55,
      sparkle: i % 7 === 0,
      phase: i * 0.85,
      speed: 0.8 + (i % 5) * 0.35,
      color: ['#fff4dc', '#c9f2e3', '#ffe680', '#ffc0d6', '#a8dcff'][i % 5],
    }));

    const fireflies = Array.from({ length: 34 }, (_, i) => ({
      x: (i * 173.1) % STAGE_WIDTH,
      y: (i * 119.3) % STAGE_HEIGHT,
      vx: ((i % 2 === 0 ? 1 : -1) * (10 + (i % 4) * 5)) / 60,
      vy: -(12 + (i % 5) * 5) / 60,
      r: 3 + (i % 4) * 1.4,
      phase: i * 1.1,
      color: ['#c9f2e3', '#ffe680', '#ffc0d6', '#a8dcff', '#dcd3ff'][i % 5],
    }));

    let shootingStar = {
      active: false,
      x: 320,
      y: 120,
      vx: 16,
      vy: 6.2,
      life: 0,
      maxLife: 48,
      nextSpawnAt: 2.2,
    };

    let rafId = 0;
    const startMs = performance.now();

    const drawFourPointStar = (
      x: number,
      y: number,
      size: number,
      alpha: number,
      color: string,
    ) => {
      ctx.save();
      ctx.globalAlpha = alpha;
      ctx.fillStyle = color;
      ctx.beginPath();
      ctx.moveTo(x, y - size);
      ctx.quadraticCurveTo(x + size * 0.16, y - size * 0.16, x + size, y);
      ctx.quadraticCurveTo(x + size * 0.16, y + size * 0.16, x, y + size);
      ctx.quadraticCurveTo(x - size * 0.16, y + size * 0.16, x - size, y);
      ctx.quadraticCurveTo(x - size * 0.16, y - size * 0.16, x, y - size);
      ctx.closePath();
      ctx.fill();
      ctx.restore();
    };

    const render = (now: number) => {
      const t = (now - startMs) / 1000;

      // 1. Deep twilight healing sky base
      const skyGrad = ctx.createLinearGradient(0, 0, STAGE_WIDTH * 0.35, STAGE_HEIGHT);
      skyGrad.addColorStop(0, '#090f24');
      skyGrad.addColorStop(0.5, '#121b3b');
      skyGrad.addColorStop(1, '#0d152e');
      ctx.fillStyle = skyGrad;
      ctx.fillRect(0, 0, STAGE_WIDTH, STAGE_HEIGHT);

      // 2. Soft breathing pastel aurora nebulae
      const nebulae = [
        {
          x: 380 + Math.sin(t * 0.28) * 90,
          y: 260 + Math.cos(t * 0.22) * 50,
          r: 460,
          c: 'rgba(130, 238, 209, 0.13)',
        },
        {
          x: 1180 + Math.cos(t * 0.24) * 100,
          y: 340 + Math.sin(t * 0.3) * 60,
          r: 500,
          c: 'rgba(196, 178, 255, 0.12)',
        },
        {
          x: 1580 + Math.sin(t * 0.2) * 60,
          y: 660 + Math.cos(t * 0.26) * 55,
          r: 440,
          c: 'rgba(255, 224, 130, 0.11)',
        },
        {
          x: 680 + Math.cos(t * 0.19) * 80,
          y: 840 + Math.sin(t * 0.25) * 45,
          r: 420,
          c: 'rgba(255, 176, 206, 0.10)',
        },
      ];
      for (const n of nebulae) {
        const g = ctx.createRadialGradient(n.x, n.y, 10, n.x, n.y, n.r);
        g.addColorStop(0, n.c);
        g.addColorStop(1, 'rgba(9, 15, 36, 0)');
        ctx.fillStyle = g;
        ctx.fillRect(n.x - n.r, n.y - n.r, n.r * 2, n.r * 2);
      }

      // 3. Soft glowing crescent moon in upper-left background
      ctx.save();
      const moonX = 160;
      const moonY = 175 + Math.sin(t * 0.5) * 6;
      const moonGlow = ctx.createRadialGradient(moonX, moonY, 18, moonX, moonY, 165);
      moonGlow.addColorStop(0, 'rgba(255, 238, 168, 0.24)');
      moonGlow.addColorStop(1, 'rgba(255, 238, 168, 0)');
      ctx.fillStyle = moonGlow;
      ctx.beginPath();
      ctx.arc(moonX, moonY, 165, 0, Math.PI * 2);
      ctx.fill();
      ctx.restore();

      // 4. Twinkling stars & 4-point sparkles
      for (const s of stars) {
        const alpha = 0.24 + 0.72 * (0.5 + 0.5 * Math.sin(t * s.speed + s.phase));
        if (s.sparkle) {
          drawFourPointStar(s.x, s.y, s.r * 3.1, alpha, s.color);
        } else {
          ctx.save();
          ctx.globalAlpha = alpha;
          ctx.fillStyle = s.color;
          ctx.beginPath();
          ctx.arc(s.x, s.y, s.r, 0, Math.PI * 2);
          ctx.fill();
          ctx.restore();
        }
      }

      // 5. Floating pastel fireflies
      for (const f of fireflies) {
        f.x += f.vx + Math.sin(t * 1.1 + f.phase) * 0.22;
        f.y += f.vy;
        if (f.y < -30) {
          f.y = STAGE_HEIGHT + 24;
          f.x = (f.x + 211) % STAGE_WIDTH;
        }
        if (f.x < -30) f.x = STAGE_WIDTH + 20;
        if (f.x > STAGE_WIDTH + 30) f.x = -20;

        const glowAlpha = 0.35 + 0.55 * (0.5 + 0.5 * Math.sin(t * 2.1 + f.phase));
        const g = ctx.createRadialGradient(f.x, f.y, 0.5, f.x, f.y, f.r * 5.2);
        g.addColorStop(0, f.color);
        g.addColorStop(1, 'rgba(255,255,255,0)');
        ctx.save();
        ctx.globalAlpha = glowAlpha * 0.65;
        ctx.fillStyle = g;
        ctx.beginPath();
        ctx.arc(f.x, f.y, f.r * 5.2, 0, Math.PI * 2);
        ctx.fill();

        ctx.globalAlpha = glowAlpha;
        ctx.fillStyle = '#fffaf0';
        ctx.beginPath();
        ctx.arc(f.x, f.y, f.r * 0.75, 0, Math.PI * 2);
        ctx.fill();
        ctx.restore();
      }

      // 6. Gentle shooting star every ~4.5 seconds
      if (!shootingStar.active && t >= shootingStar.nextSpawnAt) {
        shootingStar = {
          active: true,
          x: 220 + ((Math.floor(t * 73) * 199) % 1050),
          y: 70 + ((Math.floor(t * 31) * 47) % 210),
          vx: 15.5,
          vy: 5.4,
          life: 0,
          maxLife: 44,
          nextSpawnAt: t + 4.8,
        };
      }
      if (shootingStar.active) {
        shootingStar.x += shootingStar.vx;
        shootingStar.y += shootingStar.vy;
        shootingStar.life += 1;
        const p = 1 - shootingStar.life / shootingStar.maxLife;
        if (p <= 0) {
          shootingStar.active = false;
        } else {
          const tailX = shootingStar.x - shootingStar.vx * 8;
          const tailY = shootingStar.y - shootingStar.vy * 8;
          const sg = ctx.createLinearGradient(shootingStar.x, shootingStar.y, tailX, tailY);
          sg.addColorStop(0, `rgba(255, 246, 200, ${0.9 * p})`);
          sg.addColorStop(0.5, `rgba(201, 242, 227, ${0.45 * p})`);
          sg.addColorStop(1, 'rgba(201, 242, 227, 0)');
          ctx.save();
          ctx.strokeStyle = sg;
          ctx.lineWidth = 3.5;
          ctx.lineCap = 'round';
          ctx.beginPath();
          ctx.moveTo(shootingStar.x, shootingStar.y);
          ctx.lineTo(tailX, tailY);
          ctx.stroke();
          ctx.restore();
        }
      }

      rafId = window.requestAnimationFrame(render);
    };

    rafId = window.requestAnimationFrame(render);
    return () => window.cancelAnimationFrame(rafId);
  }, []);

  return (
    <canvas
      ref={canvasRef}
      aria-hidden="true"
      className="absolute inset-0 h-full w-full pointer-events-none"
    />
  );
};

export const LedStageVisual: React.FC = () => {
  const [scale, setScale] = useState(1);
  const [sceneIdx, setSceneIdx] = useState(0);
  const [sceneProgress, setSceneProgress] = useState(0);
  const [quoteIdx, setQuoteIdx] = useState(0);
  const [breathIdx, setBreathIdx] = useState(0);
  const [breathSec, setBreathSec] = useState(4);
  const [highlightMoodIdx, setHighlightMoodIdx] = useState(3);
  const [isFullscreen, setIsFullscreen] = useState(false);
  const [showControls, setShowControls] = useState(false);

  const activeScene = LED_SCENES[sceneIdx];

  // Fit 1920x1080 virtual stage mathematically to any viewport / 4K LED screen
  useEffect(() => {
    const updateScale = () => {
      const s = Math.min(window.innerWidth / STAGE_WIDTH, window.innerHeight / STAGE_HEIGHT);
      setScale(s);
    };
    updateScale();
    window.addEventListener('resize', updateScale);
    return () => window.removeEventListener('resize', updateScale);
  }, []);

  // Fullscreen change listener & subtle F key shortcut
  useEffect(() => {
    const onFsChange = () => setIsFullscreen(Boolean(document.fullscreenElement));
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'f' || e.key === 'F') {
        if (!document.fullscreenElement) {
          document.documentElement.requestFullscreen?.().catch(() => {});
        } else {
          document.exitFullscreen?.().catch(() => {});
        }
      }
    };
    document.addEventListener('fullscreenchange', onFsChange);
    window.addEventListener('keydown', onKeyDown);
    return () => {
      document.removeEventListener('fullscreenchange', onFsChange);
      window.removeEventListener('keydown', onKeyDown);
    };
  }, []);

  // Hide mouse cursor & subtle fullscreen pill after 2.5s of inactivity for pure LED stage output
  useEffect(() => {
    let hideTimer: number | undefined;
    const onActivity = () => {
      setShowControls(true);
      if (hideTimer) window.clearTimeout(hideTimer);
      hideTimer = window.setTimeout(() => setShowControls(false), 2500);
    };
    window.addEventListener('mousemove', onActivity);
    window.addEventListener('touchstart', onActivity);
    return () => {
      if (hideTimer) window.clearTimeout(hideTimer);
      window.removeEventListener('mousemove', onActivity);
      window.removeEventListener('touchstart', onActivity);
    };
  }, []);

  // Smooth hands-free scene auto-loop + live progress bar
  useEffect(() => {
    const duration = LED_SCENES[sceneIdx].durationMs;
    const startedAt = performance.now();
    let rafId = 0;

    const tick = (now: number) => {
      const elapsed = now - startedAt;
      const ratio = Math.min(1, elapsed / duration);
      setSceneProgress(ratio);
      if (elapsed >= duration) {
        setSceneIdx((prev) => (prev + 1) % LED_SCENES.length);
        return;
      }
      rafId = window.requestAnimationFrame(tick);
    };
    rafId = window.requestAnimationFrame(tick);
    return () => window.cancelAnimationFrame(rafId);
  }, [sceneIdx]);

  // Rotate top healing quote gently every 5.5s
  useEffect(() => {
    const timer = window.setInterval(() => {
      setQuoteIdx((prev) => (prev + 1) % HEADER_QUOTES.length);
    }, 5500);
    return () => window.clearInterval(timer);
  }, []);

  // Live 4-4-4-4 box-breathing clock + gentle mood highlight sweep
  useEffect(() => {
    const timer = window.setInterval(() => {
      setBreathSec((prev) => {
        if (prev > 1) return prev - 1;
        setBreathIdx((b) => (b + 1) % BREATH_CYCLE.length);
        return 4;
      });
      setHighlightMoodIdx((m) => (m + 1) % 5);
    }, 1000);
    return () => window.clearInterval(timer);
  }, []);

  const marqueeItems = useMemo(() => [...RURI_STICKERS, ...RURI_STICKERS], []);
  const showcaseStickers = useMemo(() => RURI_STICKERS.slice(0, 10), []);

  const toggleFullscreen = () => {
    if (!document.fullscreenElement) {
      document.documentElement.requestFullscreen?.().catch(() => {});
    } else {
      document.exitFullscreen?.().catch(() => {});
    }
  };

  const breathPhase = BREATH_CYCLE[breathIdx];

  return (
    <div
      className={`fixed inset-0 overflow-hidden bg-[#080d1e] flex items-center justify-center select-none ${
        showControls ? '' : 'cursor-none'
      }`}
    >
      {/* 16:9 Fixed 1920x1080 Virtual Stage scaled mathematically to fill any LED display */}
      <div
        style={{
          width: `${STAGE_WIDTH}px`,
          height: `${STAGE_HEIGHT}px`,
          transform: `scale(${scale})`,
          transformOrigin: 'center center',
        }}
        className="relative shrink-0 overflow-hidden text-[#fff4dc]"
      >
        {/* LAYER 1: 60fps Animated Night Sky Canvas */}
        <NightSkyCanvas />

        {/* LAYER 2: Stage Frame Content */}
        <div className="relative z-10 flex h-full w-full flex-col justify-between">
          {/* TOP STAGE BAR */}
          <header className="flex items-center justify-between px-12 pt-8 pb-3">
            {/* Brand Pill */}
            <div className="flex items-center gap-4">
              <div className="relative h-16 w-16 rounded-full bg-ruri-mint p-1 border-[3px] border-[#fff4dc] shadow-[0_0_24px_rgba(201,242,227,0.45)]">
                <img
                  src="/images/ruri_avatar.png"
                  alt="Mèo Rù Rì"
                  className="h-full w-full rounded-full object-cover"
                />
              </div>
              <div>
                <div className="flex items-center gap-3">
                  <span className="font-hand text-4xl tracking-tight text-[#fff4dc] drop-shadow-[0_2px_12px_rgba(201,242,227,0.3)]">
                    MindCheck Campus
                  </span>
                  <span className="rounded-full bg-ruri-butter px-3.5 py-1 text-sm font-extrabold text-ink border-2 border-ink">
                    &amp; Mèo Rù Rì
                  </span>
                </div>
                <p className="text-base font-semibold text-ruri-mint/90 mt-0.5">
                  Trạm dừng chăm sóc sức khỏe tinh thần ẩn danh dành cho Sinh viên
                </p>
              </div>
            </div>

            {/* Rotating Healing Ticker Pill */}
            <div className="flex items-center gap-4">
              <div
                key={quoteIdx}
                className="led-scene-enter rounded-full bg-[#1a2447]/85 border-2 border-ruri-mint/50 px-6 py-2.5 text-lg font-bold text-[#fff4dc] shadow-[0_0_24px_rgba(168,220,255,0.2)] max-w-[680px] truncate"
              >
                {HEADER_QUOTES[quoteIdx]}
              </div>

              <div className="flex items-center gap-2.5 rounded-full bg-[#1a2447]/90 border-2 border-ruri-butter/60 px-4 py-2 text-base font-extrabold text-ruri-butter">
                <MoonStar className="h-5 w-5" />
                <span>
                  0{sceneIdx + 1} / 0{LED_SCENES.length}
                </span>
              </div>
            </div>
          </header>

          {/* MAIN STAGE AREA: Left Dynamic Showcase + Right Persistent Glowing QR Anchor */}
          <div className="flex flex-1 items-center gap-10 px-12 py-3 min-h-0">
            {/* LEFT-CENTER DYNAMIC SCENE CANVAS */}
            <div className="flex-1 h-full flex flex-col justify-center min-w-0">
              <div key={activeScene.id} className="led-scene-enter w-full">
                {/* SCENE 0: WELCOME HERO */}
                {activeScene.id === 'welcome' && (
                  <div className="space-y-7">
                    <div className="flex items-center gap-7">
                      <div className="relative shrink-0">
                        <div className="absolute -inset-5 rounded-full bg-ruri-mint/25 blur-2xl" />
                        <img
                          src="/stickers/Ru-ri_01_Nhay-mat.gif"
                          alt="Mèo Rù Rì nháy mắt chào hội trường"
                          className="relative h-56 w-56 object-contain led-sticker-glow led-float-slow"
                        />
                        <span className="absolute -bottom-1 -right-2 rounded-full bg-ruri-butter px-4 py-1 font-hand text-2xl font-bold text-ink border-[3px] border-ink rotate-6 shadow-lg">
                          Meow~ 🐾
                        </span>
                      </div>

                      <div className="space-y-4">
                        <div className="inline-flex items-center gap-2.5 rounded-full bg-ruri-mint px-5 py-2 text-lg font-extrabold text-ink border-[2.5px] border-ink -rotate-1 shadow-[0_0_24px_rgba(201,242,227,0.45)]">
                          <Sparkles className="h-5 w-5 stroke-[2.5]" />
                          <span>Chào bạn! Hôm nay trên giảng đường có mệt hông?</span>
                        </div>

                        <h1 className="font-hand text-[68px] leading-[1.12] tracking-tight text-[#fff4dc] drop-shadow-[0_6px_26px_rgba(0,0,0,0.45)]">
                          Giảng đường có lúc quay cuồng,{' '}
                          <span className="marker-butter inline-block -rotate-1 px-3">
                            ghé góc nhỏ của Rù Rì
                          </span>{' '}
                          thở một nhịp nha.
                        </h1>
                      </div>
                    </div>

                    {/* 3 Floating Pastel Highlights */}
                    <div className="grid grid-cols-3 gap-5 pt-2">
                      {[
                        {
                          sticker: 'Ru-ri_02_Cuoi-khuc-khich.gif',
                          bg: 'bg-[#1a2548]/90 border-ruri-mint/70',
                          pill: 'bg-ruri-mint',
                          title: 'Ẩn danh ngay tức thì',
                          desc: 'Không cần MSSV hay đăng ký rườm rà — mở lên là tâm sự liền',
                        },
                        {
                          sticker: 'Ru-ri_09_Nham-nhi-tra.gif',
                          bg: 'bg-[#1a2548]/90 border-ruri-butter/70',
                          pill: 'bg-ruri-butter',
                          title: 'Định hướng CBT dịu dàng',
                          desc: 'Trợ lý AI tiếng Việt ấm áp, thở 4-4-4-4 & nhật ký cảm xúc',
                        },
                        {
                          sticker: 'Ru-ri_15_Che-o.gif',
                          bg: 'bg-[#1a2548]/90 border-ruri-pink/70',
                          pill: 'bg-ruri-pink',
                          title: 'An toàn 2 lớp 24/7',
                          desc: 'Không chẩn đoán y khoa · Hotline 115 / 111 & Tư vấn viên trường',
                        },
                      ].map((card) => (
                        <div
                          key={card.title}
                          className={`rounded-[28px] border-[2.5px] ${card.bg} p-5 flex items-center gap-4 shadow-[0_12px_32px_rgba(0,0,0,0.35)]`}
                        >
                          <img
                            src={`/stickers/${card.sticker}`}
                            alt={card.title}
                            className="h-24 w-24 object-contain shrink-0 led-sticker-glow"
                          />
                          <div>
                            <span
                              className={`inline-block rounded-full ${card.pill} px-3 py-0.5 font-hand text-xl font-bold text-ink border-2 border-ink`}
                            >
                              {card.title}
                            </span>
                            <p className="mt-2 text-base font-semibold text-[#fff4dc]/85 leading-snug">
                              {card.desc}
                            </p>
                          </div>
                        </div>
                      ))}
                    </div>
                  </div>
                )}

                {/* SCENE 1: FEATURE 1 — AI COMPANION CHAT & CONSENT F10 */}
                {activeScene.id === 'chat' && (
                  <div className="space-y-6">
                    <div className="flex items-center gap-3">
                      <span className="rounded-full bg-ruri-sky px-5 py-1.5 text-lg font-extrabold text-ink border-2 border-ink">
                        01 · TRÒ CHUYỆN ẨN DANH AI 24/7
                      </span>
                      <span className="rounded-full bg-white/10 border border-ruri-mint/40 px-4 py-1.5 text-base font-bold text-ruri-mint">
                        Đa chủ đề: Học tập · Đời sống · Tâm sự CBT
                      </span>
                    </div>

                    <h2 className="font-hand text-[58px] leading-[1.12] text-[#fff4dc]">
                      Trải lòng tự nhiên —{' '}
                      <span className="marker-mint inline-block px-3">
                        Rù Rì lắng nghe không phán xét
                      </span>
                    </h2>

                    {/* Dark Glass Live Chat Card */}
                    <div className="rounded-[34px] bg-[#162040]/92 border-[3px] border-ruri-sky/65 p-7 space-y-5 shadow-[0_18px_50px_rgba(0,0,0,0.45)]">
                      {/* Student message */}
                      <div className="flex justify-end">
                        <div className="rounded-3xl rounded-tr-sm bg-ruri-coral px-6 py-4 text-ink font-bold text-2xl max-w-[78%] border-2 border-ink shadow-md">
                          “Tuần sau thi 3 môn liền, mình cứ sợ ôn không kịp rồi mất ngủ mãi...”
                        </div>
                      </div>

                      {/* Ruri reply */}
                      <div className="flex items-start gap-5">
                        <img
                          src="/stickers/Ru-ri_15_Che-o.gif"
                          alt="Rù Rì che ô lắng nghe"
                          className="h-32 w-32 object-contain shrink-0 led-sticker-glow"
                        />
                        <div className="flex-1 rounded-3xl rounded-tl-sm bg-[#fffdf5] border-[3px] border-ink p-5 text-ink space-y-2.5">
                          <p className="font-hand text-[28px] leading-snug">
                            Nghe 3 môn dồn một tuần ai cũng thấy ngợp thiệt đó! Mình khoan lo trượt
                            nha — tối nay bạn với Rù Rì chọn đúng 1 chương gọn nhất ôn 25 phút trước
                            thôi, chịu hông? 🐾
                          </p>
                          <div className="inline-block rounded-xl bg-ruri-mintSoft px-3.5 py-1.5 text-base font-bold text-ruri-tealDeep border border-ruri-teal/35">
                            💡 Góc nhìn CBT: Chia nhỏ áp lực thành bước hành động 25 phút khả thi
                          </div>
                        </div>
                      </div>

                      {/* Explicit Consent F10 Card */}
                      <div className="rounded-2xl bg-ruri-butter/95 border-[2.5px] border-dashed border-ink px-5 py-3.5 flex items-center justify-between gap-4 text-ink">
                        <div>
                          <p className="text-sm font-extrabold uppercase tracking-wide text-ink/75">
                            📌 Quy tắc Consent minh bạch (Không bao giờ tích sẵn)
                          </p>
                          <p className="font-hand text-2xl font-bold">
                            “Đề xuất lưu Trí nhớ AI: Tuần sau có kỳ thi 3 môn — bạn có cho phép Rù Rì nhớ không?”
                          </p>
                        </div>
                        <span className="inline-flex items-center gap-2 rounded-full bg-ruri-leaf px-5 py-2 font-hand text-xl font-bold border-2 border-ink shrink-0">
                          <Check className="h-5 w-5 stroke-[3]" />
                          Chỉ lưu khi bạn bấm đồng ý
                        </span>
                      </div>
                    </div>
                  </div>
                )}

                {/* SCENE 2: FEATURE 2 — MOOD CHECK-IN & LIVE 4-4-4-4 BREATHING */}
                {activeScene.id === 'breathing' && (
                  <div className="space-y-6">
                    <span className="inline-block rounded-full bg-ruri-pink px-5 py-1.5 text-lg font-extrabold text-ink border-2 border-ink">
                      02 · NHẬT KÝ CẢM XÚC &amp; THỞ HỘP 4-4-4-4
                    </span>

                    <h2 className="font-hand text-[58px] leading-[1.12] text-[#fff4dc]">
                      Đầu óc căng như dây đàn?{' '}
                      <span className="marker-butter inline-block px-3">
                        Dừng 2 phút thở cùng Rù Rì
                      </span>
                    </h2>

                    <div className="grid grid-cols-12 gap-6 items-stretch">
                      {/* Left: 5 Mood Check-in Pills */}
                      <div className="col-span-6 rounded-[32px] bg-[#162040]/92 border-[3px] border-ruri-pink/60 p-6 flex flex-col justify-between space-y-4">
                        <div className="flex items-center justify-between">
                          <span className="font-hand text-3xl text-ruri-pink">
                            Check-in 5 sắc thái mỗi ngày
                          </span>
                          <img
                            src="/stickers/Ru-ri_14_Tuoi-cay.gif"
                            alt="Rù Rì tưới cây"
                            className="h-20 w-20 object-contain led-sticker-glow"
                          />
                        </div>

                        <div className="space-y-2.5">
                          {[
                            { emoji: '😔', text: 'Căng thẳng / Hơi quá tải', color: 'bg-[#ffb8b1]' },
                            { emoji: '😕', text: 'Mệt mỏi, cần nghỉ xíu', color: 'bg-ruri-peach' },
                            { emoji: '🙂', text: 'Bình thường, ổn định', color: 'bg-ruri-butter' },
                            { emoji: '😊', text: 'Dễ chịu, nhẹ nhõm', color: 'bg-ruri-mint' },
                            { emoji: '🌟', text: 'Rất tích cực & tràn năng lượng', color: 'bg-ruri-leaf' },
                          ].map((m, idx) => {
                            const active = idx === highlightMoodIdx;
                            return (
                              <div
                                key={m.text}
                                className={`rounded-2xl px-4 py-2.5 border-2 flex items-center justify-between transition-all duration-500 ${
                                  active
                                    ? `${m.color} text-ink border-ink scale-[1.03] shadow-[0_0_24px_rgba(201,242,227,0.45)]`
                                    : 'bg-white/10 text-[#fff4dc]/90 border-white/15'
                                }`}
                              >
                                <span className="text-xl font-bold flex items-center gap-3">
                                  <span className="text-2xl">{m.emoji}</span>
                                  <span>{m.text}</span>
                                </span>
                                {active && (
                                  <span className="rounded-full bg-white px-3 py-0.5 text-sm font-extrabold border border-ink">
                                    Hôm nay
                                  </span>
                                )}
                              </div>
                            );
                          })}
                        </div>
                      </div>

                      {/* Right: Live Animated 4-4-4-4 Breathing Orb */}
                      <div className="col-span-6 rounded-[32px] bg-[#162040]/92 border-[3px] border-ruri-mint/65 p-6 flex flex-col items-center justify-center text-center space-y-5">
                        <div className="relative flex items-center justify-center h-56 w-56">
                          <div
                            style={{
                              transform: `scale(${breathPhase.scale})`,
                              backgroundColor: breathPhase.color,
                            }}
                            className="absolute inset-4 rounded-full opacity-25 blur-xl transition-all duration-1000"
                          />
                          <div
                            style={{
                              transform: `scale(${breathPhase.scale})`,
                              backgroundColor: breathPhase.color,
                            }}
                            className="relative h-44 w-44 rounded-[36px] border-[4px] border-ink shadow-[0_0_36px_rgba(201,242,227,0.45)] flex flex-col items-center justify-center text-ink transition-all duration-1000"
                          >
                            <span className="font-hand text-6xl font-bold leading-none">
                              {breathSec}s
                            </span>
                            <span className="text-sm font-extrabold uppercase tracking-wider mt-1">
                              4-4-4-4
                            </span>
                          </div>
                        </div>

                        <div>
                          <p className="font-hand text-4xl text-ruri-butter">
                            {breathPhase.label}
                          </p>
                          <p className="text-lg font-semibold text-[#fff4dc]/80 mt-1">
                            Hít 4s · Giữ 4s · Thở 4s · Nghỉ 4s — kèm Grounding 5-4-3-2-1
                          </p>
                        </div>
                      </div>
                    </div>
                  </div>
                )}

                {/* SCENE 3: FEATURE 3 — VOLUNTARY STANDARDIZED SCREENING */}
                {activeScene.id === 'screening' && (
                  <div className="space-y-6">
                    <span className="inline-block rounded-full bg-ruri-butter px-5 py-1.5 text-lg font-extrabold text-ink border-2 border-ink">
                      03 · SÀNG LỌC TỰ NGUYỆN CHUẨN QUỐC TẾ
                    </span>

                    <div className="flex items-center justify-between gap-6">
                      <h2 className="font-hand text-[58px] leading-[1.12] text-[#fff4dc]">
                        Lắng nghe tín hiệu bên trong{' '}
                        <span className="marker-mint inline-block px-3">
                          khoa học &amp; tôn trọng
                        </span>
                      </h2>
                      <img
                        src="/stickers/Ru-ri_16_Kinh-lup.gif"
                        alt="Rù Rì cầm kính lúp"
                        className="h-32 w-32 object-contain shrink-0 led-sticker-glow"
                      />
                    </div>

                    <div className="grid grid-cols-3 gap-6">
                      {[
                        {
                          code: 'GAD-7',
                          meta: '7 câu · ~2 phút',
                          title: 'Mức độ Lo âu',
                          desc: 'Theo dõi lo lắng, bồn chồn và khó thư giãn trong 14 ngày gần nhất.',
                          bg: 'bg-ruri-sky',
                        },
                        {
                          code: 'PHQ-9',
                          meta: '9 câu · ~3 phút',
                          title: 'Khí sắc & Giấc ngủ',
                          desc: 'Lắng nghe năng lượng học tập, giấc ngủ & cảnh báo an toàn sớm câu 9.',
                          bg: 'bg-ruri-mint',
                        },
                        {
                          code: 'DASS-21',
                          meta: '21 câu · ~5 phút',
                          title: 'Đa chiều 3 thang',
                          desc: 'Đánh giá tổng hợp 3 chiều: Căng thẳng – Lo âu – Trầm cảm học đường.',
                          bg: 'bg-ruri-pink',
                        },
                      ].map((s) => (
                        <div
                          key={s.code}
                          className={`rounded-[30px] ${s.bg} border-[3.5px] border-ink p-6 text-ink space-y-3 shadow-[0_0_0_3px_#fff4dc,0_16px_36px_rgba(0,0,0,0.4)]`}
                        >
                          <div className="flex items-center justify-between">
                            <span className="font-hand text-4xl font-bold">{s.code}</span>
                            <span className="rounded-full bg-white px-3 py-1 text-sm font-extrabold border-2 border-ink">
                              {s.meta}
                            </span>
                          </div>
                          <p className="font-hand text-2xl font-bold">{s.title}</p>
                          <p className="text-lg font-semibold text-ink/85 leading-snug">{s.desc}</p>
                        </div>
                      ))}
                    </div>

                    <div className="rounded-2xl bg-[#1a2548]/95 border-2 border-ruri-butter/60 px-6 py-4 flex items-center justify-between text-xl font-bold text-[#fff4dc]">
                      <span className="flex items-center gap-3">
                        <ShieldCheck className="h-7 w-7 text-ruri-mint shrink-0" />
                        <span>
                          Miễn trừ chẩn đoán y khoa rõ ràng · Chấm điểm chuẩn Rule-based Engine
                        </span>
                      </span>
                      <span className="rounded-full bg-ruri-butter px-4 py-1 text-base font-extrabold text-ink border-2 border-ink shrink-0">
                        100% Tự nguyện
                      </span>
                    </div>
                  </div>
                )}

                {/* SCENE 4: FEATURES 4 & 5 — SMART CALENDAR + COUNSELOR + 2-LAYER SAFETY */}
                {activeScene.id === 'calendar_counselor' && (
                  <div className="space-y-6">
                    <span className="inline-block rounded-full bg-ruri-leaf px-5 py-1.5 text-lg font-extrabold text-ink border-2 border-ink">
                      04 &amp; 05 · LỊCH HỌC THÔNG MINH &amp; TƯ VẤN HỌC ĐƯỜNG
                    </span>

                    <h2 className="font-hand text-[54px] leading-[1.12] text-[#fff4dc]">
                      Việc học gọn gàng ·{' '}
                      <span className="marker-butter inline-block px-3">
                        Kết nối Chuyên gia riêng tư tuyệt đối
                      </span>
                    </h2>

                    <div className="grid grid-cols-12 gap-6">
                      {/* Calendar Card */}
                      <div className="col-span-6 rounded-[32px] bg-[#162040]/92 border-[3px] border-ruri-sky/65 p-6 space-y-4">
                        <div className="flex items-center justify-between">
                          <div className="flex items-center gap-3">
                            <span className="h-12 w-12 rounded-2xl bg-ruri-sky text-ink border-2 border-ink flex items-center justify-center">
                              <Calendar className="h-6 w-6 stroke-[2.5]" />
                            </span>
                            <div>
                              <p className="font-hand text-3xl text-ruri-sky leading-none">
                                Trợ lý Lịch học &amp; Thi cử
                              </p>
                              <p className="text-sm font-bold text-[#fff4dc]/75 mt-1">
                                Tự trích xuất lịch từ chat · Đồng bộ Google Calendar
                              </p>
                            </div>
                          </div>
                          <img
                            src="/stickers/Ru-ri_17_Nay-y-tuong.gif"
                            alt="Rù Rì nảy ý tưởng"
                            className="h-20 w-20 object-contain led-sticker-glow"
                          />
                        </div>

                        <div className="space-y-3">
                          {[
                            { time: 'Thứ 4 · 08:00', title: 'Ôn thi Giải tích chương 3', tag: '📚 Học tập', c: 'bg-ruri-butter' },
                            { time: 'Thứ 5 · 15:30', title: 'Chốt slide Đồ án nhóm', tag: '🚀 Deadline', c: 'bg-ruri-pink' },
                            { time: 'Mỗi tối · 21:45', title: 'Tắt thông báo & Thở dịu 5 phút', tag: '🍵 Tự chăm sóc', c: 'bg-ruri-mint' },
                          ].map((it) => (
                            <div
                              key={it.title}
                              className={`rounded-2xl ${it.c} border-2 border-ink px-4 py-3 text-ink flex items-center justify-between`}
                            >
                              <div>
                                <p className="text-xl font-extrabold leading-tight">{it.title}</p>
                                <p className="text-sm font-bold text-ink/75">{it.time}</p>
                              </div>
                              <span className="rounded-full bg-white px-3 py-1 text-sm font-extrabold border border-ink">
                                {it.tag}
                              </span>
                            </div>
                          ))}
                        </div>
                      </div>

                      {/* Counselor & Safety Card */}
                      <div className="col-span-6 rounded-[32px] bg-[#162040]/92 border-[3px] border-ruri-peach/70 p-6 flex flex-col justify-between space-y-4">
                        <div className="flex items-center justify-between">
                          <div className="flex items-center gap-3">
                            <span className="h-12 w-12 rounded-2xl bg-ruri-peach text-ink border-2 border-ink flex items-center justify-center">
                              <HeartHandshake className="h-6 w-6 stroke-[2.5]" />
                            </span>
                            <div>
                              <p className="font-hand text-3xl text-ruri-peach leading-none">
                                Tư vấn viên &amp; An toàn 2 lớp
                              </p>
                              <p className="text-sm font-bold text-[#fff4dc]/75 mt-1">
                                Gặp trực tiếp tại trường hoặc Google Meet riêng tư
                              </p>
                            </div>
                          </div>
                          <img
                            src="/stickers/Ru-ri_12_Tron-trong-hop.gif"
                            alt="Rù Rì an toàn trong hộp"
                            className="h-20 w-20 object-contain led-sticker-glow"
                          />
                        </div>

                        <div className="rounded-2xl bg-white/10 border border-ruri-mint/45 p-4 text-lg font-bold text-[#fff4dc] leading-snug">
                          🔒 <span className="text-ruri-mint">Cam kết tách biệt 2 lớp dữ liệu:</span>{' '}
                          Lịch sử trò chuyện AI &amp; điểm sàng lọc TUYỆT ĐỐI không tự động gửi kèm
                          phiếu đặt lịch tư vấn.
                        </div>

                        <div className="rounded-2xl bg-[#ff9c94] border-[3px] border-ink px-5 py-3.5 text-ink flex items-center justify-between shadow-[0_0_24px_rgba(255,156,148,0.45)]">
                          <div className="flex items-center gap-3">
                            <PhoneCall className="h-7 w-7 stroke-[2.6]" />
                            <div>
                              <p className="font-hand text-2xl font-bold leading-none">
                                Hỗ trợ khẩn cấp 24/7 (Không cần đăng nhập)
                              </p>
                              <p className="text-sm font-bold mt-0.5">
                                Cấp cứu Y tế 115 · Tổng đài Quốc gia 111
                              </p>
                            </div>
                          </div>
                          <span className="rounded-full bg-white px-4 py-1 font-hand text-xl font-bold border-2 border-ink">
                            115 / 111
                          </span>
                        </div>
                      </div>
                    </div>
                  </div>
                )}

                {/* SCENE 5: 20 RURI STICKERS SHOWCASE */}
                {activeScene.id === 'stickers_parade' && (
                  <div className="space-y-6">
                    <div className="flex items-center justify-between">
                      <div>
                        <span className="inline-block rounded-full bg-ruri-lavender px-5 py-1.5 text-lg font-extrabold text-ink border-2 border-ink mb-2">
                          ✨ TRỌN BỘ 20 BIỂU CẢM ĐỘNG CỦA MÈO RÙ RÌ
                        </span>
                        <h2 className="font-hand text-[56px] leading-[1.12] text-[#fff4dc]">
                          Mọi cảm xúc của bạn{' '}
                          <span className="marker-butter inline-block px-3">
                            đều được chào đón ở đây!
                          </span>
                        </h2>
                      </div>
                    </div>

                    <div className="grid grid-cols-5 gap-4">
                      {showcaseStickers.map((st, idx) => (
                        <div
                          key={st.id}
                          style={{ animationDelay: `${idx * 180}ms` }}
                          className="rounded-3xl bg-[#1a2548]/90 border-2 border-[#fff4dc]/45 p-3.5 flex flex-col items-center text-center shadow-[0_8px_24px_rgba(0,0,0,0.35)]"
                        >
                          <img
                            src={`/stickers/${st.fileName}`}
                            alt={st.label}
                            className="h-24 w-24 object-contain led-sticker-glow"
                          />
                          <span className="mt-2 rounded-full bg-ruri-butter/95 px-3 py-0.5 font-hand text-lg font-bold text-ink border border-ink whitespace-nowrap">
                            {st.label}
                          </span>
                        </div>
                      ))}
                    </div>

                    <div className="rounded-2xl bg-gradient-to-r from-ruri-mint/20 via-ruri-butter/20 to-ruri-pink/20 border-2 border-[#fff4dc]/40 px-6 py-3.5 text-center font-hand text-[28px] text-[#fff4dc]">
                      ✨ “Đi chậm một chút vẫn là đang tiến bước — Quét QR bên phải gặp Rù Rì ngay nha!” ✨
                    </div>
                  </div>
                )}
              </div>
            </div>

            {/* RIGHT PERSISTENT GLOWING QR CARD (ALWAYS SCANNABLE FROM STAGE / BOOTH) */}
            <aside className="w-[450px] shrink-0 flex flex-col items-center justify-center">
              <div className="relative w-full">
                {/* Floating Ruri Sticker Peeking at Top-Right of QR Card */}
                <img
                  key={activeScene.qrStickerFile}
                  src={`/stickers/${activeScene.qrStickerFile}`}
                  alt="Mèo Rù Rì mời bạn quét QR"
                  className="led-scene-enter h-28 w-28 object-contain led-sticker-glow absolute -top-14 -right-5 z-20 pointer-events-none"
                />

                <div className="led-glow-pulse rounded-[40px] bg-gradient-to-b from-[#1c284f] to-[#131b38] border-[3.5px] border-[#fff4dc] p-7 text-center space-y-4">
                  <div className="inline-flex items-center gap-2 rounded-full bg-ruri-butter px-4 py-1 text-base font-extrabold text-ink border-2 border-ink">
                    <Sparkles className="h-4 w-4 stroke-[2.5]" />
                    <span>{activeScene.qrTag}</span>
                  </div>

                  <p className="font-hand text-4xl text-[#fff4dc] leading-none">
                    Quét QR trải nghiệm
                  </p>

                  {/* Pure crisp white QR box — ultra high contrast on dark LED */}
                  <div className="mx-auto inline-block rounded-[28px] bg-white p-5 border-[4px] border-ink shadow-[0_10px_30px_rgba(0,0,0,0.4)]">
                    <QRCodeSVG
                      value={LANDING_QR_URL}
                      size={292}
                      level="H"
                      bgColor="#ffffff"
                      fgColor="#1b1b1b"
                      imageSettings={{
                        src: '/images/ruri_avatar.png',
                        height: 62,
                        width: 62,
                        excavate: true,
                      }}
                    />
                  </div>

                  <div className="rounded-full bg-ruri-mint px-5 py-2 font-hand text-2xl font-bold text-ink border-[2.5px] border-ink">
                    mind-check-campus.vercel.app
                  </div>

                  <div className="flex flex-wrap items-center justify-center gap-2 text-sm font-extrabold">
                    <span className="rounded-full bg-white/15 border border-ruri-sky/50 px-3 py-1 text-ruri-sky">
                      Miễn phí 100%
                    </span>
                    <span className="rounded-full bg-white/15 border border-ruri-pink/50 px-3 py-1 text-ruri-pink">
                      Ẩn danh
                    </span>
                    <span className="rounded-full bg-white/15 border border-ruri-leaf/50 px-3 py-1 text-ruri-leaf">
                      Web · Android · Win
                    </span>
                  </div>
                </div>
              </div>
            </aside>
          </div>

          {/* BOTTOM CONTINUOUS 20-STICKER PARADE + SMOOTH PROGRESS BAR */}
          <footer className="relative pt-2 pb-4">
            <div className="relative overflow-hidden border-t border-white/15 bg-[#0a1026]/75 py-2.5 backdrop-blur-sm">
              <div className="led-marquee-track items-center gap-5">
                {marqueeItems.map((st, idx) => (
                  <div
                    key={`${st.id}-${idx}`}
                    className="flex items-center gap-3 rounded-full bg-[#192346]/90 border border-[#fff4dc]/30 pl-2 pr-4 py-1.5 shrink-0"
                  >
                    <img
                      src={`/stickers/${st.fileName}`}
                      alt={st.label}
                      className="h-12 w-12 object-contain"
                    />
                    <span className="font-hand text-xl text-[#fff4dc] whitespace-nowrap">
                      {st.label}
                    </span>
                  </div>
                ))}
              </div>
            </div>

            {/* Scene Progress Dots + Ultra-Thin Bottom Progress Line */}
            <div className="absolute bottom-0 inset-x-0 h-1.5 bg-white/10">
              <div
                style={{
                  width: `${Math.round(sceneProgress * 100)}%`,
                  backgroundColor: activeScene.accentHex,
                }}
                className="h-full transition-[background-color] duration-500 shadow-[0_0_16px_currentColor]"
              />
            </div>
          </footer>
        </div>
      </div>

      {/* Auto-hiding Fullscreen Helper (appears only when moving mouse, invisible during LED playback) */}
      <div
        className={`fixed bottom-4 right-4 z-50 transition-opacity duration-300 ${
          showControls ? 'opacity-100' : 'opacity-0 pointer-events-none'
        }`}
      >
        <button
          type="button"
          onClick={toggleFullscreen}
          className="inline-flex items-center gap-2 rounded-full bg-[#1a2447]/90 hover:bg-[#243260] text-[#fff4dc] border-2 border-ruri-mint/70 px-4 py-2 text-sm font-bold shadow-lg backdrop-blur"
        >
          {isFullscreen ? (
            <>
              <Minimize2 className="h-4 w-4" />
              <span>Thoát toàn màn hình</span>
            </>
          ) : (
            <>
              <Maximize2 className="h-4 w-4" />
              <span>Chiếu toàn màn hình LED (F11)</span>
            </>
          )}
        </button>
      </div>
    </div>
  );
};
