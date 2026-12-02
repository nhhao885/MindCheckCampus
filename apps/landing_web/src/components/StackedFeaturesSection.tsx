import React, { useEffect, useState } from 'react';
import { Calendar, CheckCircle2, Clock, HeartHandshake, Lock, Play, Square } from 'lucide-react';
import { STACKED_FEATURES, StackedFeatureItem } from '../data/ruriLandingData';

const BREATH_PHASES = [
  { label: 'Hít vào thật êm...', seconds: 4, scale: 'scale-110', ringBg: 'bg-ruri-mint' },
  { label: 'Giữ nhịp nhẹ nhàng...', seconds: 4, scale: 'scale-110', ringBg: 'bg-ruri-butter' },
  { label: 'Thở ra chậm rãi...', seconds: 4, scale: 'scale-90', ringBg: 'bg-ruri-sky' },
  { label: 'Nghỉ thả lỏng vai...', seconds: 4, scale: 'scale-90', ringBg: 'bg-ruri-leaf' },
];

const FeatureMockup: React.FC<{ type: StackedFeatureItem['mockupType'] }> = ({ type }) => {
  // State cho Card 1: Cách xưng hô
  const [pronoun, setPronoun] = useState<'bạn - mình' | 'em - mình'>('bạn - mình');

  // State cho Card 2: Đồng hồ thở vuông 4-4-4-4 tương tác trực tiếp
  const [breathingActive, setBreathingActive] = useState(false);
  const [phaseIdx, setPhaseIdx] = useState(0);
  const [secLeft, setSecLeft] = useState(4);
  const [moodIdx, setMoodIdx] = useState(3);

  // State cho Card 3: Chọn thang sàng lọc
  const [scaleTab, setScaleTab] = useState<'GAD-7' | 'PHQ-9' | 'DASS-21'>('GAD-7');

  // State cho Card 4: Lịch học & nghỉ ngơi
  const [checkedTasks, setCheckedTasks] = useState<Record<string, boolean>>({
    t1: true,
    t2: false,
    t3: true,
  });

  useEffect(() => {
    if (!breathingActive) return;
    const timer = window.setInterval(() => {
      setSecLeft((prev) => {
        if (prev > 1) return prev - 1;
        setPhaseIdx((p) => (p + 1) % BREATH_PHASES.length);
        return 4;
      });
    }, 1000);
    return () => window.clearInterval(timer);
  }, [breathingActive]);

  const toggleBreathing = () => {
    if (breathingActive) {
      setBreathingActive(false);
      setPhaseIdx(0);
      setSecLeft(4);
    } else {
      setPhaseIdx(0);
      setSecLeft(4);
      setBreathingActive(true);
    }
  };

  if (type === 'chat') {
    const userCall = pronoun === 'bạn - mình' ? 'bạn' : 'em';
    return (
      <div className="rounded-2xl bg-white border-[2.5px] border-ink p-4 sm:p-5 text-ink space-y-3.5 shadow-sm">
        <div className="flex flex-wrap items-center justify-between gap-2 pb-2 border-b border-ink/15">
          <span className="text-xs font-extrabold uppercase tracking-wide text-ruri-tealDeep">
            Cá nhân hóa cách xưng hô
          </span>
          <div className="inline-flex rounded-full bg-warmSand p-1 border border-ink">
            {(['bạn - mình', 'em - mình'] as const).map((p) => (
              <button
                key={p}
                type="button"
                onClick={() => setPronoun(p)}
                className={`rounded-full px-2.5 py-0.5 text-xs font-bold transition-colors ${
                  pronoun === p ? 'bg-ruri-butter border border-ink' : 'text-ink/70'
                }`}
              >
                {p}
              </button>
            ))}
          </div>
        </div>

        <div className="rounded-2xl bg-ruri-mintSoft p-3.5 border-2 border-ink text-sm sm:text-base font-hand leading-relaxed">
          “Chào {userCall} nha! Hôm nay có chuyện gì làm {userCall} nặng lòng thì cứ kể từ từ, mình
          ngồi nghe cùng {userCall} ở đây nè 🐾”
        </div>

        <div className="flex flex-wrap items-center justify-between gap-2 rounded-xl bg-ruri-butter/60 px-3 py-2 border border-dashed border-ink text-xs font-bold">
          <span>🔒 Phiên khách ẩn danh · Không lưu PII</span>
          <span className="rounded-full bg-white px-2 py-0.5 border border-ink shrink-0">Consent F10</span>
        </div>
      </div>
    );
  }

  if (type === 'breathing') {
    const phase = BREATH_PHASES[phaseIdx];
    const moods = ['😔 Căng thẳng', '😕 Hơi mệt', '🙂 Bình thường', '😊 Dễ chịu', '🌟 Rất tích cực'];
    return (
      <div className="rounded-2xl bg-white border-[2.5px] border-ink p-4 sm:p-5 text-ink space-y-4 shadow-sm">
        {/* Check-in nhanh 5 mức */}
        <div>
          <p className="text-xs font-extrabold uppercase tracking-wide text-ink/70 mb-2">
            Check-in cảm xúc hôm nay (5 mức)
          </p>
          <div className="flex flex-wrap gap-1.5">
            {moods.map((m, idx) => (
              <button
                key={m}
                type="button"
                onClick={() => setMoodIdx(idx)}
                className={`rounded-full px-2.5 py-1 text-xs font-bold border border-ink transition-transform ${
                  moodIdx === idx ? 'bg-ruri-butter scale-105 font-extrabold' : 'bg-warmSand/70'
                }`}
              >
                {m}
              </button>
            ))}
          </div>
        </div>

        {/* Đồng hồ Thở hộp 4-4-4-4 trực tiếp */}
        <div className="rounded-2xl bg-warmSand p-3.5 sm:p-4 border-2 border-ink flex flex-col sm:flex-row items-center justify-between gap-3.5 sm:gap-4">
          <div className="flex items-center gap-3 w-full sm:w-auto">
            <div
              className={`h-14 w-14 sm:h-16 sm:w-16 rounded-2xl border-2 border-ink flex flex-col items-center justify-center shrink-0 transition-all duration-700 ${
                breathingActive ? `${phase.ringBg} ${phase.scale}` : 'bg-ruri-mint'
              }`}
            >
              <span className="font-hand text-xl sm:text-2xl font-bold leading-none">
                {breathingActive ? `${secLeft}s` : '4-4'}
              </span>
            </div>
            <div className="min-w-0">
              <p className="font-hand text-base sm:text-lg font-bold text-ink leading-snug">
                {breathingActive ? phase.label : 'Thở vuông 4-4-4-4 cùng Rù Rì'}
              </p>
              <p className="text-xs text-ink/75 font-semibold">
                Hít 4s · Giữ 4s · Thở 4s · Nghỉ 4s
              </p>
            </div>
          </div>

          <button
            type="button"
            onClick={toggleBreathing}
            className="sticker-pill w-full sm:w-auto inline-flex items-center justify-center gap-1.5 rounded-full bg-ruri-coral px-4 py-2 text-xs sm:text-sm font-bold text-ink shrink-0"
          >
            {breathingActive ? (
              <>
                <Square className="h-3.5 w-3.5 fill-current" />
                <span>Dừng nhịp</span>
              </>
            ) : (
              <>
                <Play className="h-3.5 w-3.5 fill-current" />
                <span>Thở thử ngay</span>
              </>
            )}
          </button>
        </div>
      </div>
    );
  }

  if (type === 'screening') {
    const scaleDetails = {
      'GAD-7': {
        questions: '7 câu hỏi · ~2 phút',
        focus: 'Theo dõi mức độ lo âu, bồn chồn và khó thư giãn trong 14 ngày gần nhất.',
      },
      'PHQ-9': {
        questions: '9 câu hỏi · ~3 phút',
        focus: 'Lắng nghe khí sắc, giấc ngủ, năng lượng học tập và cảnh báo an toàn sớm (câu 9).',
      },
      'DASS-21': {
        questions: '21 câu hỏi · ~5 phút',
        focus: 'Phân tích tổng hợp 3 chiều: Căng thẳng (Stress) – Lo âu (Anxiety) – Trầm cảm.',
      },
    }[scaleTab];

    return (
      <div className="rounded-2xl bg-white border-[2.5px] border-ink p-4 sm:p-5 text-ink space-y-3.5 shadow-sm">
        <div className="grid grid-cols-3 sm:flex gap-2">
          {(['GAD-7', 'PHQ-9', 'DASS-21'] as const).map((tab) => (
            <button
              key={tab}
              type="button"
              onClick={() => setScaleTab(tab)}
              className={`rounded-full px-2.5 sm:px-3.5 py-1.5 sm:py-1 text-xs sm:text-sm font-extrabold border-2 border-ink transition-transform text-center ${
                scaleTab === tab ? 'bg-ruri-sky scale-[1.03] sm:scale-105' : 'bg-warmSand'
              }`}
            >
              {tab}
            </button>
          ))}
        </div>

        <div className="rounded-2xl bg-warmSand p-3.5 border-2 border-ink space-y-1.5">
          <div className="flex flex-wrap items-center justify-between gap-2">
            <span className="font-hand text-lg font-bold">{scaleTab}</span>
            <span className="rounded-full bg-white px-2.5 py-0.5 text-xs font-bold border border-ink">
              {scaleDetails.questions}
            </span>
          </div>
          <p className="text-xs sm:text-sm font-medium text-ink/85">{scaleDetails.focus}</p>
        </div>

        <div className="rounded-xl bg-ruri-mintSoft px-3 py-2 border border-ink/40 text-xs font-bold text-ruri-tealDeep">
          ✓ Miễn trừ chẩn đoán y khoa rõ ràng · Thoát giữa chừng không chấm điểm dở dang
        </div>
      </div>
    );
  }

  if (type === 'calendar') {
    const items = [
      { id: 't1', time: 'Thứ 4 · 08:00', title: 'Ôn thi Giải tích chương 3', tag: '📚 Học tập', bg: 'bg-ruri-butter/60' },
      { id: 't2', time: 'Thứ 5 · 15:30', title: 'Chốt slide Đồ án nhóm', tag: '🚀 Deadline', bg: 'bg-ruri-pink/50' },
      { id: 't3', time: 'Mỗi tối · 21:45', title: 'Tắt thông báo & Thở dịu 5 phút', tag: '🍵 Tự chăm sóc', bg: 'bg-ruri-mint/70' },
    ];
    return (
      <div className="rounded-2xl bg-white border-[2.5px] border-ink p-4 sm:p-5 text-ink space-y-2.5 shadow-sm">
        <div className="flex flex-wrap items-center justify-between gap-2 pb-1">
          <span className="inline-flex items-center gap-1.5 font-hand text-base sm:text-lg font-bold">
            <Calendar className="h-4 w-4 text-ruri-tealDeep shrink-0" />
            Lịch cân bằng tuần này
          </span>
          <span className="rounded-full bg-ruri-leaf px-2.5 py-0.5 text-[11px] font-extrabold border border-ink">
            Google Calendar Sync
          </span>
        </div>

        {items.map((it) => {
          const done = !!checkedTasks[it.id];
          return (
            <button
              key={it.id}
              type="button"
              onClick={() => setCheckedTasks((prev) => ({ ...prev, [it.id]: !prev[it.id] }))}
              className={`w-full text-left rounded-xl p-2.5 border-2 border-ink flex flex-col min-[420px]:flex-row min-[420px]:items-center justify-between gap-2 transition-transform hover:translate-x-0.5 ${it.bg}`}
            >
              <div className="flex items-start min-[420px]:items-center gap-2.5 min-w-0">
                <CheckCircle2
                  className={`h-4 w-4 shrink-0 mt-0.5 min-[420px]:mt-0 ${done ? 'fill-ruri-teal text-ink' : 'text-ink/40'}`}
                />
                <div className="min-w-0">
                  <p className={`text-xs sm:text-sm font-bold leading-snug ${done ? 'line-through opacity-75' : ''}`}>
                    {it.title}
                  </p>
                  <p className="text-[11px] font-semibold text-ink/70 flex items-center gap-1 mt-0.5">
                    <Clock className="h-3 w-3 shrink-0" /> {it.time}
                  </p>
                </div>
              </div>
              <span className="self-start min-[420px]:self-auto rounded-full bg-white px-2 py-0.5 text-[11px] font-bold border border-ink shrink-0">
                {it.tag}
              </span>
            </button>
          );
        })}
      </div>
    );
  }

  // counselor mockup
  return (
    <div className="rounded-2xl bg-white border-[2.5px] border-ink p-4 sm:p-5 text-ink space-y-3.5 shadow-sm">
      <div className="flex flex-wrap items-center justify-between gap-2">
        <span className="inline-flex items-center gap-1.5 font-hand text-base sm:text-lg font-bold">
          <HeartHandshake className="h-5 w-5 text-ruri-coral shrink-0" />
          Phiếu hẹn Tư vấn Học đường
        </span>
        <span className="rounded-full bg-ruri-mint px-2.5 py-0.5 text-xs font-extrabold border border-ink">
          P.102 hoặc Google Meet
        </span>
      </div>

      {/* Thanh tiến trình 3 bước */}
      <div className="grid grid-cols-3 gap-1.5 sm:gap-2 text-center">
        {[
          { step: '1. Đã gửi', active: true },
          { step: '2. Đã xác nhận', active: true },
          { step: '3. Hoàn tất', active: false },
        ].map((s) => (
          <div
            key={s.step}
            className={`rounded-xl py-2 px-1 sm:px-1.5 text-[11px] sm:text-xs font-extrabold border-2 border-ink leading-tight flex items-center justify-center ${
              s.active ? 'bg-ruri-butter' : 'bg-warmSand text-ink/60'
            }`}
          >
            {s.step}
          </div>
        ))}
      </div>

      <div className="rounded-xl bg-[#fff4dc] p-3 border-2 border-dashed border-ink flex items-start gap-2 text-xs font-bold">
        <Lock className="h-4 w-4 shrink-0 mt-0.5 text-ruri-tealDeep" />
        <span>
          Cam kết F29: Lịch sử trò chuyện với Rù Rì và điểm sàng lọc của bạn tuyệt đối KHÔNG tự động
          đính kèm vào phiếu hẹn.
        </span>
      </div>
    </div>
  );
};

export const StackedFeaturesSection: React.FC = () => {
  const stickyTopClasses = [
    'lg:top-20',
    'lg:top-24',
    'lg:top-28',
    'lg:top-32',
    'lg:top-36',
  ];

  return (
    <section id="features" className="py-12 sm:py-24 px-3.5 sm:px-6">
      <div className="mx-auto max-w-5xl">
        <div className="text-center max-w-3xl mx-auto mb-9 sm:mb-16">
          <span className="inline-block rounded-full bg-ruri-mint px-4 py-1 text-xs sm:text-sm font-extrabold text-ink border-2 border-ink sm:-rotate-1 mb-3">
            5 việc ở trường có Rù Rì đồng hành
          </span>
          <h2 className="font-hand text-2xl min-[390px]:text-3xl sm:text-5xl text-ink dark:text-stickerHalo leading-tight">
            Từ lúc rối bời tới khi nhẹ nhõm, mọi thứ gói gọn trong một trạm dừng.
          </h2>
          <p className="mt-2.5 sm:mt-3 text-sm sm:text-lg text-ink/75 dark:text-stickerHalo/80">
            Cuộn xuống để lật xem từng tấm thẻ màu pastel của Rù Rì — bạn có thể bấm tương tác thử
            ngay trên từng thẻ luôn đó!
          </p>
        </div>

        {/* Bộ 5 Thẻ Pastel Xếp Chồng Khi Cuộn (Sticky Stacked Pastel Deck kiểu Memodory) */}
        <div className="space-y-6 sm:space-y-12 pb-4 sm:pb-6">
          {STACKED_FEATURES.map((feat, idx) => (
            <article
              key={feat.id}
              className={`lg:sticky ${stickyTopClasses[idx]} sticker-card rounded-[1.5rem] sm:rounded-[2rem] ${feat.bgClass} ${feat.tilt} p-5 sm:p-9 text-ink transition-transform`}
            >
              <div className="grid grid-cols-1 lg:grid-cols-12 gap-5 sm:gap-6 lg:gap-8 items-center">
                {/* Cột trái: Nội dung & Sticker Rù Rì */}
                <div className="lg:col-span-6 space-y-3.5 sm:space-y-4">
                  <span className="inline-block rounded-full bg-white px-3 sm:px-3.5 py-1 text-xs font-extrabold text-ink border-2 border-ink">
                    {feat.badge}
                  </span>

                  <h3 className="font-hand text-2xl sm:text-3xl md:text-4xl leading-snug text-ink">
                    {feat.title}
                  </h3>

                  <p className="text-sm sm:text-base font-medium text-ink/85 leading-relaxed">
                    {feat.subtitle}
                  </p>

                  <ul className="space-y-2 pt-1">
                    {feat.bullets.map((b) => (
                      <li key={b} className="flex items-start gap-2 text-xs sm:text-sm font-bold text-ink">
                        <span className="mt-1 h-2.5 w-2.5 rounded-full bg-ruri-coral border border-ink shrink-0" />
                        <span>{b}</span>
                      </li>
                    ))}
                  </ul>

                  {/* Cụm Rù Rì minh họa ngay góc thẻ */}
                  <div className="pt-1 sm:pt-2 flex items-center gap-3">
                    <img
                      src={`/stickers/${feat.stickerFile}`}
                      alt={feat.title}
                      loading="lazy"
                      className="h-14 w-14 sm:h-20 sm:w-20 object-contain ruri-cutout shrink-0"
                    />
                    <span className="rounded-2xl bg-white/90 px-3 sm:px-3.5 py-1.5 font-hand text-sm sm:text-base border-2 border-ink sm:-rotate-1">
                      “{feat.stickerCaption}”
                    </span>
                  </div>
                </div>

                {/* Cột phải: Khung Mockup tương tác thực tế */}
                <div className="lg:col-span-6">
                  <FeatureMockup type={feat.mockupType} />
                </div>
              </div>
            </article>
          ))}
        </div>
      </div>
    </section>
  );
};
