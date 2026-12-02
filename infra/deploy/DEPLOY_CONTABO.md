# Hướng dẫn Triển khai MindCheck Campus 4.0 lên Contabo Core VPS (Ubuntu 24.04 LTS)

Tài liệu này hướng dẫn từng bước đưa toàn bộ hệ thống **MindCheck Campus 4.0** (PostgreSQL 16 Dual-Schema 22 bảng + FastAPI + Flutter Web SPA + Nginx SSL + Google Calendar OAuth) lên máy chủ **Contabo Core VPS**.

---

## Bước 1: Trỏ DNS tên miền về IP Contabo VPS
Tại trang quản trị tên miền (Cloudflare / Nhân Hòa / Mắt Bão), tạo bản ghi:
- **Type:** `A`
- **Name:** `mindcheck` (ví dụ `mindcheck.ctuet.edu.vn`, tắt đám mây Proxy cam nếu đang cấp SSL lần đầu)
- **Value:** `<IP_PUBLIC_CONTABO_VPS>`
- **TTL:** `300`

---

## Bước 2: Cài đặt Docker & Tường lửa trên Ubuntu Contabo
SSH vào VPS và chạy:
```bash
sudo apt update && sudo apt upgrade -y
sudo apt install -y ca-certificates curl gnupg ufw certbot

# Mở cổng SSH, HTTP, HTTPS (KHÔNG mở cổng 5432 hay 8000 ra ngoài internet)
sudo ufw allow OpenSSH
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw --force enable

# Cài Docker Engine & Docker Compose plugin chính thức
curl -fsSL https://get.docker.com | sudo sh
sudo usermod -aG docker $USER
newgrp docker
```

---

## Bước 3: Sao chép mã nguồn & Tạo tệp `.env.prod`
```bash
git clone <YOUR_GIT_REPO_URL> /opt/MindCheckCampus
cd /opt/MindCheckCampus
cp .env.example .env.prod
mkdir -p infra/certbot/www infra/certbot/conf
```

Sinh khóa mã hóa `Fernet` cho OAuth token:
```bash
python3 -c "import base64, os; print(base64.urlsafe_b64encode(os.urandom(32)).decode())"
```
Mở `nano .env.prod` và điền đầy đủ:
- `POSTGRES_PASSWORD=<mật_khẩu_mạnh>` và cập nhật trùng trong `DATABASE_URL`
- `GEMINI_API_KEY=<khóa_gemini_thật>`
- `CALENDAR_MODE=google_oauth` (hoặc giữ `sandbox` nếu chưa cấu hình OAuth)
- `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET`, `GOOGLE_REDIRECT_URI=https://<domain>/v1/calendar/callback`
- `CALENDAR_TOKEN_ENCRYPTION_KEY=<khóa_fernet_vừa_sinh>`
- `CORS_ALLOW_ORIGINS=https://<domain>`

---

## Bước 4: Build bản Flutter Web Release & Đẩy lên VPS
Trên máy phát triển (Windows / macOS / CI), chạy lệnh build tĩnh:
```bash
cd apps/student_app
flutter build web --release --dart-define=API_BASE_URL=https://<domain>
```
Đồng bộ thư mục `apps/student_app/build/web` lên `/opt/MindCheckCampus/apps/student_app/build/web` trên Contabo VPS:
```bash
scp -r build/web/* root@<IP_CONTABO_VPS>:/opt/MindCheckCampus/apps/student_app/build/web/
```

---

## Bước 5: Khởi chạy Docker Production & Cấp chứng chỉ SSL Let's Encrypt
```bash
cd /opt/MindCheckCampus
docker compose -f docker-compose.prod.yml --env-file .env.prod up -d --build
```
Cấp chứng chỉ SSL miễn phí bằng Certbot:
```bash
sudo certbot certonly --webroot -w /opt/MindCheckCampus/infra/certbot/www \
  -d <domain> --email admin@<domain> --agree-tos --no-eff-email
```
Sau khi có chứng chỉ tại `/etc/letsencrypt/live/<domain>/`:
1. Copy chứng chỉ hoặc trỏ volume `/etc/letsencrypt:/etc/letsencrypt:ro` trong `docker-compose.prod.yml`.
2. Bỏ comment khối `server { listen 443 ssl; ... }` trong `infra/nginx/mindcheck.conf` và thay `<YOUR_DOMAIN>` bằng `<domain>`.
3. Tải lại cấu hình Nginx không gián đoạn:
```bash
docker exec mindcheck_nginx_prod nginx -t && docker exec mindcheck_nginx_prod nginx -s reload
```

---

## Bước 6: Cấu hình Google Cloud Console (cho `CALENDAR_MODE=google_oauth`)
1. Vào **Google Cloud Console → APIs & Services → Library** → Bật **Google Calendar API**.
2. Vào **OAuth consent screen** → Thêm scope `https://www.googleapis.com/auth/calendar.events`.
3. Vào **Credentials → Create OAuth client ID (Web application)**:
   - **Authorized JavaScript origins:** `https://<domain>`
   - **Authorized redirect URIs:** `https://<domain>/v1/calendar/callback`
4. Điền `Client ID` và `Client Secret` vào `.env.prod` rồi khởi động lại `backend`:
```bash
docker compose -f docker-compose.prod.yml --env-file .env.prod up -d backend
```

---

## Bước 7: Smoke Test Nghiệm thu Production
```bash
# 1. Kiểm tra sức khỏe Backend & kết nối PostgreSQL 16
curl -fsSL https://<domain>/v1/health

# 2. Nạp dữ liệu danh mục / demo idempotent (tùy chọn)
docker exec mindcheck_backend_prod python scripts/seed_1month_realistic.py

# 3. Chạy bộ kiểm thử tự động E2E v4 ngay trong container
docker exec mindcheck_backend_prod python scripts/verify_v4_e2e.py
```
