import React, { useState } from 'react';
import { Check, QrCode, ShieldCheck, Sparkles, X } from 'lucide-react';
import { QUICK_WORRY_DEMOS } from '../data/ruriLandingData';
import { HandDrawnArrow, SparkleStar, SpeechBubble } from './DoodleElements';

interface HeroSectionProps {
  onLaunchStudentApp: () => void;
  onScrollToQr: () => void;
}

export const HeroSection: React.FC<HeroSectionProps> = ({
  onLaunchStudentApp,
  onScrollToQr,
}) => {
  const [selectedDemoId, setSelectedDemoId] = useState<string>(QUICK_WORRY_DEMOS[0].id);
  const [memoryDecision, setMemoryDecision] = useState<'pending' | 'saved' | 'skipped'>('pending');

  const activeDemo =
    QUICK_WORRY_DEMOS.find((d) => d.id === selectedDemoId) ?? QUICK_WORRY_DEMOS[0];

  const handleSelectWorry = (id: string) => {
    setSelectedDemoId(id);
    setMemoryDecision('pending');
  };

  return (
    <section
      id="top"
      className="relative pt-24 pb-12 sm:pt-32 sm:pb-24 px-3.5 sm:px-6 overflow-x-clip"
    >
      {/* Trang trí mây & ngôi sao vẽ tay lơ lửng */}
      <div className="pointer-events-none select-none mx-auto max-w-6xl relative">
        <SparkleStar
          size={30}
          fill="#ffe680"
          className="hidden sm:block absolute -top-2 left-8 animate-twinkle"
        />
        <SparkleStar
          size={24}
          fill="#ffc0d6"
          className="hidden md:block absolute top-14 right-12 animate-twinkle"
        />
        <SparkleStar
          size={22}
          fill="#c9f2e3"
          className="hidden lg:block absolute top-64 left-2 animate-float-slow"
        />
      </div>

      <div className="mx-auto max-w-5xl text-center relative z-10">
        {/* Cụm Linh vật Rù Rì vẫy tay chào + Bong bóng lời thoại */}
        <div className="inline-flex flex-col sm:flex-row items-center justify-center gap-3 sm:gap-4 mb-5 max-w-full">
          <div className="relative">
            <img
              src="/stickers/Ru-ri_01_Nhay-mat.gif"
              alt="Mèo Rù Rì nháy mắt chào bạn"
              className="h-24 w-24 sm:h-32 sm:w-32 object-contain ruri-cutout animate-bob-gentle"
            />
            <span className="absolute -bottom-1 -right-2 rounded-full bg-ruri-butter px-2 py-0.5 text-[11px] font-bold text-ink border-2 border-ink rotate-6">
              Meow~
            </span>
          </div>

          <SpeechBubble
            bgClass="bg-ruri-mint"
            tailSide="none"
            className="sm:-rotate-2 max-w-[19rem] sm:max-w-xs text-center sm:text-left text-sm sm:text-lg"
          >
            <span>
              Chào bạn, <strong>Rù Rì</strong> nè! Hôm nay trên giảng đường có mệt hông? 🐾
            </span>
          </SpeechBubble>
        </div>

        {/* Tiêu đề chính kiểu kể chuyện ấm áp */}
        <h1 className="font-hand text-[1.95rem] min-[390px]:text-[2.25rem] sm:text-5xl md:text-6xl leading-[1.18] sm:leading-[1.14] tracking-tight text-ink dark:text-stickerHalo max-w-4xl mx-auto">
          Giảng đường có lúc quay cuồng,{' '}
          <span className="marker-butter inline sm:inline-block sm:-rotate-1">
            ghé góc nhỏ của Rù Rì
          </span>{' '}
          thở một nhịp nha.
        </h1>

        <p className="mt-4 sm:mt-5 text-sm min-[390px]:text-base sm:text-lg md:text-xl font-medium text-ink/80 dark:text-stickerHalo/85 max-w-2xl mx-auto leading-relaxed">
          <strong>MindCheck Campus</strong> là trạm dừng chăm sóc sức khỏe tinh thần học đường
          ẩn danh cho sinh viên — nơi có mèo nhỏ Rù Rì lắng nghe theo định hướng CBT, nhật ký
          cảm xúc, bài tập thở 4-4-4-4 và cầu nối tư vấn viên trường an toàn.
        </p>

        {/* Cụm nút CTA chính & phụ theo phong cách Sticker Pill của Memodory */}
        <div className="mt-7 sm:mt-8 flex flex-col sm:flex-row items-stretch sm:items-center justify-center gap-3.5 sm:gap-5 relative max-w-sm sm:max-w-none mx-auto">
          <div className="relative w-full sm:w-auto">
            {/* Mũi tên vẽ tay "Không cần đăng ký nè!" */}
            <div className="hidden lg:flex flex-col items-end absolute -left-44 -top-4 text-ink/80 dark:text-ruri-butter select-none">
              <span className="font-hand text-base -rotate-6">
                Ẩn danh liền, khỏi đăng ký!
              </span>
              <HandDrawnArrow className="h-9 w-14 text-ruri-coral -mt-1" />
            </div>

            <button
              type="button"
              onClick={onLaunchStudentApp}
              className="sticker-pill w-full sm:w-auto inline-flex items-center justify-center gap-2 sm:gap-2.5 rounded-full bg-ruri-coral px-5 sm:px-7 py-3.5 sm:py-4 font-hand text-lg sm:text-2xl text-ink"
            >
              <Sparkles className="h-5 w-5 sm:h-6 sm:w-6 stroke-[2.4] shrink-0" />
              <span>Trò chuyện ẩn danh ngay</span>
            </button>
          </div>

          <button
            type="button"
            onClick={onScrollToQr}
            className="sticker-pill w-full sm:w-auto inline-flex items-center justify-center gap-2 rounded-full bg-ruri-leaf px-5 py-3 sm:py-3.5 font-hand text-base sm:text-xl text-ink sm:rotate-1"
          >
            <QrCode className="h-5 w-5 stroke-[2.3] shrink-0" />
            <span>Tải APK Android · Quét QR</span>
          </button>
        </div>

        {/* Dòng neo cuộn trang + Nhãn cam kết ngắn */}
        <div className="mt-5 sm:mt-6 flex flex-col sm:flex-row flex-wrap items-center justify-center gap-x-6 gap-y-2 text-xs sm:text-sm font-semibold text-ink/75 dark:text-stickerHalo/80">
          <a href="#features" className="wavy-link hover:text-ruri-teal dark:hover:text-ruri-butter">
            Xem 5 việc Rù Rì đồng hành ↓
          </a>
          <span className="inline-flex items-center justify-center gap-1.5 text-center">
            <ShieldCheck className="h-4 w-4 shrink-0 text-ruri-teal dark:text-ruri-mint" />
            <span>Không chẩn đoán y khoa · 0% tự đính kèm lịch sử chat</span>
          </span>
        </div>
      </div>

      {/* KHUNG TƯƠNG TÁC MẪU: "Thử thả một nỗi lo cho Rù Rì nghe thử nè" */}
      <div className="mx-auto mt-10 sm:mt-16 max-w-5xl">
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-5 sm:gap-6 items-center">
          {/* Cột trái: 4 giấy nhớ nghiêng nghiêng bấm thử giống Smart Parser của Memodory */}
          <div className="lg:col-span-5 text-left space-y-3">
            <span className="inline-block rounded-full bg-ruri-butter px-3.5 py-1 text-xs font-extrabold uppercase tracking-wider text-ink border-2 border-ink sm:-rotate-1">
              Bấm thử một mảnh giấy nè ✨
            </span>
            <h2 className="font-hand text-2xl sm:text-3xl text-ink dark:text-stickerHalo leading-snug">
              Nói sao cũng được, Rù Rì dịu dàng gỡ cùng bạn.
            </h2>
            <p className="text-sm sm:text-base text-ink/75 dark:text-stickerHalo/80">
              Chọn thử một tâm trạng quen thuộc của tụi mình trên trường để xem cách Rù Rì phản hồi
              và xin phép trước khi lưu <strong>Trí nhớ AI</strong> nha:
            </p>

            <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-1 gap-2.5 pt-1">
              {QUICK_WORRY_DEMOS.map((item) => {
                const isSelected = item.id === activeDemo.id;
                return (
                  <button
                    key={item.id}
                    type="button"
                    onClick={() => handleSelectWorry(item.id)}
                    className={`sticker-pill w-full text-left rounded-2xl px-3.5 sm:px-4 py-2.5 sm:py-3 font-hand text-base sm:text-lg text-ink flex items-center justify-between gap-2 transition-all ${
                      item.bgClass
                    } ${item.tiltClass} ${
                      isSelected ? 'ring-[3px] sm:ring-4 ring-ruri-teal sm:scale-[1.02]' : 'opacity-95 hover:opacity-100'
                    }`}
                  >
                    <span className="leading-snug">{item.chipLabel}</span>
                    <span className="text-[11px] sm:text-xs font-sans font-bold rounded-full bg-white/85 px-2.5 py-0.5 border border-ink shrink-0 whitespace-nowrap">
                      {isSelected ? 'Đang mở' : 'Bấm thử'}
                    </span>
                  </button>
                );
              })}
            </div>
          </div>

          {/* Cột phải: Tờ sổ tay kẻ ngang phản hồi trực tiếp của Rù Rì */}
          <div className="lg:col-span-7">
            <div className="sticker-card notebook-paper rounded-2xl sm:rounded-3xl p-4 sm:p-7 text-ink relative sm:rotate-[0.6deg]">
              {/* Lề đỏ cuốn sổ tay giống Memodory */}
              <div
                aria-hidden="true"
                className="hidden sm:block absolute top-0 bottom-0 left-11 w-[2px] bg-[#ff9c94]/65"
              />

              <div className="sm:pl-8 space-y-3.5 sm:space-y-4">
                {/* Thanh tiêu đề sổ */}
                <div className="flex flex-wrap items-center justify-between gap-2 border-b-2 border-dashed border-ink/20 pb-2.5">
                  <div className="flex items-center gap-2 min-w-0">
                    <span className="h-3 w-3 rounded-full bg-ruri-coral border border-ink shrink-0" />
                    <span className="font-hand text-sm sm:text-lg text-ink truncate">
                      Phiên trò chuyện ẩn danh #guest-ruri
                    </span>
                  </div>
                  <span className="rounded-full bg-ruri-mintSoft px-2.5 py-0.5 text-[11px] sm:text-xs font-bold text-ruri-tealDeep border border-ink/40">
                    Định hướng CBT · Không chẩn đoán
                  </span>
                </div>

                {/* Tin nhắn của sinh viên */}
                <div className="flex justify-end">
                  <div className="max-w-[92%] sm:max-w-md rounded-2xl rounded-tr-sm bg-ink text-stickerHalo px-3.5 sm:px-4 py-2.5 text-sm sm:text-base font-medium shadow-sm">
                    “{activeDemo.userText}”
                  </div>
                </div>

                {/* Phản hồi của Rù Rì kèm Sticker GIF động */}
                <div className="flex flex-col sm:flex-row sm:items-start gap-2.5 sm:gap-4">
                  <div className="shrink-0 flex flex-row sm:flex-col items-center gap-2 sm:gap-0">
                    <img
                      src={`/stickers/${activeDemo.stickerFile}`}
                      alt={activeDemo.stickerLabel}
                      className="h-14 w-14 sm:h-24 sm:w-24 object-contain ruri-cutout"
                    />
                    <span className="sm:mt-1 rounded-full bg-ruri-butter px-2.5 py-0.5 text-[11px] font-bold border border-ink">
                      {activeDemo.stickerLabel}
                    </span>
                  </div>

                  <div className="flex-1 rounded-2xl rounded-tl-sm bg-white border-2 border-ink p-3.5 sm:p-4 shadow-sm space-y-2 text-left">
                    <p className="font-hand text-base sm:text-lg text-ink leading-relaxed">
                      {activeDemo.ruriReply}
                    </p>
                    <p className="text-xs font-semibold text-ruri-tealDeep bg-ruri-mintSoft rounded-xl px-2.5 py-1.5 border border-ruri-teal/30">
                      💡 {activeDemo.cbtHint}
                    </p>
                  </div>
                </div>

                {/* Minh họa quy tắc bất biến F10: Thẻ Đề xuất lưu Trí nhớ AI có xin phép tường minh */}
                <div className="rounded-2xl bg-ruri-butter/65 border-2 border-dashed border-ink p-3.5 flex flex-col sm:flex-row sm:items-center justify-between gap-3">
                  <div className="text-left">
                    <p className="text-[11px] sm:text-xs font-extrabold uppercase tracking-wide text-ink/75">
                      📌 Đề xuất lưu Trí nhớ AI (Chỉ lưu khi bạn đồng ý)
                    </p>
                    <p className="text-sm font-bold text-ink mt-0.5">
                      “{activeDemo.memoryProposal}”
                    </p>
                  </div>

                  {memoryDecision === 'pending' ? (
                    <div className="grid grid-cols-2 sm:flex items-center gap-2 shrink-0 w-full sm:w-auto">
                      <button
                        type="button"
                        onClick={() => setMemoryDecision('saved')}
                        className="inline-flex items-center justify-center gap-1 rounded-full bg-ruri-leaf px-3 py-2 sm:py-1.5 text-xs font-bold text-ink border-2 border-ink hover:scale-105 transition-transform"
                      >
                        <Check className="h-3.5 w-3.5 stroke-[2.5]" />
                        Cho phép lưu
                      </button>
                      <button
                        type="button"
                        onClick={() => setMemoryDecision('skipped')}
                        className="inline-flex items-center justify-center gap-1 rounded-full bg-white px-3 py-2 sm:py-1.5 text-xs font-bold text-ink border-2 border-ink hover:scale-105 transition-transform"
                      >
                        <X className="h-3.5 w-3.5 stroke-[2.5]" />
                        Từ chối
                      </button>
                    </div>
                  ) : (
                    <div className="flex flex-wrap items-center gap-2 shrink-0">
                      <span className="rounded-full bg-white px-3 py-1 text-xs font-bold text-ink border-2 border-ink">
                        {memoryDecision === 'saved'
                          ? 'Đã lưu có sự đồng ý của bạn! 🐾'
                          : 'Đã bỏ qua, Rù Rì không lưu gì hết!'}
                      </span>
                      <button
                        type="button"
                        onClick={() => setMemoryDecision('pending')}
                        className="text-xs font-bold underline text-ink/80"
                      >
                        Thử lại
                      </button>
                    </div>
                  )}
                </div>
              </div>
            </div>
          </div>
        </div>
      </div>
    </section>
  );
};
