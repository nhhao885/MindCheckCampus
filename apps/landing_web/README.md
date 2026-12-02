# MindCheck Campus — Landing Page (Góc nhỏ chữa lành của mèo Rù Rì)

Trang giới thiệu (Landing Page) độc lập cho **MindCheck Campus**, thiết kế theo phong cách **Sticker-book dễ thương, ấm áp** cùng linh vật mèo trắng **Rù Rì** và trọn bộ 20 sticker động chính thức.

## 1. Chạy thử trên máy (Development)

```bash
cd apps/landing_web
npm install
npm run dev
```

Sau đó mở trình duyệt tại `http://localhost:5173`.

## 2. Build bản Production (Triển khai Vercel hoặc Nginx)

```bash
cd apps/landing_web
npm run build
```

Thư mục tĩnh đầu ra nằm tại `apps/landing_web/dist`:
- **Vercel**: Chọn Root Directory là `apps/landing_web` (đã có sẵn `vercel.json`).
- **Nginx / VPS**: Trỏ static root vào `apps/landing_web/dist` (hoặc đặt làm trang chủ `/` và phục vụ Flutter Web tại `/app/`).

## 3. Cấu hình liên kết điều hướng (`.env`)

Sao chép `.env.example` thành `.env` (hoặc cấu hình trên Vercel Environment Variables) để tùy chỉnh đường dẫn thực tế:
- `VITE_STUDENT_APP_URL`: URL mở Web App Sinh viên (mặc định `http://localhost:8080`)
- `VITE_SCHOOL_PORTAL_URL`: URL mở Cổng Nhà trường (để trống sẽ tự suy ra `<VITE_STUDENT_APP_URL>/#/portal`)
- `VITE_API_BASE_URL`: URL Backend FastAPI để Landing Page tự đánh thức ngầm `/v1/ping` (tránh Cold Start trên Render Free)
- `VITE_ANDROID_APK_URL`: Đường dẫn tải trực tiếp file `.apk` Android từ GitHub Releases
- `VITE_WINDOWS_ZIP_URL`: Đường dẫn tải trực tiếp bản cài Windows `.zip` từ GitHub Releases

Xem quy trình triển khai miễn phí 100% trọn gói (Neon + Render + Vercel + GitHub Releases) tại `../../infra/deploy/DEPLOY_FREE_CLOUD.md`.
