# Hướng dẫn Triển khai Miễn phí 100% (Neon + Render + Vercel + GitHub Releases)

Tài liệu này hướng dẫn kích hoạt toàn bộ hệ thống **MindCheck Campus 4.0** trên hạ tầng đám mây **0đ/tháng** (không cần thẻ tín dụng), giúp mọi người truy cập xem Landing Page, sử dụng trực tiếp Web App (Sinh viên & Nhà trường) và tải bản cài đặt Android (`.apk`) / Windows (`.zip`) miễn phí.

---

## Kiến trúc Triển khai Miễn phí Tối ưu

| Thành phần | Nền tảng (Gói Free) | Tệp cấu hình đã chuẩn bị sẵn |
| :--- | :--- | :--- |
| **PostgreSQL 16 (Dual-Schema)** | [Neon.tech](https://neon.tech) | Tự động khởi tạo 22 bảng + tài khoản nhân sự + danh mục qua `init_db()` |
| **Backend FastAPI (Docker)** | [Render.com](https://render.com) | `render.yaml` & `backend/Dockerfile` (kèm `/v1/ping` không tốn giờ DB) |
| **Bản tải cài đặt `.APK` & `.ZIP`** | **GitHub Releases** | `.github/workflows/release-builds.yml` (tự động build & phát hành) |
| **Ứng dụng Flutter Web** | [Vercel](https://vercel.com) | `apps/student_app/vercel.json` & `apps/student_app/vercel-build.sh` |
| **Landing Page Mèo Rù Rì** | [Vercel](https://vercel.com) | `apps/landing_web/vercel.json` (tự đánh thức ngầm Backend & hiện mã QR) |

---

## Bước 1: Đẩy mã nguồn lên GitHub

Đảm bảo các thay đổi mới nhất đã được đẩy lên kho chứa GitHub của bạn (`https://github.com/nhhao885/MindCheckCampus`):

```bash
git add .
git commit -m "chore(deploy): add free cloud deployment configs for Neon, Render, Vercel & GitHub Releases"
git push origin HEAD
```

*(Lưu ý bảo mật: Tuyệt đối không commit tệp `.env` hoặc `.env.prod` chứa khóa thật; `.gitignore` đã chặn sẵn).*

---

## Bước 2: Tạo Cơ sở dữ liệu PostgreSQL 16 trên Neon (2 phút)

1. Đăng nhập miễn phí bằng tài khoản GitHub tại **https://console.neon.tech**.
2. Nhấn **New Project**:
   - **Project name:** `mindcheck-campus`
   - **Postgres version:** `16` (hoặc mới nhất)
   - **Region:** Chọn `AWS Asia Pacific (Singapore)` (`ap-southeast-1`) để độ trễ về Việt Nam thấp nhất.
3. Sau khi tạo xong, bấm **Copy snippet** để sao chép chuỗi kết nối `postgresql://...` (cả dạng Pooled `-pooler` lẫn Direct đều đã được `backend/app/db_postgres.py` hỗ trợ tự động).

---

## Bước 3: Triển khai Backend FastAPI trên Render (3 phút)

1. Đăng nhập bằng tài khoản GitHub tại **https://dashboard.render.com**.
2. Bấm **New +** → chọn **Blueprint**.
3. Chọn kho chứa **`MindCheckCampus`** (nhánh bạn vừa push ở Bước 1). Render sẽ tự đọc tệp `render.yaml` ở thư mục gốc.
4. Điền 2 biến bí mật được hỏi trên màn hình:
   - `DATABASE_URL`: Dán chuỗi kết nối PostgreSQL từ **Neon** (Bước 2).
   - `GEMINI_API_KEY`: Dán khóa API Gemini miễn phí lấy tại **https://aistudio.google.com/apikey**.
5. Nhấn **Apply / Deploy**.
   - Lần khởi chạy đầu tiên sẽ tự động tạo đủ 2 schema (`identity_vault`, `anon_clinical`), 22 bảng, danh mục bài viết CBT, hotline khẩn cấp `115`/`111` và 4 tài khoản nhân sự (`ctsv_01`, `counselor_01`, `counselor_02`, `admin_01` với mật khẩu mạnh sinh tự động trong tab **Environment** của Render).
6. Ghi lại địa chỉ Backend của bạn (ví dụ: `https://mindcheck-campus-api.onrender.com`) và kiểm tra thử `https://mindcheck-campus-api.onrender.com/v1/health`.

---

## Bước 4: Tự động xuất bản file cài đặt `.APK` (Android) & `.ZIP` (Windows) lên GitHub Releases

Không cần cài Android Studio hay Visual Studio C++ trên máy cá nhân:
1. Mở kho chứa GitHub của bạn → vào tab **Actions**.
2. Chọn workflow **"Build & Publish Free Installers (Android APK & Windows ZIP)"** ở cột trái.
3. Nhấn nút **Run workflow**:
   - **release_tag:** `v4.0.0`
   - **api_base_url:** Dán địa chỉ Render Backend ở Bước 3 (ví dụ `https://mindcheck-campus-api.onrender.com`).
4. Sau khoảng 5–8 phút, vào mục **Releases** ở trang chủ GitHub repo, bạn sẽ có sẵn 2 đường dẫn tải trực tiếp miễn phí vĩnh viễn:
   - **Android APK:** `https://github.com/<user>/<repo>/releases/latest/download/MindCheckCampus-Android.apk`
   - **Windows ZIP:** `https://github.com/<user>/<repo>/releases/latest/download/MindCheckCampus-Windows-x64.zip`

---

## Bước 5: Triển khai Ứng dụng Web & Landing Page lên Vercel (3 phút)

Đăng nhập bằng GitHub tại **https://vercel.com/new** và tạo **2 project miễn phí** từ cùng kho chứa `MindCheckCampus`:

### 5.1. Project 1 — Ứng dụng Web Sinh viên & Cổng Nhà trường (`mindcheck-campus-app`)
1. Import repo `MindCheckCampus`.
2. Phần **Root Directory**: Bấm **Edit** → chọn `apps/student_app` *(giữ bật tùy chọn "Include source files outside of the Root Directory")*.
3. Phần **Framework Preset**: Chọn `Other` (Vercel sẽ tự dùng `apps/student_app/vercel.json`).
4. Phần **Environment Variables**, thêm:
   - `API_BASE_URL` = `https://mindcheck-campus-api.onrender.com` *(địa chỉ Render ở Bước 3)*
5. Bấm **Deploy** → nhận địa chỉ ứng dụng (ví dụ: `https://mindcheck-campus-app.vercel.app`).

### 5.2. Project 2 — Trang Giới thiệu & Tải về Mèo Rù Rì (`mindcheck-campus`)
1. Tiếp tục bấm **Add New... → Project** → Import lại repo `MindCheckCampus`.
2. Phần **Root Directory**: Bấm **Edit** → chọn `apps/landing_web`.
3. Phần **Framework Preset**: `Vite` (tự động nhận diện).
4. Phần **Environment Variables**, thêm 4 biến:
   - `VITE_STUDENT_APP_URL` = `https://mindcheck-campus-app.vercel.app` *(link ở mục 5.1)*
   - `VITE_API_BASE_URL` = `https://mindcheck-campus-api.onrender.com` *(để tự đánh thức ngầm Backend ngay khi khách mở trang)*
   - `VITE_ANDROID_APK_URL` = `https://github.com/<user>/<repo>/releases/latest/download/MindCheckCampus-Android.apk`
   - `VITE_WINDOWS_ZIP_URL` = `https://github.com/<user>/<repo>/releases/latest/download/MindCheckCampus-Windows-x64.zip`
5. Bấm **Deploy** → nhận link chính thức (ví dụ: `https://mindcheck-campus.vercel.app`) để gửi cho mọi người trải nghiệm và tải về miễn phí!

---

## Bước 6: Khóa chặt CORS & Giữ ấm tùy chọn

1. Trên **Render Dashboard → Environment** của `mindcheck-campus-api`, cập nhật `CORS_ALLOW_ORIGINS` khớp chính xác với 2 domain Vercel của bạn (ví dụ: `https://mindcheck-campus.vercel.app,https://mindcheck-campus-app.vercel.app`).
2. *(Tùy chọn)* Nếu muốn Backend trên Render luôn phản hồi tức thì cả ngày mà không bao giờ ngủ sau 15 phút: tạo tài khoản miễn phí tại **https://cron-job.org** và hẹn gọi `GET https://mindcheck-campus-api.onrender.com/v1/ping` mỗi 14 phút trong khung giờ 07:00 – 23:00. Vì `/v1/ping` không truy vấn Database nên gói miễn phí của Neon PostgreSQL vẫn được bảo toàn 100%.
