import React, { useState } from 'react';
import { RURI_STICKERS, RuriStickerItem } from '../data/ruriLandingData';
import { SpeechBubble } from './DoodleElements';

type CategoryFilter = 'all' | 'fun' | 'emotion' | 'relax' | 'study';

const CATEGORIES: { id: CategoryFilter; label: string; color: string }[] = [
  { id: 'all', label: 'Tất cả (20)', color: 'bg-ruri-butter' },
  { id: 'fun', label: '✨ Vui vẻ', color: 'bg-ruri-mint' },
  { id: 'emotion', label: '💗 Cảm xúc', color: 'bg-ruri-pink' },
  { id: 'relax', label: '🍵 Thư giãn', color: 'bg-ruri-leaf' },
  { id: 'study', label: '📚 Học tập', color: 'bg-ruri-sky' },
];

export const StickerGallerySection: React.FC = () => {
  const [activeCategory, setActiveCategory] = useState<CategoryFilter>('all');
  const [selectedSticker, setSelectedSticker] = useState<RuriStickerItem>(RURI_STICKERS[8]); // Nhâm nhi trà

  const filteredStickers =
    activeCategory === 'all'
      ? RURI_STICKERS
      : RURI_STICKERS.filter((s) => s.category === activeCategory);

  return (
    <section id="stickers" className="py-12 sm:py-24 px-3.5 sm:px-6">
      <div className="mx-auto max-w-5xl">
        {/* Câu tuyên ngôn đồng cảm lớn kiểu Memodory */}
        <div className="text-center max-w-3xl mx-auto mb-10 sm:mb-14">
          <p className="font-hand text-2xl min-[390px]:text-3xl sm:text-4xl md:text-5xl leading-snug text-ink dark:text-stickerHalo">
            “Đầu bạn đâu phải chiếc balo nhét mãi không đầy. Chuyện học hành hay nỗi niềm khó nói,{' '}
            <span className="marker-mint inline sm:inline-block sm:rotate-1">
              cứ đặt xuống kể Rù Rì nghe.
            </span>
            ”
          </p>
        </div>

        {/* Khung sổ dán 20 Sticker động của Rù Rì */}
        <div className="sticker-card rounded-[1.5rem] sm:rounded-[2rem] bg-warmSand dark:bg-ruri-nightCard p-4 sm:p-8">
          <div className="flex flex-col md:flex-row md:items-end justify-between gap-4 mb-5 sm:mb-6">
            <div>
              <span className="inline-block rounded-full bg-ruri-pink px-3 py-1 text-xs font-extrabold text-ink border-2 border-ink sm:-rotate-1 mb-2">
                Bộ sưu tập chính thức · 20 Sticker động
              </span>
              <h2 className="font-hand text-2xl min-[390px]:text-3xl sm:text-4xl text-ink dark:text-stickerHalo">
                Hôm nay tâm trạng bạn giống Rù Rì nào nhất?
              </h2>
              <p className="text-sm sm:text-base text-ink/75 dark:text-stickerHalo/80 mt-1">
                Chạm thử vào bất kỳ bé Rù Rì nào bên dưới để nghe một câu thủ thỉ nhỏ dành riêng cho bạn nha:
              </p>
            </div>

            {/* Bộ lọc nhóm biểu cảm */}
            <div className="flex flex-wrap gap-1.5 sm:gap-2">
              {CATEGORIES.map((cat) => {
                const isActive = activeCategory === cat.id;
                return (
                  <button
                    key={cat.id}
                    type="button"
                    onClick={() => setActiveCategory(cat.id)}
                    className={`rounded-full px-3 sm:px-3.5 py-1.5 text-xs sm:text-sm font-bold border-2 border-ink transition-transform ${
                      isActive
                        ? `${cat.color} text-ink scale-105 shadow-[0_3px_0_#1b1b1b]`
                        : 'bg-white/90 text-ink/80 hover:bg-white'
                    }`}
                  >
                    {cat.label}
                  </button>
                );
              })}
            </div>
          </div>

          {/* Hộp đối thoại trực tiếp của Sticker đang chọn */}
          <div className="mb-5 sm:mb-7 rounded-2xl bg-white dark:bg-[#161b29] border-[2.5px] border-ink dark:border-stickerHalo p-3.5 sm:p-5 flex flex-col sm:flex-row items-center gap-3.5 sm:gap-4">
            <img
              src={`/stickers/${selectedSticker.fileName}`}
              alt={selectedSticker.label}
              className="h-20 w-20 sm:h-28 sm:w-28 object-contain ruri-cutout shrink-0"
            />
            <div className="flex-1 w-full text-center sm:text-left space-y-2">
              <div className="flex flex-wrap items-center justify-center sm:justify-start gap-2">
                <span className="rounded-full bg-ruri-butter px-3 py-0.5 font-hand text-sm sm:text-base text-ink border-2 border-ink">
                  Rù Rì · {selectedSticker.label}
                </span>
                <span className="text-xs font-semibold text-ink/65 dark:text-stickerHalo/70 italic">
                  Khi bạn gửi: “{selectedSticker.promptText}”
                </span>
              </div>
              <SpeechBubble
                bgClass="bg-ruri-mintSoft"
                tailSide="none"
                className="block w-full text-left text-sm sm:text-lg"
              >
                <span>🐾 {selectedSticker.ruriReply}</span>
              </SpeechBubble>
            </div>
          </div>

          {/* Lưới 20 Sticker nghiêng nhẹ như sổ dán sticker thật */}
          <div className="grid grid-cols-2 min-[380px]:grid-cols-3 sm:grid-cols-4 md:grid-cols-5 gap-2.5 sm:gap-4">
            {filteredStickers.map((st, idx) => {
              const isChosen = st.id === selectedSticker.id;
              const tilt = idx % 2 === 0 ? 'sm:hover:-rotate-2' : 'sm:hover:rotate-2';
              return (
                <button
                  key={st.id}
                  type="button"
                  onClick={() => setSelectedSticker(st)}
                  className={`group rounded-2xl p-2.5 sm:p-3 flex flex-col items-center justify-center text-center border-2 border-ink transition-all ${tilt} ${
                    isChosen
                      ? 'bg-ruri-butter scale-[1.02] sm:scale-[1.03] shadow-[0_4px_0_#1b1b1b]'
                      : 'bg-white/95 hover:bg-ruri-mintSoft'
                  }`}
                >
                  <img
                    src={`/stickers/${st.fileName}`}
                    alt={`Sticker Rù Rì ${st.label}`}
                    loading="lazy"
                    className="h-14 w-14 sm:h-20 sm:w-20 object-contain group-hover:scale-110 transition-transform"
                  />
                  <span className="mt-1.5 sm:mt-2 font-hand text-xs min-[390px]:text-sm sm:text-base text-ink font-bold leading-tight">
                    {st.label}
                  </span>
                </button>
              );
            })}
          </div>
        </div>
      </div>
    </section>
  );
};
