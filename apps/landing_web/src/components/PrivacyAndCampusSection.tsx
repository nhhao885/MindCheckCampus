import React, { useState } from 'react';
import { Building2, EyeOff, KeyRound, Lock, ShieldAlert, Trash2, Users } from 'lucide-react';

interface PrivacyAndCampusSectionProps {
  onOpenSchoolPortal: () => void;
}

export const PrivacyAndCampusSection: React.FC<PrivacyAndCampusSectionProps> = ({
  onOpenSchoolPortal,
}) => {
  const [groupSize, setGroupSize] = useState<number>(8);
  const [activeRole, setActiveRole] = useState<'ctsv' | 'counselor' | 'admin'>('ctsv');
  const minThreshold = 10;
  const isLockedByKAnonymity = groupSize < minThreshold;

  const roleDetails = {
    ctsv: {
      badge: 'Phòng Công tác Sinh viên (A02)',
      title: 'Chỉ xem thống kê tổng hợp toàn trường, 0% dữ liệu định danh',
      desc: 'Theo dõi xu hướng cảm xúc & sàng lọc theo Khoa/Khóa để tổ chức chuyên đề kỹ năng kịp thời. Báo cáo xuất CSV cam kết 0% PII và tự động khóa hiển thị khi quy mô nhóm nhỏ hơn ngưỡng an toàn.',
      color: 'bg-ruri-sky',
    },
    counselor: {
      badge: 'Tư vấn viên Tâm lý Học đường (A03)',
      title: 'Chỉ quản lý khung giờ trống & đúng ca tư vấn được phân công',
      desc: 'Chủ động mở lịch tham vấn trực tiếp hoặc Google Meet và xác nhận lịch hẹn. Hệ thống khóa quyền đọc lịch sử chat AI và điểm sàng lọc riêng tư của sinh viên (T25, F37).',
      color: 'bg-ruri-pink',
    },
    admin: {
      badge: 'Quản trị viên Hệ thống (A04)',
      title: 'Giám sát Audit Log & cấu hình ngưỡng bảo vệ, không đọc hội thoại',
      desc: 'Quản lý danh bạ khẩn cấp nhà trường (khóa bảo vệ cố định 115 & 111), điều chỉnh ngưỡng k-Anonymity (từ 5 đến 25 sinh viên) và kiểm toán các truy cập trái phép mà không chạm tới nội dung chat cá nhân (T27).',
      color: 'bg-ruri-butter',
    },
  }[activeRole];

  return (
    <>
      {/* PHẦN A: PRIVACY SPOTLIGHT — "Chuyện của bạn, Rù Rì không kể ai." */}
      <section id="privacy" className="py-16 sm:py-24 px-4 sm:px-6">
        <div className="mx-auto max-w-5xl">
          <div className="sticker-card rounded-[2.25rem] bg-[#1a2035] text-stickerHalo p-6 sm:p-12 relative overflow-hidden">
            {/* Ánh sáng spotlight dịu giữa màn đêm giống Memodory */}
            <div
              aria-hidden="true"
              className="pointer-events-none absolute -top-24 left-1/2 -translate-x-1/2 h-80 w-80 rounded-full bg-ruri-sky/20 blur-3xl"
            />

            <div className="relative z-10 text-center max-w-3xl mx-auto">
              <div className="flex items-center justify-center gap-4 mb-4">
                <img
                  src="/stickers/Ru-ri_08_Ngu-gat.gif"
                  alt="Rù Rì ngủ gật giữ bí mật"
                  loading="lazy"
                  className="h-20 w-20 sm:h-24 sm:w-24 object-contain ruri-cutout"
                />
                <img
                  src="/stickers/Ru-ri_12_Tron-trong-hop.gif"
                  alt="Rù Rì trốn trong hộp an toàn"
                  loading="lazy"
                  className="h-20 w-20 sm:h-24 sm:w-24 object-contain ruri-cutout"
                />
              </div>

              <span className="inline-block rounded-full bg-ruri-sky px-3.5 py-1 text-xs font-extrabold text-ink border-2 border-ink -rotate-1 mb-3">
                Quyền riêng tư là bất biến
              </span>
              <h2 className="font-hand text-3xl sm:text-5xl text-stickerHalo leading-tight">
                Chuyện của bạn, Rù Rì không kể ai.
              </h2>
              <p className="mt-3 text-base sm:text-lg text-stickerHalo/85">
                Tụi mình thiết kế MindCheck Campus để bạn yên tâm trút bầu tâm sự mà không phải lo
                ánh nhìn đánh giá hay rò rỉ danh tính trên trường.
              </p>
            </div>

            <div className="relative z-10 mt-9 grid grid-cols-1 sm:grid-cols-2 gap-4">
              {[
                {
                  icon: EyeOff,
                  pill: 'bg-ruri-mint',
                  title: 'Không cần MSSV hay tên thật để bắt đầu',
                  text: 'Vừa mở app là có mã phiên ẩn danh riêng để trò chuyện và tập thở ngay lập tức.',
                },
                {
                  icon: KeyRound,
                  pill: 'bg-ruri-butter',
                  title: 'Tách rời 2 két dữ liệu độc lập',
                  text: 'Định danh tài khoản (Identity_Vault) tách biệt khỏi dữ liệu cảm xúc & sàng lọc ẩn danh (Anon_Clinical).',
                },
                {
                  icon: Lock,
                  pill: 'bg-ruri-pink',
                  title: 'Không bao giờ tích sẵn ô đồng ý',
                  text: 'Lưu Trí nhớ AI, làm sàng lọc hay đặt lịch tư vấn đều cần bạn chủ động bật chọn từng quyền.',
                },
                {
                  icon: Trash2,
                  pill: 'bg-ruri-sky',
                  title: 'Một chạm xóa sạch vĩnh viễn (F06)',
                  text: 'Bạn có toàn quyền thu hồi đồng ý và xóa sạch hội thoại, nhật ký, lịch hẹn trên cả máy lẫn máy chủ.',
                },
              ].map((item, i) => {
                const Icon = item.icon;
                return (
                  <div
                    key={item.title}
                    className={`rounded-2xl bg-[#242c46] border-2 border-stickerHalo/80 p-5 flex items-start gap-3.5 ${
                      i % 2 === 0 ? '-rotate-[0.4deg]' : 'rotate-[0.4deg]'
                    }`}
                  >
                    <div
                      className={`h-11 w-11 rounded-2xl ${item.pill} text-ink border-2 border-ink flex items-center justify-center shrink-0`}
                    >
                      <Icon className="h-5 w-5 stroke-[2.3]" />
                    </div>
                    <div>
                      <h3 className="font-hand text-xl text-stickerHalo">{item.title}</h3>
                      <p className="text-sm text-stickerHalo/80 mt-1 leading-relaxed">
                        {item.text}
                      </p>
                    </div>
                  </div>
                );
              })}
            </div>
          </div>
        </div>
      </section>

      {/* PHẦN B: PHÂN MỤC GỌN ĐẸP CHO CỔNG NHÀ TRƯỜNG & BẢO MẬT k-ANONYMITY (20% trọng tâm) */}
      <section id="campus" className="py-12 sm:py-20 px-4 sm:px-6">
        <div className="mx-auto max-w-5xl">
          <div className="sticker-card rounded-[2rem] bg-white dark:bg-ruri-nightCard p-6 sm:p-10">
            <div className="flex flex-col md:flex-row md:items-end justify-between gap-4 mb-8">
              <div>
                <span className="inline-flex items-center gap-1.5 rounded-full bg-ruri-lavender px-3.5 py-1 text-xs font-extrabold text-ink border-2 border-ink -rotate-1 mb-2">
                  <Building2 className="h-3.5 w-3.5" />
                  Dành cho Nhà trường & Hội đồng chuyên môn
                </span>
                <h2 className="font-hand text-3xl sm:text-4xl text-ink dark:text-stickerHalo">
                  Cổng Nhà trường: Đồng hành vĩ mô nhưng khóa chặt đời tư cá nhân
                </h2>
              </div>

              <button
                type="button"
                onClick={onOpenSchoolPortal}
                className="sticker-pill self-start md:self-auto rounded-full bg-ruri-butter px-4 py-2 text-xs sm:text-sm font-extrabold text-ink shrink-0"
              >
                Mở Cổng Nhà trường →
              </button>
            </div>

            <div className="grid grid-cols-1 lg:grid-cols-12 gap-6 items-stretch">
              {/* Cột trái: Phân quyền RBAC 3 vai trò nhân sự */}
              <div className="lg:col-span-7 flex flex-col justify-between space-y-4">
                <div className="flex flex-wrap gap-2">
                  {[
                    { id: 'ctsv', label: '📊 Phòng CTSV' },
                    { id: 'counselor', label: '🩺 Tư vấn viên' },
                    { id: 'admin', label: '🛡️ Quản trị RBAC' },
                  ].map((tab) => (
                    <button
                      key={tab.id}
                      type="button"
                      onClick={() => setActiveRole(tab.id as 'ctsv' | 'counselor' | 'admin')}
                      className={`rounded-full px-4 py-1.5 text-xs sm:text-sm font-extrabold border-2 border-ink transition-transform ${
                        activeRole === tab.id
                          ? 'bg-ink text-stickerHalo scale-105'
                          : 'bg-warmSand text-ink'
                      }`}
                    >
                      {tab.label}
                    </button>
                  ))}
                </div>

                <div className={`rounded-2xl ${roleDetails.color} p-5 border-[2.5px] border-ink text-ink space-y-2 flex-1`}>
                  <span className="inline-block rounded-full bg-white px-3 py-0.5 text-xs font-extrabold border border-ink">
                    {roleDetails.badge}
                  </span>
                  <h3 className="font-hand text-2xl leading-snug">{roleDetails.title}</h3>
                  <p className="text-sm sm:text-base font-medium text-ink/85 leading-relaxed">
                    {roleDetails.desc}
                  </p>
                </div>
              </div>

              {/* Cột phải: Thanh trượt mô phỏng trực tiếp cơ chế k-Anonymity (n < 10) */}
              <div className="lg:col-span-5 rounded-2xl bg-warmSand p-5 border-[2.5px] border-ink text-ink flex flex-col justify-between space-y-4">
                <div>
                  <div className="flex items-center justify-between gap-2">
                    <span className="inline-flex items-center gap-1.5 text-xs font-extrabold uppercase tracking-wide text-ruri-tealDeep">
                      <Users className="h-4 w-4" />
                      Mô phỏng k-Anonymity
                    </span>
                    <span className="rounded-full bg-white px-2.5 py-0.5 text-xs font-extrabold border border-ink">
                      Ngưỡng n &ge; 10
                    </span>
                  </div>

                  <p className="text-xs font-semibold text-ink/75 mt-1">
                    Kéo thử số lượng mẫu sinh viên <strong>(n = {groupSize})</strong> của bộ lọc Khoa/Khóa:
                  </p>

                  <input
                    type="range"
                    min={4}
                    max={24}
                    value={groupSize}
                    onChange={(e) => setGroupSize(Number(e.target.value))}
                    aria-label="Số lượng sinh viên trong nhóm lọc"
                    className="w-full mt-3 accent-[#289d8f]"
                  />
                </div>

                {isLockedByKAnonymity ? (
                  <div className="rounded-xl bg-[#ffe3e0] p-3.5 border-2 border-ink space-y-1">
                    <p className="font-hand text-base font-bold text-ink flex items-center gap-1.5">
                      <ShieldAlert className="h-4 w-4 shrink-0" />
                      Đã khóa hiển thị KPI (n = {groupSize} &lt; 10)
                    </p>
                    <p className="text-xs font-semibold text-ink/85">
                      Nhóm quá nhỏ! Dashboard tự động ẩn số liệu để ngăn suy đoán danh tính cá nhân sinh viên.
                    </p>
                  </div>
                ) : (
                  <div className="rounded-xl bg-ruri-leaf p-3.5 border-2 border-ink space-y-1">
                    <p className="font-hand text-base font-bold text-ink">
                      ✓ Đủ ngưỡng ẩn danh an toàn (n = {groupSize} &ge; 10)
                    </p>
                    <p className="text-xs font-semibold text-ink/85">
                      Cho phép hiển thị biểu đồ xu hướng tổng hợp toàn nhóm (cam kết 0% PII, 0% nội dung chat).
                    </p>
                  </div>
                )}
              </div>
            </div>
          </div>
        </div>
      </section>
    </>
  );
};
