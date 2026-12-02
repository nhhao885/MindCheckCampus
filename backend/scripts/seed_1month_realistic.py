import hashlib
import json
import sys
from datetime import datetime, timedelta, timezone
from pathlib import Path
from urllib.parse import quote

BACKEND_DIR = Path(__file__).resolve().parent.parent
if str(BACKEND_DIR) not in sys.path:
    sys.path.insert(0, str(BACKEND_DIR))

from app import main as app_main
from app.db_postgres import get_pg_pool, init_postgres_schemas

VN_TZ = timezone(timedelta(hours=7))


def compute_password_hash(raw_pw: str) -> str:
    for fn_name in ("hash_password", "_hash_password", "make_password_hash", "get_password_hash"):
        fn = getattr(app_main, fn_name, None)
        if callable(fn):
            try:
                return str(fn(raw_pw))
            except Exception:
                pass
    return hashlib.sha256(raw_pw.encode("utf-8")).hexdigest()


def build_gcal_deeplink(title: str, start_dt: datetime, end_dt: datetime, details: str) -> str:
    s_utc = start_dt.astimezone(timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    e_utc = end_dt.astimezone(timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    return (
        "https://calendar.google.com/calendar/render?action=TEMPLATE"
        f"&text={quote(title)}"
        f"&dates={s_utc}/{e_utc}"
        f"&details={quote(details)}"
        "&ctz=Asia/Ho_Chi_Minh"
    )


def load_schema_columns(cur):
    rows = cur.execute(
        """
        SELECT table_schema, table_name, column_name, data_type, is_nullable, column_default
        FROM information_schema.columns
        WHERE table_schema IN ('identity_vault', 'anon_clinical')
        ORDER BY table_schema, table_name, ordinal_position
        """
    ).fetchall()
    meta = {}
    for r in rows:
        key = (r["table_schema"], r["table_name"])
        meta.setdefault(key, []).append(
            {
                "name": r["column_name"],
                "type": (r["data_type"] or "").lower(),
                "nullable": r["is_nullable"] == "YES",
                "default": r["column_default"],
            }
        )
    return meta


def safe_insert(cur, col_meta, schema: str, table: str, values: dict, upsert_pk: str = ""):
    cols_info = col_meta.get((schema, table))
    if not cols_info:
        return
    cols = []
    raw_names = []
    params = []
    for c in cols_info:
        name = c["name"]
        ctype = c["type"]
        default = c["default"] or ""
        if default.startswith("nextval("):
            continue
        if name in values:
            val = values[name]
            if val is None and not c["nullable"]:
                val = 0 if any(k in ctype for k in ("int", "double", "numeric", "real")) else ""
            if isinstance(val, bool) and "int" in ctype:
                val = 1 if val else 0
            elif isinstance(val, int) and "bool" in ctype:
                val = bool(val)
            cols.append(f'"{name}"')
            raw_names.append(name)
            params.append(val)
        elif not c["nullable"] and not default:
            if any(k in ctype for k in ("int", "double", "numeric", "real")):
                fallback = 1 if "active" in name else 0
            elif "bool" in ctype:
                fallback = "active" in name
            elif "json" in name:
                fallback = "{}"
            elif name.endswith("_at") or "time" in name:
                fallback = "2026-11-20T08:00:00Z"
            else:
                fallback = ""
            cols.append(f'"{name}"')
            raw_names.append(name)
            params.append(fallback)
    if not cols:
        return
    ph = ", ".join(["%s"] * len(cols))
    if upsert_pk and upsert_pk in raw_names:
        update_cols = [f'"{n}" = EXCLUDED."{n}"' for n in raw_names if n != upsert_pk]
        conflict_sql = (
            f'ON CONFLICT ("{upsert_pk}") DO UPDATE SET {", ".join(update_cols)}'
            if update_cols
            else "ON CONFLICT DO NOTHING"
        )
    else:
        conflict_sql = "ON CONFLICT DO NOTHING"
    sql = f'INSERT INTO {schema}."{table}" ({", ".join(cols)}) VALUES ({ph}) {conflict_sql}'
    cur.execute(sql, params)


def main():
    reset_requested = "--reset" in sys.argv
    init_postgres_schemas()
    pw_hash = compute_password_hash("MindCheck@2026")

    now_vn = datetime.now(VN_TZ).replace(second=0, microsecond=0)
    base_day = (now_vn - timedelta(days=30)).replace(hour=8, minute=30, tzinfo=None)

    def ts(day_offset: int, hour: int = 9, minute: int = 15) -> str:
        dt = base_day + timedelta(days=day_offset)
        dt = dt.replace(hour=hour, minute=minute, second=0)
        return dt.strftime("%Y-%m-%dT%H:%M:%SZ")

    students = [
        ("minhanh.cntt@student.ctuet.edu.vn", "Nguyễn Minh Anh", "CNTT", "Nam_2", "stable", "anonymous_code", "", 9, 2, 0, 2, 1),
        ("hoangnam.cntt@student.ctuet.edu.vn", "Trần Hoàng Nam", "CNTT", "Nam_3", "moderate", "anonymous_code", "", 10, 2, 1, 2, 2),
        ("khanhlinh.cntt@student.ctuet.edu.vn", "Lê Khánh Linh", "CNTT", "Nam_4", "high", "identified_emergency", "0912345103", 11, 2, 0, 1, 1),
        ("tuanhuy.cntt@student.ctuet.edu.vn", "Phạm Tuấn Huy", "CNTT", "Nam_1", "stable", "anonymous_code", "", 12, 2, 0, 2, 1),
        ("quocbao.ktxd@student.ctuet.edu.vn", "Võ Quốc Bảo", "KTXD", "Nam_3", "stable", "anonymous_code", "", 13, 3, 0, 2, 1),
        ("thanhtung.ktxd@student.ctuet.edu.vn", "Đặng Thanh Tùng", "KTXD", "Nam_2", "moderate", "identified_emergency", "0912345106", 8, 2, 0, 2, 2),
        ("ngocmai.ktxd@student.ctuet.edu.vn", "Huỳnh Ngọc Mai", "KTXD", "Nam_4", "stable", "anonymous_code", "", 9, 2, 1, 2, 1),
        ("thaochi.kt@student.ctuet.edu.vn", "Bùi Thảo Chi", "KT", "Nam_2", "high", "anonymous_code", "", 10, 3, 0, 1, 1),
        ("minhtri.kt@student.ctuet.edu.vn", "Ngô Minh Trí", "KT", "Nam_1", "stable", "anonymous_code", "", 11, 2, 0, 2, 1),
        ("myduyen.kt@student.ctuet.edu.vn", "Phan Mỹ Duyên", "KT", "Nam_3", "moderate", "identified_emergency", "0912345110", 12, 2, 0, 2, 2),
        ("giakhanh.qlcn@student.ctuet.edu.vn", "Đỗ Gia Khánh", "QLCN", "Nam_3", "stable", "anonymous_code", "", 13, 2, 0, 2, 1),
        ("phuongvy.qlcn@student.ctuet.edu.vn", "Lý Phương Vy", "QLCN", "Nam_2", "moderate", "anonymous_code", "", 8, 2, 1, 2, 2),
        ("anhkhoa.qlcn@student.ctuet.edu.vn", "Dương Anh Khoa", "QLCN", "Nam_4", "stable", "identified_emergency", "0912345113", 9, 2, 0, 2, 1),
        ("ducmanh.ktck@student.ctuet.edu.vn", "Trịnh Đức Mạnh", "KTCK", "Nam_2", "moderate", "anonymous_code", "", 10, 2, 0, 2, 2),
        ("tanphat.ktck@student.ctuet.edu.vn", "Mai Tấn Phát", "KTCK", "Nam_1", "stable", "anonymous_code", "", 11, 2, 0, 2, 1),
        ("huuphuc.ktck@student.ctuet.edu.vn", "Lưu Hữu Phúc", "KTCK", "Nam_3", "high", "identified_emergency", "0912345116", 12, 2, 0, 1, 1),
        ("baotram.lnn@student.ctuet.edu.vn", "Nguyễn Bảo Trâm", "LNN", "Nam_2", "stable", "anonymous_code", "", 13, 3, 1, 2, 1),
        ("thuytrang.lnn@student.ctuet.edu.vn", "Cao Thùy Trang", "LNN", "Nam_4", "moderate", "identified_emergency", "0912345118", 8, 2, 0, 2, 2),
        ("kimngan.cnshtp@student.ctuet.edu.vn", "Vũ Kim Ngân", "CNSHTP", "Nam_1", "stable", "anonymous_code", "", 9, 3, 0, 2, 1),
        ("nhathao.cnshtp@student.ctuet.edu.vn", "Tô Nhật Hào", "CNSHTP", "Nam_3", "stable", "anonymous_code", "", 10, 2, 0, 2, 1),
    ]

    staffs = [
        ("ctsv_01", "ctsv", "Chuyên viên Phòng QLSV", "Phòng Quản lý Sinh viên"),
        ("qlsv_01", "ctsv", "ThS. Phạm Minh Tuấn", "Phòng Quản lý Sinh viên"),
        ("qlsv_02", "ctsv", "CN. Lê Thị Hồng Ngọc", "Phòng Quản lý Sinh viên"),
        ("counselor_01", "counselor", "ThS. Tâm lý Nguyễn Văn An", "Phòng Tư vấn Tâm lý Sinh viên"),
        ("counselor_02", "counselor", "ThS. Tâm lý Trần Thị Bích Hạnh", "Tổ Tư vấn Học đường"),
        ("admin_01", "admin", "KS. Võ Thành Đạt", "Trung tâm Quản trị & An toàn Thông tin"),
    ]

    slots = [
        ("slot_c1_01", "counselor_01", "ThS. Tâm lý Nguyễn Văn An", "Phòng Tư vấn Tâm lý Sinh viên", "Thứ 2 (09:00 - 10:00)", "Trực tiếp tại phòng P.102", 1),
        ("slot_c1_02", "counselor_01", "ThS. Tâm lý Nguyễn Văn An", "Phòng Tư vấn Tâm lý Sinh viên", "Thứ 4 (09:00 - 10:00)", "Trực tiếp tại phòng P.102", 1),
        ("slot_c1_03", "counselor_01", "ThS. Tâm lý Nguyễn Văn An", "Phòng Tư vấn Tâm lý Sinh viên", "Thứ 5 (14:00 - 15:00)", "Trực tiếp tại phòng P.102", 1),
        ("slot_c1_04", "counselor_01", "ThS. Tâm lý Nguyễn Văn An", "Phòng Tư vấn Tâm lý Sinh viên", "Thứ 6 (15:30 - 16:30)", "Trực tuyến (Google Meet)", 1),
        ("slot_c2_01", "counselor_02", "ThS. Tâm lý Trần Thị Bích Hạnh", "Tổ Tư vấn Học đường", "Thứ 3 (09:30 - 10:30)", "Trực tiếp tại phòng P.204", 1),
        ("slot_c2_02", "counselor_02", "ThS. Tâm lý Trần Thị Bích Hạnh", "Tổ Tư vấn Học đường", "Thứ 4 (14:00 - 15:00)", "Trực tiếp tại phòng P.204", 1),
        ("slot_c2_03", "counselor_02", "ThS. Tâm lý Trần Thị Bích Hạnh", "Tổ Tư vấn Học đường", "Thứ 6 (09:00 - 10:00)", "Trực tuyến (Google Meet)", 1),
        ("slot_c2_04", "counselor_02", "ThS. Tâm lý Trần Thị Bích Hạnh", "Tổ Tư vấn Học đường", "Thứ 7 (08:30 - 09:30)", "Trực tuyến (Google Meet)", 0),
    ]

    bookings = [
        ("req_2610_01", 3, "counselor_01", "ThS. Tâm lý Nguyễn Văn An", "Phòng Tư vấn Tâm lý Sinh viên", "Thứ 4 (09:00 - 10:00)", "Trực tiếp tại phòng P.102", "khanhlinh.cntt@student.ctuet.edu.vn", "completed", "Áp lực đồ án tốt nghiệp và mất ngủ", "Đã tư vấn 45 phút, hẹn tái khám sau 2 tuần", 4),
        ("req_2610_02", 2, "counselor_01", "ThS. Tâm lý Nguyễn Văn An", "Phòng Tư vấn Tâm lý Sinh viên", "Thứ 5 (14:00 - 15:00)", "Trực tiếp tại phòng P.102", "hoangnam.cntt@student.ctuet.edu.vn", "confirmed", "Kỹ năng sắp xếp thời gian học và làm thêm", "Đã xác nhận tại P.102, em đến đúng giờ nhé", 26),
        ("req_2610_03", 6, "counselor_01", "ThS. Tâm lý Nguyễn Văn An", "Phòng Tư vấn Tâm lý Sinh viên", "Thứ 6 (15:30 - 16:30)", "Trực tuyến (Google Meet)", "thanhtung.ktxd@student.ctuet.edu.vn", "pending", "Hay lo âu trước kỳ thi giữa kỳ", "", 27),
        ("req_2610_04", 16, "counselor_01", "ThS. Tâm lý Nguyễn Văn An", "Phòng Tư vấn Tâm lý Sinh viên", "Thứ 2 (09:00 - 10:00)", "Trực tiếp tại phòng P.102", "huuphuc.ktck@student.ctuet.edu.vn", "confirmed", "Cần gặp sớm vì dạo này rất căng thẳng", "Ưu tiên xếp lịch sáng Thứ 2 tại P.102", 28),
        ("req_2610_05", 1, "counselor_01", "ThS. Tâm lý Nguyễn Văn An", "Phòng Tư vấn Tâm lý Sinh viên", "Thứ 4 (09:00 - 10:00)", "Trực tiếp tại phòng P.102", "minhanh.cntt@student.ctuet.edu.vn", "completed", "Tư vấn định hướng học tập năm 2", "Buổi trao đổi tích cực", 16),
        ("req_2610_06", 14, "counselor_01", "ThS. Tâm lý Nguyễn Văn An", "Phòng Tư vấn Tâm lý Sinh viên", "Thứ 5 (14:00 - 15:00)", "Trực tiếp tại phòng P.102", "ducmanh.ktck@student.ctuet.edu.vn", "canceled", "Trùng lịch thực hành nên xin hủy ca này", "", 22),
        ("req_2610_07", 18, "counselor_01", "ThS. Tâm lý Nguyễn Văn An", "Phòng Tư vấn Tâm lý Sinh viên", "Thứ 6 (15:30 - 16:30)", "Trực tuyến (Google Meet)", "thuytrang.lnn@student.ctuet.edu.vn", "pending", "Áp lực chuẩn bị ra trường", "", 29),
        ("req_2610_08", 8, "counselor_02", "ThS. Tâm lý Trần Thị Bích Hạnh", "Tổ Tư vấn Học đường", "Thứ 3 (09:30 - 10:30)", "Trực tiếp tại phòng P.204", "thaochi.kt@student.ctuet.edu.vn", "completed", "Áp lực gia đình và mất ngủ", "Đã gặp trực tiếp, hướng dẫn kế hoạch nghỉ ngơi", 15),
        ("req_2610_09", 10, "counselor_02", "ThS. Tâm lý Trần Thị Bích Hạnh", "Tổ Tư vấn Học đường", "Thứ 4 (14:00 - 15:00)", "Trực tiếp tại phòng P.204", "myduyen.kt@student.ctuet.edu.vn", "confirmed", "Khó hòa nhập với lớp mới", "Cô đã xác nhận lịch tại P.204 nhé", 27),
        ("req_2610_10", 12, "counselor_02", "ThS. Tâm lý Trần Thị Bích Hạnh", "Tổ Tư vấn Học đường", "Thứ 6 (09:00 - 10:00)", "Trực tuyến (Google Meet)", "phuongvy.qlcn@student.ctuet.edu.vn", "pending", "Giảm căng thẳng trước kỳ thi", "", 28),
        ("req_2610_11", 8, "counselor_02", "ThS. Tâm lý Trần Thị Bích Hạnh", "Tổ Tư vấn Học đường", "Thứ 4 (14:00 - 15:00)", "Trực tiếp tại phòng P.204", "thaochi.kt@student.ctuet.edu.vn", "pending", "Đặt lịch gặp lại lần 2", "", 29),
        ("req_2610_12", 17, "counselor_02", "ThS. Tâm lý Trần Thị Bích Hạnh", "Tổ Tư vấn Học đường", "Thứ 3 (09:30 - 10:30)", "Trực tiếp tại phòng P.204", "baotram.lnn@student.ctuet.edu.vn", "completed", "Kiểm soát lo âu khi thuyết trình", "Đã hoàn thành buổi hướng dẫn thực hành", 19),
        ("req_2610_13", 5, "counselor_02", "ThS. Tâm lý Trần Thị Bích Hạnh", "Tổ Tư vấn Học đường", "Thứ 6 (09:00 - 10:00)", "Trực tuyến (Google Meet)", "quocbao.ktxd@student.ctuet.edu.vn", "declined", "Tư vấn kỹ năng quản lý cảm xúc", "Cô có lịch họp đột xuất, mời em chọn ca Thứ 3 tuần tới", 24),
        ("req_2610_14", 19, "counselor_02", "ThS. Tâm lý Trần Thị Bích Hạnh", "Tổ Tư vấn Học đường", "Thứ 4 (14:00 - 15:00)", "Trực tiếp tại phòng P.204", "kimngan.cnshtp@student.ctuet.edu.vn", "confirmed", "Phương pháp thích nghi năm nhất", "Cô đã xác nhận lịch gặp chiều Thứ 4", 28),
    ]

    crises = [
        ("crs_2611_01", "CR-8A2F1C", "screening", "critical", "identified_emergency", "open", "CNTT", "Nam_4", "Điểm sàng lọc PHQ-9 ở mức cao kèm mất ngủ kéo dài", "0912345103", None, "", 30),
        ("crs_2611_02", "CR-4D9B2E", "chat", "critical", "anonymous_code", "open", "KT", "Nam_2", "Biểu hiện kiệt sức và quá tải tâm lý trong hội thoại AI", None, None, "", 29),
        ("crs_2611_03", "CR-7E1C5A", "screening", "high", "identified_emergency", "acknowledged", "KTCK", "Nam_3", "Điểm lo âu GAD-7 cao cần kết nối chuyên viên sớm", "0912345116", "counselor_01", "Đã gọi điện trấn an và xếp lịch gặp sáng Thứ 2.", 28),
        ("crs_2611_04", "CR-3F6A8B", "chat", "high", "anonymous_code", "in_progress", "KT", "Nam_2", "Chia sẻ áp lực gia đình kéo dài qua kênh ẩn danh", None, "counselor_02", "Đang theo dõi sát qua lịch hẹn tái khám tuần này.", 25),
        ("crs_2611_05", "CR-1B5D9F", "screening", "high", "identified_emergency", "resolved", "CNTT", "Nam_4", "Cảnh báo căng thẳng cao giai đoạn bảo vệ đề cương", "0912345103", "counselor_01", "Sinh viên đã gặp trực tiếp, tâm lý ổn định trở lại.", 12),
    ]

    articles = [
        ("art_01", "Học tập & Thi cử", "Kỹ thuật chia nhỏ mục tiêu ôn thi theo liệu pháp CBT", "Giảm quá tải trước kỳ thi bằng phương pháp chia nhỏ bài học thành chặng 25 phút.", "Phòng Tư vấn Tâm lý Sinh viên CTUET"),
        ("art_02", "Chăm sóc giấc ngủ", "Vệ sinh giấc ngủ cho sinh viên mùa đồ án", "Thiết lập giờ đi ngủ cố định và ngắt thiết bị xanh 45 phút trước khi ngủ.", "Cẩm nang Sức khỏe Tinh thần Sinh viên"),
        ("art_03", "Đồng hành & An toàn", "Khi nào nên kết nối Chuyên viên Tư vấn Tâm lý của Trường?", "Nhận diện sớm các dấu hiệu căng thẳng kéo dài hơn 2 tuần để tìm hỗ trợ kịp thời.", "Phòng Quản lý Sinh viên CTUET"),
        ("art_04", "Gia đình & Quan hệ", "Giao tiếp lành mạnh với gia đình về áp lực học tập", "Cách bày tỏ cảm xúc bằng câu 'Con cảm thấy...' để tăng thấu hiểu với cha mẹ.", "Tổ Tư vấn Học đường CTUET"),
        ("art_05", "Kỹ năng Sinh viên", "Quản lý thời gian khi vừa học đại học vừa đi làm thêm", "Áp dụng ma trận ưu tiên Eisenhower để giữ cân bằng học tập và nghỉ ngơi.", "Phòng Quản lý Sinh viên CTUET"),
        ("art_06", "Kỹ năng Tự chăm sóc", "Kỹ thuật Grounding 5-4-3-2-1 hạ nhiệt lo âu tức thì", "Đưa tâm trí trở về hiện tại qua 5 giác quan chỉ trong 2 phút thực hành.", "Tài liệu Giáo dục Tâm lý Học đường"),
        ("art_07", "Gia đình & Quan hệ", "Xây dựng mạng lưới bạn bè tích cực tại ký túc xá & giảng đường", "Gợi ý kết nối câu lạc bộ học thuật và nhóm học tập lành mạnh tại CTUET.", "Phòng Quản lý Sinh viên CTUET"),
    ]

    hotlines = [
        ("hotline_115", "Cấp cứu Y tế Toàn quốc", "115", "24/7", "Hỗ trợ y tế và khủng hoảng sức khỏe khẩn cấp toàn quốc"),
        ("hotline_111", "Tổng đài Quốc gia Bảo vệ & Hỗ trợ Khẩn cấp", "111", "24/7", "Đường dây nóng miễn phí hỗ trợ tâm lý và bảo vệ khẩn cấp"),
        ("hotline_campus_01", "Trực ban Tư vấn Tâm lý & QLSV CTUET", "0292-389-0115", "07:30 - 21:00 (Thứ 2 - Thứ 7)", "Trực ban nội bộ hỗ trợ sinh viên trong trường"),
    ]

    audits = [
        ("aud_01", 0, "admin_01", "UPDATE_MIN_GROUP_SIZE_POLICY (10)", "AnalyticsPolicy", "SUCCESS", '{"min_group_size": 10}'),
        ("aud_02", 1, "admin_01", "UPSERT_STAFF_ACCOUNT", "qlsv_01", "SUCCESS", "{}"),
        ("aud_03", 1, "admin_01", "UPSERT_STAFF_ACCOUNT", "counselor_01", "SUCCESS", "{}"),
        ("aud_04", 5, "qlsv_01", "UNIFIED_LOGIN (ctsv)", "AuthSession", "SUCCESS", "{}"),
        ("aud_05", 12, "crisis_guardrail", "CRISIS_ALERT_CREATED (screening:high:identified)", "CR-1B5D9F", "SUCCESS", "{}"),
        ("aud_06", 20, "qlsv_01", "ACCESS_PERSONAL_CLINICAL_DATA", "ChatMessages", "DENIED_STAFF_CLINICAL_ACCESS", "{}"),
        ("aud_07", 22, "counselor_02", "READ_COUNSELING_REQUEST_DENIED", "req_2610_02", "DENIED_CROSS_COUNSELOR", "{}"),
        ("aud_08", 29, "crisis_guardrail", "CRISIS_ALERT_CREATED (chat:critical:anonymous)", "CR-4D9B2E", "SUCCESS", "{}"),
        ("aud_09", 30, "crisis_guardrail", "CRISIS_ALERT_CREATED (screening:critical:identified)", "CR-8A2F1C", "SUCCESS", "{}"),
    ]

    pool = get_pg_pool()
    with pool.connection() as conn:
        with conn.cursor() as cur:
            col_meta = load_schema_columns(cur)
            if reset_requested:
                fq_tables = [f'{sc}."{tb}"' for (sc, tb) in sorted(col_meta.keys())]
                if fq_tables:
                    cur.execute("TRUNCATE TABLE " + ", ".join(fq_tables) + " RESTART IDENTITY CASCADE")

            # 1. Nhân sự (Idempotent Upsert)
            for sid, role, dname, unit in staffs:
                safe_insert(
                    cur,
                    col_meta,
                    "identity_vault",
                    "staff_accounts",
                    {
                        "staff_id": sid,
                        "role": role,
                        "display_name": dname,
                        "unit_name": unit,
                        "password_hash": pw_hash,
                        "is_active": 1,
                        "created_at": ts(0, 8, 0),
                    },
                    upsert_pk="staff_id",
                )

            consent_seq = 0
            mood_seq = 0
            act_seq = 0
            scr_seq = 0
            chat_seq = 0
            mem_seq = 0
            sched_seq = 0

            tools = ["PHQ-9", "GAD-7", "DASS-21"]
            max_scores = {"PHQ-9": 27, "GAD-7": 21, "DASS-21": 63}
            mood_labels = {
                1: "😔 Căng thẳng",
                2: "😟 Lo lắng",
                3: "😐 Hơi mệt",
                4: "😊 Ổn định",
                5: "🌟 Rất tích cực",
            }
            nicknames = ["Mây", "Nắng", "Trà Xanh", "Gió", "An Nhiên"]

            for idx, st in enumerate(students, start=1):
                email, full_name, faculty, year, tier, share_mode, phone, n_mood, n_scr, n_abn, n_chat, n_mem = st
                subj_id = f"subj_ctuet_{idx:02d}"
                user_id = f"usr_ctuet_{idx:02d}"

                safe_insert(
                    cur,
                    col_meta,
                    "anon_clinical",
                    "guest_sessions",
                    {
                        "guest_id": subj_id,
                        "subject_id": subj_id,
                        "companion_nickname": nicknames[idx % len(nicknames)],
                        "user_pronoun": "bạn",
                        "ai_pronoun": "mình",
                        "ai_tone": "ấm áp, gần gũi" if tier != "stable" else "nhẹ nhàng, khích lệ",
                        "notif_enabled": 1,
                        "reminder_time": "20:00",
                        "quiet_hours": "22:00 - 07:00",
                        "hide_sensitive_lockscreen": 1,
                        "created_at": ts(0, 9, idx),
                    },
                    upsert_pk="guest_id",
                )

                safe_insert(
                    cur,
                    col_meta,
                    "identity_vault",
                    "user_accounts",
                    {
                        "user_id": user_id,
                        "email": email,
                        "password_hash": pw_hash,
                        "full_name": full_name,
                        "faculty": faculty,
                        "academic_year": year,
                        "linked_guest_id": subj_id,
                        "created_at": ts(0, 9, idx),
                    },
                    upsert_pk="user_id",
                )

                purposes = [
                    "privacy_policy",
                    "crisis_escalation",
                    "screening",
                    "ai_memory",
                    "counseling_share",
                    "google_calendar_sync",
                ]
                emg_consent_id = ""
                mem_consent_id = ""
                scr_consent_id = ""
                cal_consent_id = ""
                for p_i, purpose in enumerate(purposes):
                    consent_seq += 1
                    cid = f"cns_{consent_seq:04d}"
                    if purpose == "crisis_escalation":
                        emg_consent_id = cid
                    elif purpose == "ai_memory":
                        mem_consent_id = cid
                    elif purpose == "screening":
                        scr_consent_id = cid
                    elif purpose == "google_calendar_sync":
                        cal_consent_id = cid
                    safe_insert(
                        cur,
                        col_meta,
                        "anon_clinical",
                        "consents",
                        {
                            "consent_id": cid,
                            "subject_id": subj_id,
                            "purpose": purpose,
                            "version": "v4.0-2026",
                            "decision": "accepted",
                            "created_at": ts(p_i, 9, 10),
                        },
                        upsert_pk="consent_id",
                    )

                safe_insert(
                    cur,
                    col_meta,
                    "anon_clinical",
                    "emergency_preferences",
                    {
                        "subject_id": subj_id,
                        "share_mode": share_mode,
                        "emergency_contact": phone,
                        "consent_id": emg_consent_id,
                        "updated_at": ts(15, 10, idx),
                    },
                    upsert_pk="subject_id",
                )

                # Mood entries
                for m_i in range(n_mood):
                    mood_seq += 1
                    day_off = min(30, int((m_i + 1) * (29 / max(1, n_mood))))
                    if tier == "stable":
                        lvl = [4, 5, 4, 3, 5][(idx + m_i) % 5]
                    elif tier == "moderate":
                        lvl = [3, 2, 3, 4, 2][(idx + m_i) % 5]
                    else:
                        lvl = 3 if m_i == n_mood - 1 else [1, 2, 2, 1][(idx + m_i) % 4]
                    safe_insert(
                        cur,
                        col_meta,
                        "anon_clinical",
                        "mood_entries",
                        {
                            "entry_id": f"mood_{mood_seq:04d}",
                            "subject_id": subj_id,
                            "mood_level": lvl,
                            "mood_choice": mood_labels[lvl],
                            "optional_note": f"Check-in ngày {day_off + 1}: trạng thái {mood_labels[lvl].lower()}.",
                            "recorded_at": ts(day_off, 20, (m_i * 5) % 55),
                        },
                    )

                # Activity progress
                n_act = 3 if idx <= 6 else 2
                acts = ["act_01", "act_02", "act_03"]
                for a_i in range(n_act):
                    act_seq += 1
                    aid = acts[a_i % len(acts)]
                    safe_insert(
                        cur,
                        col_meta,
                        "anon_clinical",
                        "activity_progress",
                        {
                            "progress_id": f"act_{act_seq:04d}",
                            "subject_id": subj_id,
                            "activity_id": aid,
                            "status": "completed",
                            "updated_at": ts(4 + a_i * 8, 21, 0),
                        },
                    )

                # Screening sessions (chính thức)
                for s_i in range(n_scr):
                    scr_seq += 1
                    tool = tools[(idx + s_i) % len(tools)]
                    mscore = max_scores[tool]
                    if tier == "stable":
                        score, lbl, attn = 4 + (s_i % 3), "Mức tối thiểu — bạn đang ổn", 0
                    elif tier == "moderate":
                        score, lbl, attn = 10 + (s_i % 4), "Mức trung bình — nên theo dõi thêm", 1
                    else:
                        score, lbl, attn = 17 + (s_i % 4), "Mức cần chú ý — nên kết nối chuyên gia tư vấn", 1
                    safe_insert(
                        cur,
                        col_meta,
                        "anon_clinical",
                        "screening_sessions",
                        {
                            "session_id": f"scr_{scr_seq:04d}",
                            "subject_id": subj_id,
                            "tool_id": tool,
                            "consent_id": scr_consent_id,
                            "faculty": faculty,
                            "academic_year": year,
                            "status": "completed",
                            "score": score,
                            "max_score": mscore,
                            "level_label": lbl,
                            "interpretation": "Kết quả sàng lọc tự nguyện chuẩn hóa (Rule-based Engine).",
                            "requires_attention": attn,
                            "answers_json": json.dumps([1, 2, 1, 1, 2, 1, 1]),
                            "demo_flag": 0,
                            "created_at": ts(6 + s_i * 9, 14, 20),
                            "completed_at": ts(6 + s_i * 9, 14, 28),
                        },
                        upsert_pk="session_id",
                    )

                for _ in range(n_abn):
                    scr_seq += 1
                    tool = tools[idx % len(tools)]
                    safe_insert(
                        cur,
                        col_meta,
                        "anon_clinical",
                        "screening_sessions",
                        {
                            "session_id": f"scr_{scr_seq:04d}",
                            "subject_id": subj_id,
                            "tool_id": tool,
                            "consent_id": scr_consent_id,
                            "faculty": faculty,
                            "academic_year": year,
                            "status": "abandoned",
                            "score": None,
                            "max_score": max_scores[tool],
                            "level_label": None,
                            "interpretation": None,
                            "requires_attention": 0,
                            "answers_json": json.dumps([1]),
                            "demo_flag": 0,
                            "created_at": ts(18, 16, 10),
                            "completed_at": None,
                        },
                    )

                # Chat sessions & messages
                chat_templates = {
                    "stable": [
                        (
                            "Lên kế hoạch học tập & kỹ năng",
                            "MindCheck • Học tập & Kỹ năng",
                            "Mình muốn chia lịch ôn thi cuối kỳ hợp lý để không bị dồn bài.",
                            "Mình gợi ý bạn chia từng chương thành phiên Pomodoro 25 phút và nghỉ 5 phút nhé!",
                            None,
                        ),
                        (
                            "Tán gẫu & gợi ý thư giãn cuối tuần",
                            "MindCheck • Đời sống & Tán gẫu",
                            "Cuối tuần này ở Cần Thơ có hoạt động nào nhẹ nhàng để thư giãn không?",
                            "Bạn có thể đi dạo bến Ninh Kiều buổi chiều mát hoặc đọc sách ở quán cà phê yên tĩnh nè.",
                            None,
                        ),
                    ],
                    "moderate": [
                        (
                            "Tháo gỡ áp lực đồ án & làm thêm",
                            "MindCheck • Tâm sự & CBT",
                            "Mình vừa làm đồ án vừa đi làm thêm nên dạo này khá mệt và khó tập trung.",
                            "Vừa chạy đồ án vừa đi làm thêm tốn rất nhiều sức lực. Bạn thử ưu tiên 1 đầu việc nhỏ nhất tối nay trước nhé.",
                            "suggest_screening",
                        ),
                        (
                            "Cân bằng kỳ vọng gia đình",
                            "MindCheck • Gia đình & Quan hệ",
                            "Mình hơi áp lực khi gia đình kỳ vọng điểm học kỳ này rất cao.",
                            "Áp lực từ kỳ vọng của gia đình thường khiến mình căng thẳng ngầm. Mình luôn ở đây lắng nghe bạn chia sẻ.",
                            None,
                        ),
                    ],
                    "high": [
                        (
                            "Tâm sự mất ngủ & quá tải kéo dài",
                            "MindCheck • Đồng hành & Hỗ trợ",
                            "Mấy tuần nay mình mất ngủ liên tục và cảm thấy rất kiệt sức vì áp lực dồn lại.",
                            "Cảm ơn bạn đã tin tưởng mở lòng. Khi mất ngủ kéo dài nhiều tuần, bạn cân nhắc trò chuyện cùng chuyên viên tâm lý của trường để được nâng đỡ kịp thời nhé.",
                            "suggest_screening",
                        ),
                    ],
                }
                last_session_id = ""
                for c_i in range(n_chat):
                    chat_seq += 1
                    title, badge, msg_text, ai_reply, action = chat_templates[tier][
                        c_i % len(chat_templates[tier])
                    ]
                    csid = f"chat_{chat_seq:04d}"
                    last_session_id = csid
                    safe_insert(
                        cur,
                        col_meta,
                        "anon_clinical",
                        "chat_sessions",
                        {
                            "session_id": csid,
                            "subject_id": subj_id,
                            "title": title,
                            "started_at": ts(20 + c_i * 4, 21, 10),
                        },
                        upsert_pk="session_id",
                    )
                    cache_payload = {
                        "reply": ai_reply,
                        "reply_text": ai_reply,
                        "topic_badge": badge,
                        "quick_replies": ["Kể thêm cho mình nghe", "Thử bài tập thở 4-4-4-4"],
                        "suggested_action": action,
                    }
                    safe_insert(
                        cur,
                        col_meta,
                        "anon_clinical",
                        "chat_messages",
                        {
                            "message_id": f"msg_{chat_seq:04d}",
                            "client_message_id": f"cmsg_seed_{chat_seq:04d}",
                            "session_id": csid,
                            "role": "user_and_assistant",
                            "text": msg_text,
                            "reply_type": "supportive_chat",
                            "quick_replies_json": json.dumps(cache_payload["quick_replies"], ensure_ascii=False),
                            "suggested_action": action,
                            "provider_badge": badge,
                            "response_cache_json": json.dumps(cache_payload, ensure_ascii=False),
                            "created_at": ts(20 + c_i * 4, 21, 12),
                        },
                        upsert_pk="message_id",
                    )

                # Approved memories
                mem_templates = {
                    "stable": ["Đang duy trì thói quen chạy bộ buổi chiều và học tập theo khung giờ cố định."],
                    "moderate": [
                        "Đang làm đồ án chuyên ngành song song với việc làm thêm cuối tuần.",
                        "Đang cân bằng giữa kỳ vọng học tập của gia đình và nhịp độ cá nhân.",
                    ],
                    "high": ["Đang trải qua giai đoạn mất ngủ kéo dài và chịu áp lực từ cả học tập lẫn gia đình."],
                }
                for mem_i in range(n_mem):
                    mem_seq += 1
                    m_text = mem_templates[tier][mem_i % len(mem_templates[tier])]
                    safe_insert(
                        cur,
                        col_meta,
                        "anon_clinical",
                        "approved_memories",
                        {
                            "memory_id": f"mem_{mem_seq:04d}",
                            "subject_id": subj_id,
                            "consent_id": mem_consent_id,
                            "text": m_text,
                            "updated_at": ts(22 + mem_i * 3, 21, 30),
                        },
                        upsert_pk="memory_id",
                    )

                # V4.1: Calendar Integration (Sandbox) + Upcoming Student Schedule Events (Identity Vault - 0% clinical linkage)
                now_iso_str = now_vn.astimezone(timezone.utc).isoformat()
                safe_insert(
                    cur,
                    col_meta,
                    "identity_vault",
                    "calendar_integrations",
                    {
                        "user_id": user_id,
                        "provider": "sandbox",
                        "calendar_email": email,
                        "encrypted_access_token": "",
                        "encrypted_refresh_token": "",
                        "token_expiry": "",
                        "scopes": "https://www.googleapis.com/auth/calendar.events",
                        "sync_status": "sandbox_active",
                        "consent_id": cal_consent_id,
                        "created_at": now_iso_str,
                        "updated_at": now_iso_str,
                    },
                    upsert_pk="user_id",
                )

                upcoming_templates = [
                    (
                        f"Ôn tập & Kiểm tra học phần chuyên ngành ({faculty})",
                        "exam",
                        1,
                        8,
                        0,
                        9,
                        30,
                        45,
                        "Chuẩn bị tài liệu tóm tắt chương trọng tâm trước 1 tối.",
                    ),
                    (
                        "Ca làm thêm buổi tối" if tier != "stable" else "Học nhóm đồ án học kỳ",
                        "work" if tier != "stable" else "study",
                        2,
                        18,
                        0,
                        21,
                        30,
                        30,
                        "Nhớ ăn nhẹ trước giờ bắt đầu và giữ giờ ngủ ổn định.",
                    ),
                ]
                for ev_title, ev_cat, plus_days, sh, sm, eh, em, rem_min, ev_note in upcoming_templates:
                    sched_seq += 1
                    ev_id = f"sch_seed_{sched_seq:04d}"
                    start_dt = (now_vn + timedelta(days=plus_days)).replace(hour=sh, minute=sm)
                    end_dt = (now_vn + timedelta(days=plus_days)).replace(hour=eh, minute=em)
                    deeplink = build_gcal_deeplink(ev_title, start_dt, end_dt, ev_note)
                    safe_insert(
                        cur,
                        col_meta,
                        "identity_vault",
                        "student_schedule_events",
                        {
                            "event_id": ev_id,
                            "user_id": user_id,
                            "proposal_id": f"prop_seed_{sched_seq:04d}",
                            "title": ev_title,
                            "category": ev_cat,
                            "start_time": start_dt.isoformat(),
                            "end_time": end_dt.isoformat(),
                            "reminder_minutes": rem_min,
                            "notes": ev_note,
                            "sync_mode": "sandbox",
                            "external_event_id": "",
                            "google_calendar_deeplink": deeplink,
                            "status": "scheduled",
                            "created_at": now_iso_str,
                            "updated_at": now_iso_str,
                        },
                        upsert_pk="event_id",
                    )

                # V4.2: Passive Mood Assessments (Anon Clinical - 0% PII, độc lập với screening_sessions)
                if tier == "stable":
                    p_phq, l_phq = 3, "Mức tối thiểu (0–4)"
                    p_gad, l_gad = 3, "Mức thấp (0–4)"
                    p_dep, l_dep = 2, "Bình thường"
                    p_anx, l_anx = 2, "Bình thường"
                    p_str, l_str = 4, "Bình thường"
                    conf, turns, nudge = "medium", 4, "none"
                    signals = [{"signal": "academic_planning", "weight": 0.6}]
                elif tier == "moderate":
                    p_phq, l_phq = 9, "Mức nhẹ (5–9)"
                    p_gad, l_gad = 9, "Mức nhẹ – trung bình (5–9)"
                    p_dep, l_dep = 7, "Mức nhẹ"
                    p_anx, l_anx = 8, "Mức trung bình"
                    p_str, l_str = 10, "Mức trung bình"
                    conf, turns, nudge = "medium", 5, "self_care_exercise"
                    signals = [
                        {"signal": "fatigue_low_energy", "weight": 1.3},
                        {"signal": "academic_work_overload", "weight": 1.5},
                    ]
                else:
                    p_phq, l_phq = 16, "Mức khá cao (15–19)"
                    p_gad, l_gad = 15, "Mức cao (15–21)"
                    p_dep, l_dep = 13, "Mức cao"
                    p_anx, l_anx = 14, "Mức cao"
                    p_str, l_str = 16, "Mức cao"
                    conf, turns, nudge = "high", 8, "suggest_counselor"
                    signals = [
                        {"signal": "sleep_disturbance", "weight": 2.1},
                        {"signal": "fatigue_low_energy", "weight": 1.9},
                        {"signal": "persistent_worry", "weight": 1.8},
                        {"signal": "academic_work_overload", "weight": 1.7},
                    ]

                safe_insert(
                    cur,
                    col_meta,
                    "anon_clinical",
                    "passive_mood_assessments",
                    {
                        "assessment_id": f"pma_seed_{idx:02d}",
                        "subject_id": subj_id,
                        "session_id": last_session_id,
                        "window_days": 14,
                        "signal_turns_count": turns,
                        "phq9_est": p_phq,
                        "phq9_level": l_phq,
                        "gad7_est": p_gad,
                        "gad7_level": l_gad,
                        "dass21_depression_est": p_dep,
                        "dass21_depression_level": l_dep,
                        "dass21_anxiety_est": p_anx,
                        "dass21_anxiety_level": l_anx,
                        "dass21_stress_est": p_str,
                        "dass21_stress_level": l_str,
                        "confidence": conf,
                        "detected_signals_json": json.dumps(signals, ensure_ascii=False),
                        "recommended_nudge": nudge,
                        "created_at": now_iso_str,
                        "updated_at": now_iso_str,
                    },
                    upsert_pk="assessment_id",
                )

            # 3. Counselor slots
            for sl_id, c_id, c_name, unit, sl_label, mode, avail in slots:
                safe_insert(
                    cur,
                    col_meta,
                    "identity_vault",
                    "counselor_slots",
                    {
                        "slot_id": sl_id,
                        "counselor_id": c_id,
                        "counselor_name": c_name,
                        "unit_name": unit,
                        "slot_label": sl_label,
                        "consultation_mode": mode,
                        "is_available": avail,
                        "updated_at": ts(10, 8, 0),
                    },
                    upsert_pk="slot_id",
                )

            # 4. Counseling requests
            for req_id, st_idx, c_id, c_name, unit, sl_time, mode, contact, status, snote, cnote, day_off in bookings:
                safe_insert(
                    cur,
                    col_meta,
                    "identity_vault",
                    "counseling_requests",
                    {
                        "request_id": req_id,
                        "idempotency_key": f"idem_{req_id}",
                        "unit_name": unit,
                        "counselor_id": c_id,
                        "counselor_name": c_name,
                        "slot_time": sl_time,
                        "consultation_mode": mode,
                        "contact_info": contact,
                        "status": status,
                        "student_note": snote,
                        "counselor_note": cnote,
                        "consent_id": f"cns_{(st_idx * 6 - 1):04d}",
                        "created_at": ts(day_off, 10, 0),
                        "updated_at": ts(day_off, 15, 0),
                    },
                    upsert_pk="request_id",
                )

            # 5. Crisis alerts (không chứa subject_id)
            for aid, ccode, src, rlvl, smode, stt, fac, yr, reason, contact, assigned, cnote, day_off in crises:
                safe_insert(
                    cur,
                    col_meta,
                    "identity_vault",
                    "crisis_alerts",
                    {
                        "alert_id": aid,
                        "case_code": ccode,
                        "source": src,
                        "risk_level": rlvl,
                        "share_mode": smode,
                        "status": stt,
                        "faculty": fac,
                        "academic_year": yr,
                        "summary_reason": reason,
                        "contact_info": contact,
                        "assigned_counselor_id": assigned,
                        "counselor_note": cnote,
                        "created_at": ts(day_off, 19, 30),
                        "updated_at": ts(day_off, 20, 0),
                    },
                    upsert_pk="alert_id",
                )

            # 6. Knowledge articles
            for art_id, cat, title, body, src in articles:
                safe_insert(
                    cur,
                    col_meta,
                    "identity_vault",
                    "knowledge_articles",
                    {
                        "id": art_id,
                        "category": cat,
                        "title": title,
                        "summary": body,
                        "content": body,
                        "verified_source": src,
                        "updated_at": ts(29, 9, 0),
                    },
                    upsert_pk="id",
                )

            # 7. Safety hotlines
            for hid, hname, hphone, hhours, hdesc in hotlines:
                safe_insert(
                    cur,
                    col_meta,
                    "identity_vault",
                    "safety_hotlines",
                    {
                        "hotline_id": hid,
                        "name": hname,
                        "phone": hphone,
                        "hours": hhours,
                        "description": hdesc,
                        "is_verified": 1,
                        "updated_at": ts(0, 8, 0),
                    },
                    upsert_pk="hotline_id",
                )

            # 8. Audit events
            for eid, day_off, actor, action, target, res, meta_json in audits:
                safe_insert(
                    cur,
                    col_meta,
                    "identity_vault",
                    "audit_events",
                    {
                        "event_id": eid,
                        "timestamp": ts(day_off, 11, 15),
                        "actor": actor,
                        "action": action,
                        "target": target,
                        "result": res,
                        "metadata_json": meta_json,
                    },
                    upsert_pk="event_id",
                )

        conn.commit()
    print("[OK] Seed idempotent 22 bang PostgreSQL 16 (identity_vault=11, anon_clinical=11) hoan tat!")


if __name__ == "__main__":
    main()
