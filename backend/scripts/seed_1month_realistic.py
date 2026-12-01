import hashlib
import json
import sys
from datetime import datetime, timedelta
from pathlib import Path

BACKEND_DIR = Path(__file__).resolve().parent.parent
if str(BACKEND_DIR) not in sys.path:
    sys.path.insert(0, str(BACKEND_DIR))

from app import main as app_main
from app.db_postgres import get_pg_pool, init_postgres_schemas


def compute_password_hash(raw_pw: str) -> str:
    for fn_name in ("hash_password", "_hash_password", "make_password_hash", "get_password_hash"):
        fn = getattr(app_main, fn_name, None)
        if callable(fn):
            try:
                return str(fn(raw_pw))
            except Exception:
                pass
    for attr in dir(app_main):
        low = attr.lower()
        if "hash" in low and "pass" in low:
            fn = getattr(app_main, attr, None)
            if callable(fn):
                try:
                    return str(fn(raw_pw))
                except Exception:
                    pass
    return hashlib.sha256(raw_pw.encode("utf-8")).hexdigest()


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


def safe_insert(cur, col_meta, schema: str, table: str, values: dict):
    cols_info = col_meta.get((schema, table))
    if not cols_info:
        return
    cols = []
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
            params.append(fallback)
    if not cols:
        return
    ph = ", ".join(["%s"] * len(cols))
    sql = f'INSERT INTO {schema}."{table}" ({", ".join(cols)}) VALUES ({ph}) ON CONFLICT DO NOTHING'
    cur.execute(sql, params)


def main():
    init_postgres_schemas()
    pw_hash = compute_password_hash("MindCheck@2026")
    base_day = datetime(2026, 10, 21, 8, 30, 0)

    def ts(day_offset: int, hour: int = 9, minute: int = 15) -> str:
        dt = base_day + timedelta(days=day_offset)
        dt = dt.replace(hour=hour, minute=minute, second=0)
        return dt.strftime("%Y-%m-%dT%H:%M:%SZ")

    students = [
        ("minhanh.cntt@student.ctuet.edu.vn", "Nguyễn Minh Anh", "CNTT", "Năm 2", "stable", "anonymous_code", "", 9, 2, 0, 2, 1),
        ("hoangnam.cntt@student.ctuet.edu.vn", "Trần Hoàng Nam", "CNTT", "Năm 3", "moderate", "anonymous_code", "", 10, 2, 1, 2, 2),
        ("khanhlinh.cntt@student.ctuet.edu.vn", "Lê Khánh Linh", "CNTT", "Năm 4", "high", "identified_emergency", "0912345103", 11, 2, 0, 1, 1),
        ("tuanhuy.cntt@student.ctuet.edu.vn", "Phạm Tuấn Huy", "CNTT", "Năm 1", "stable", "anonymous_code", "", 12, 2, 0, 2, 1),
        ("quocbao.ktxd@student.ctuet.edu.vn", "Võ Quốc Bảo", "KTXD", "Năm 3", "stable", "anonymous_code", "", 13, 3, 0, 2, 1),
        ("thanhtung.ktxd@student.ctuet.edu.vn", "Đặng Thanh Tùng", "KTXD", "Năm 2", "moderate", "identified_emergency", "0912345106", 8, 2, 0, 2, 2),
        ("ngocmai.ktxd@student.ctuet.edu.vn", "Huỳnh Ngọc Mai", "KTXD", "Năm 4", "stable", "anonymous_code", "", 9, 2, 1, 2, 1),
        ("thaochi.kt@student.ctuet.edu.vn", "Bùi Thảo Chi", "KT", "Năm 2", "high", "anonymous_code", "", 10, 3, 0, 1, 1),
        ("minhtri.kt@student.ctuet.edu.vn", "Ngô Minh Trí", "KT", "Năm 1", "stable", "anonymous_code", "", 11, 2, 0, 2, 1),
        ("myduyen.kt@student.ctuet.edu.vn", "Phan Mỹ Duyên", "KT", "Năm 3", "moderate", "identified_emergency", "0912345110", 12, 2, 0, 2, 2),
        ("giakhanh.qlcn@student.ctuet.edu.vn", "Đỗ Gia Khánh", "QLCN", "Năm 3", "stable", "anonymous_code", "", 13, 2, 0, 2, 1),
        ("phuongvy.qlcn@student.ctuet.edu.vn", "Lý Phương Vy", "QLCN", "Năm 2", "moderate", "anonymous_code", "", 8, 2, 1, 2, 2),
        ("anhkhoa.qlcn@student.ctuet.edu.vn", "Dương Anh Khoa", "QLCN", "Năm 4", "stable", "identified_emergency", "0912345113", 9, 2, 0, 2, 1),
        ("ducmanh.ktck@student.ctuet.edu.vn", "Trịnh Đức Mạnh", "KTCK", "Năm 2", "moderate", "anonymous_code", "", 10, 2, 0, 2, 2),
        ("tanphat.ktck@student.ctuet.edu.vn", "Mai Tấn Phát", "KTCK", "Năm 1", "stable", "anonymous_code", "", 11, 2, 0, 2, 1),
        ("huuphuc.ktck@student.ctuet.edu.vn", "Lưu Hữu Phúc", "KTCK", "Năm 3", "high", "identified_emergency", "0912345116", 12, 2, 0, 1, 1),
        ("baotram.lnn@student.ctuet.edu.vn", "Nguyễn Bảo Trâm", "LNN", "Năm 2", "stable", "anonymous_code", "", 13, 3, 1, 2, 1),
        ("thuytrang.lnn@student.ctuet.edu.vn", "Cao Thùy Trang", "LNN", "Năm 4", "moderate", "identified_emergency", "0912345118", 8, 2, 0, 2, 2),
        ("kimngan.cnshtp@student.ctuet.edu.vn", "Vũ Kim Ngân", "CNSHTP", "Năm 1", "stable", "anonymous_code", "", 9, 3, 0, 2, 1),
        ("nhathao.cnshtp@student.ctuet.edu.vn", "Tô Nhật Hào", "CNSHTP", "Năm 3", "stable", "anonymous_code", "", 10, 2, 0, 2, 1),
    ]

    staffs = [
        ("qlsv_01", "ctsv", "ThS. Phạm Minh Tuấn", "Phòng Quản lý Sinh viên"),
        ("qlsv_02", "ctsv", "CN. Lê Thị Hồng Ngọc", "Phòng Quản lý Sinh viên"),
        ("counselor_01", "counselor", "ThS. Tâm lý Nguyễn Văn An", "Phòng Tư vấn Tâm lý Sinh viên"),
        ("counselor_02", "counselor", "ThS. Tâm lý Trần Thị Bích Hạnh", "Tổ Tư vấn Học đường"),
        ("admin_01", "admin", "KS. Võ Thành Đạt", "Trung tâm Quản trị & An toàn Thông tin"),
    ]

    slots = [
        ("slot_c1_01", "counselor_01", "ThS. Tâm lý Nguyễn Văn An", "Thứ 2 (09:00 - 10:00)", "Trực tiếp tại phòng P.102", "Phòng P.102", 1),
        ("slot_c1_02", "counselor_01", "ThS. Tâm lý Nguyễn Văn An", "Thứ 4 (09:00 - 10:00)", "Trực tiếp tại phòng P.102", "Phòng P.102", 1),
        ("slot_c1_03", "counselor_01", "ThS. Tâm lý Nguyễn Văn An", "Thứ 5 (14:00 - 15:00)", "Trực tiếp tại phòng P.102", "Phòng P.102", 1),
        ("slot_c1_04", "counselor_01", "ThS. Tâm lý Nguyễn Văn An", "Thứ 6 (15:30 - 16:30)", "Trực tuyến (Google Meet)", "Google Meet", 1),
        ("slot_c2_01", "counselor_02", "ThS. Tâm lý Trần Thị Bích Hạnh", "Thứ 3 (09:30 - 10:30)", "Trực tiếp tại phòng P.204", "Phòng P.204", 1),
        ("slot_c2_02", "counselor_02", "ThS. Tâm lý Trần Thị Bích Hạnh", "Thứ 4 (14:00 - 15:00)", "Trực tiếp tại phòng P.204", "Phòng P.204", 1),
        ("slot_c2_03", "counselor_02", "ThS. Tâm lý Trần Thị Bích Hạnh", "Thứ 6 (09:00 - 10:00)", "Trực tuyến (Google Meet)", "Google Meet", 1),
        ("slot_c2_04", "counselor_02", "ThS. Tâm lý Trần Thị Bích Hạnh", "Thứ 7 (08:30 - 09:30)", "Trực tuyến (Google Meet)", "Google Meet", 0),
    ]

    bookings = [
        ("req_2610_01", 3, "counselor_01", "ThS. Tâm lý Nguyễn Văn An", "slot_c1_02", "Thứ 4 (09:00 - 10:00)", "Trực tiếp tại phòng P.102", "khanhlinh.cntt@student.ctuet.edu.vn", "completed", "Áp lực đồ án tốt nghiệp và mất ngủ", "Đã tư vấn 45 phút, hẹn tái khám sau 2 tuần", 4),
        ("req_2610_02", 2, "counselor_01", "ThS. Tâm lý Nguyễn Văn An", "slot_c1_03", "Thứ 5 (14:00 - 15:00)", "Trực tiếp tại phòng P.102", "hoangnam.cntt@student.ctuet.edu.vn", "confirmed", "Kỹ năng sắp xếp thời gian học và làm thêm", "Đã xác nhận tại P.102, em đến đúng giờ nhé", 26),
        ("req_2610_03", 6, "counselor_01", "ThS. Tâm lý Nguyễn Văn An", "slot_c1_04", "Thứ 6 (15:30 - 16:30)", "Trực tuyến (Google Meet)", "thanhtung.ktxd@student.ctuet.edu.vn", "pending", "Hay lo âu trước kỳ thi giữa kỳ", "", 27),
        ("req_2610_04", 16, "counselor_01", "ThS. Tâm lý Nguyễn Văn An", "slot_c1_01", "Thứ 2 (09:00 - 10:00)", "Trực tiếp tại phòng P.102", "huuphuc.ktck@student.ctuet.edu.vn", "confirmed", "Cần gặp sớm vì dạo này rất căng thẳng", "Ưu tiên xếp lịch sáng Thứ 2 tại P.102", 28),
        ("req_2610_05", 1, "counselor_01", "ThS. Tâm lý Nguyễn Văn An", "slot_c1_02", "Thứ 4 (09:00 - 10:00)", "Trực tiếp tại phòng P.102", "minhanh.cntt@student.ctuet.edu.vn", "completed", "Tư vấn định hướng học tập năm 2", "Buổi trao đổi tích cực", 16),
        ("req_2610_06", 14, "counselor_01", "ThS. Tâm lý Nguyễn Văn An", "slot_c1_03", "Thứ 5 (14:00 - 15:00)", "Trực tiếp tại phòng P.102", "ducmanh.ktck@student.ctuet.edu.vn", "canceled", "Trùng lịch thực hành nên xin hủy ca này", "", 22),
        ("req_2610_07", 18, "counselor_01", "ThS. Tâm lý Nguyễn Văn An", "slot_c1_04", "Thứ 6 (15:30 - 16:30)", "Trực tuyến (Google Meet)", "thuytrang.lnn@student.ctuet.edu.vn", "pending", "Áp lực chuẩn bị ra trường", "", 29),
        ("req_2610_08", 8, "counselor_02", "ThS. Tâm lý Trần Thị Bích Hạnh", "slot_c2_01", "Thứ 3 (09:30 - 10:30)", "Trực tiếp tại phòng P.204", "thaochi.kt@student.ctuet.edu.vn", "completed", "Áp lực gia đình và mất ngủ", "Đã gặp trực tiếp, hướng dẫn kế hoạch nghỉ ngơi", 15),
        ("req_2610_09", 10, "counselor_02", "ThS. Tâm lý Trần Thị Bích Hạnh", "slot_c2_02", "Thứ 4 (14:00 - 15:00)", "Trực tiếp tại phòng P.204", "myduyen.kt@student.ctuet.edu.vn", "confirmed", "Khó hòa nhập với lớp mới", "Cô đã xác nhận lịch tại P.204 nhé", 27),
        ("req_2610_10", 12, "counselor_02", "ThS. Tâm lý Trần Thị Bích Hạnh", "slot_c2_03", "Thứ 6 (09:00 - 10:00)", "Trực tuyến (Google Meet)", "phuongvy.qlcn@student.ctuet.edu.vn", "pending", "Giảm căng thẳng trước kỳ thi", "", 28),
        ("req_2610_11", 8, "counselor_02", "ThS. Tâm lý Trần Thị Bích Hạnh", "slot_c2_02", "Thứ 4 (14:00 - 15:00)", "Trực tiếp tại phòng P.204", "thaochi.kt@student.ctuet.edu.vn", "pending", "Đặt lịch gặp lại lần 2", "", 29),
        ("req_2610_12", 17, "counselor_02", "ThS. Tâm lý Trần Thị Bích Hạnh", "slot_c2_01", "Thứ 3 (09:30 - 10:30)", "Trực tiếp tại phòng P.204", "baotram.lnn@student.ctuet.edu.vn", "completed", "Kiểm soát lo âu khi thuyết trình", "Đã hoàn thành buổi hướng dẫn thực hành", 19),
        ("req_2610_13", 5, "counselor_02", "ThS. Tâm lý Trần Thị Bích Hạnh", "slot_c2_03", "Thứ 6 (09:00 - 10:00)", "Trực tuyến (Google Meet)", "quocbao.ktxd@student.ctuet.edu.vn", "declined", "Tư vấn kỹ năng quản lý cảm xúc", "Cô có lịch họp đột xuất, mời em chọn ca Thứ 3 tuần tới", 24),
        ("req_2610_14", 19, "counselor_02", "ThS. Tâm lý Trần Thị Bích Hạnh", "slot_c2_02", "Thứ 4 (14:00 - 15:00)", "Trực tiếp tại phòng P.204", "kimngan.cnshtp@student.ctuet.edu.vn", "confirmed", "Phương pháp thích nghi năm nhất", "Cô đã xác nhận lịch gặp chiều Thứ 4", 28),
    ]

    crises = [
        ("crs_2611_01", "CR-8A2F1C", "subj_ctuet_03", "screening", "critical", "identified_emergency", "open", "CNTT", "Năm 4", "Điểm sàng lọc PHQ-9 ở mức cao kèm mất ngủ kéo dài", "0912345103", None, "", 30),
        ("crs_2611_02", "CR-4D9B2E", "subj_ctuet_08", "chat", "critical", "anonymous_code", "open", "KT", "Năm 2", "Biểu hiện kiệt sức và quá tải tâm lý trong hội thoại AI", "", None, "", 29),
        ("crs_2611_03", "CR-7E1C5A", "subj_ctuet_16", "screening", "high", "identified_emergency", "acknowledged", "KTCK", "Năm 3", "Điểm lo âu GAD-7 cao cần kết nối chuyên viên sớm", "0912345116", "counselor_01", "Đã gọi điện trấn an và xếp lịch gặp sáng Thứ 2.", 28),
        ("crs_2611_04", "CR-3F6A8B", "subj_ctuet_08", "chat", "high", "anonymous_code", "in_progress", "KT", "Năm 2", "Chia sẻ áp lực gia đình kéo dài qua kênh ẩn danh", "", "counselor_02", "Đang theo dõi sát qua lịch hẹn tái khám tuần này.", 25),
        ("crs_2611_05", "CR-1B5D9F", "subj_ctuet_03", "screening", "high", "identified_emergency", "resolved", "CNTT", "Năm 4", "Cảnh báo căng thẳng cao giai đoạn bảo vệ đề cương", "0912345103", "counselor_01", "Sinh viên đã gặp trực tiếp, tâm lý ổn định trở lại.", 12),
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
        ("hotline_115", "Cấp cứu Y tế Toàn quốc", "115", "24/7", "Cố định Quốc gia", 1),
        ("hotline_111", "Tổng đài Quốc gia Bảo vệ & Hỗ trợ Khẩn cấp", "111", "24/7", "Cố định Quốc gia", 1),
        ("hotline_campus_01", "Trực ban Tư vấn Tâm lý & QLSV CTUET", "0292-389-0115", "07:30 - 21:00 (Thứ 2 - Thứ 7)", "Trực ban nội bộ trường", 0),
    ]

    audits = [
        ("aud_01", 0, "admin_01", "UPDATE_MIN_GROUP_SIZE_POLICY (10)", "AnalyticsPolicy", "SUCCESS"),
        ("aud_02", 1, "admin_01", "UPSERT_STAFF_ACCOUNT", "qlsv_01", "SUCCESS"),
        ("aud_03", 1, "admin_01", "UPSERT_STAFF_ACCOUNT", "qlsv_02", "SUCCESS"),
        ("aud_04", 1, "admin_01", "UPSERT_STAFF_ACCOUNT", "counselor_01", "SUCCESS"),
        ("aud_05", 1, "admin_01", "UPSERT_STAFF_ACCOUNT", "counselor_02", "SUCCESS"),
        ("aud_06", 5, "qlsv_01", "UNIFIED_LOGIN (ctsv)", "AuthSession", "SUCCESS"),
        ("aud_07", 5, "qlsv_01", "UPSERT_KNOWLEDGE_ARTICLE", "art_04", "SUCCESS"),
        ("aud_08", 8, "qlsv_02", "UNIFIED_LOGIN (ctsv)", "AuthSession", "SUCCESS"),
        ("aud_09", 8, "qlsv_02", "UPSERT_KNOWLEDGE_ARTICLE", "art_05", "SUCCESS"),
        ("aud_10", 10, "counselor_01", "CREATE_COUNSELOR_SLOT", "slot_c1_01", "SUCCESS"),
        ("aud_11", 10, "counselor_02", "CREATE_COUNSELOR_SLOT", "slot_c2_01", "SUCCESS"),
        ("aud_12", 12, "crisis_guardrail", "CRISIS_ALERT_CREATED (screening:high:identified)", "CR-1B5D9F", "SUCCESS"),
        ("aud_13", 12, "counselor_01", "UPDATE_CRISIS_ALERT (resolved)", "crs_2611_05", "SUCCESS"),
        ("aud_14", 12, "counselor_01", "UPDATE_BOOKING_STATUS (completed)", "req_2610_01", "SUCCESS"),
        ("aud_15", 15, "counselor_02", "UPDATE_BOOKING_STATUS (completed)", "req_2610_08", "SUCCESS"),
        ("aud_16", 16, "counselor_01", "UPDATE_BOOKING_STATUS (completed)", "req_2610_05", "SUCCESS"),
        ("aud_17", 19, "counselor_02", "UPDATE_BOOKING_STATUS (completed)", "req_2610_12", "SUCCESS"),
        ("aud_18", 20, "qlsv_01", "ACCESS_PERSONAL_CLINICAL_DATA", "ChatMessages", "DENIED_STAFF_CLINICAL_ACCESS"),
        ("aud_19", 22, "counselor_02", "READ_COUNSELING_REQUEST_DENIED", "req_2610_02", "DENIED_CROSS_COUNSELOR"),
        ("aud_20", 24, "counselor_02", "UPDATE_BOOKING_STATUS (declined)", "req_2610_13", "SUCCESS"),
        ("aud_21", 25, "crisis_guardrail", "CRISIS_ALERT_CREATED (chat:high:anonymous)", "CR-3F6A8B", "SUCCESS"),
        ("aud_22", 25, "counselor_02", "UPDATE_CRISIS_ALERT (in_progress)", "crs_2611_04", "SUCCESS"),
        ("aud_23", 26, "counselor_01", "UPDATE_BOOKING_STATUS (confirmed)", "req_2610_02", "SUCCESS"),
        ("aud_24", 27, "counselor_02", "UPDATE_BOOKING_STATUS (confirmed)", "req_2610_09", "SUCCESS"),
        ("aud_25", 28, "counselor_01", "UPDATE_BOOKING_STATUS (confirmed)", "req_2610_04", "SUCCESS"),
        ("aud_26", 28, "counselor_02", "UPDATE_BOOKING_STATUS (confirmed)", "req_2610_14", "SUCCESS"),
        ("aud_27", 28, "crisis_guardrail", "CRISIS_ALERT_CREATED (screening:high:identified)", "CR-7E1C5A", "SUCCESS"),
        ("aud_28", 28, "counselor_01", "UPDATE_CRISIS_ALERT (acknowledged)", "crs_2611_03", "SUCCESS"),
        ("aud_29", 29, "crisis_guardrail", "CRISIS_ALERT_CREATED (chat:critical:anonymous)", "CR-4D9B2E", "SUCCESS"),
        ("aud_30", 29, "admin_01", "UNIFIED_LOGIN (admin)", "AuthSession", "SUCCESS"),
        ("aud_31", 29, "qlsv_02", "UPSERT_KNOWLEDGE_ARTICLE", "art_07", "SUCCESS"),
        ("aud_32", 30, "crisis_guardrail", "CRISIS_ALERT_CREATED (screening:critical:identified)", "CR-8A2F1C", "SUCCESS"),
    ]

    pool = get_pg_pool()
    with pool.connection() as conn:
        with conn.cursor() as cur:
            col_meta = load_schema_columns(cur)
            fq_tables = [f'{sc}."{tb}"' for (sc, tb) in sorted(col_meta.keys())]
            if fq_tables:
                cur.execute("TRUNCATE TABLE " + ", ".join(fq_tables) + " RESTART IDENTITY CASCADE")

            # 1. Nhân sự
            for sid, role, dname, unit in staffs:
                safe_insert(cur, col_meta, "identity_vault", "staff_accounts", {
                    "staff_id": sid,
                    "role": role,
                    "display_name": dname,
                    "full_name": dname,
                    "unit_name": unit,
                    "department": unit,
                    "password_hash": pw_hash,
                    "hashed_password": pw_hash,
                    "is_active": 1,
                    "created_at": ts(0, 8, 0),
                    "updated_at": ts(0, 8, 0),
                })

            # 2. Sinh viên + Hồ sơ ẩn danh + Đồng thuận + Bảo vệ khẩn cấp + Mood + Sàng lọc + Chat + Trí nhớ + Bài tập
            consent_seq = 0
            mood_seq = 0
            act_seq = 0
            scr_seq = 0
            chat_seq = 0
            mem_seq = 0

            tools = ["PHQ-9", "GAD-7", "DASS-21"]
            mood_labels = {1: "Căng thẳng", 2: "Lo lắng", 3: "Hơi mệt", 4: "Ổn định", 5: "Rất tích cực"}
            nicknames = ["Mây", "Nắng", "Trà Xanh", "Gió", "An Nhiên"]

            for idx, st in enumerate(students, start=1):
                email, full_name, faculty, year, tier, share_mode, phone, n_mood, n_scr, n_abn, n_chat, n_mem = st
                subj_id = f"subj_ctuet_{idx:02d}"
                user_id = f"usr_ctuet_{idx:02d}"

                safe_insert(cur, col_meta, "anon_clinical", "guest_sessions", {
                    "subject_id": subj_id,
                    "guest_id": subj_id,
                    "companion_nickname": nicknames[idx % len(nicknames)],
                    "nickname": nicknames[idx % len(nicknames)],
                    "pronoun_style": "Mình - Bạn",
                    "ai_tone": "Ấm áp & lắng nghe" if tier != "stable" else "Tích cực & gần gũi",
                    "reminder_enabled": 1,
                    "faculty": faculty,
                    "academic_year": year,
                    "created_at": ts(0, 9, idx),
                    "updated_at": ts(29, 20, idx),
                })

                safe_insert(cur, col_meta, "identity_vault", "user_accounts", {
                    "user_id": user_id,
                    "id": user_id,
                    "subject_id": subj_id,
                    "email": email,
                    "password_hash": pw_hash,
                    "hashed_password": pw_hash,
                    "full_name": full_name,
                    "display_name": full_name,
                    "faculty": faculty,
                    "academic_year": year,
                    "is_active": 1,
                    "created_at": ts(0, 9, idx),
                    "updated_at": ts(0, 9, idx),
                })

                # Consents (6-7 mục mỗi sinh viên -> tổng 128)
                purposes = ["privacy_policy", "emergency_protection", "screening_anon", "ai_memory", "mood_journal", "counseling_whitelist"]
                if idx <= 8:
                    purposes.append("campus_analytics_k10")
                emg_consent_id = ""
                mem_consent_id = ""
                for p_i, purpose in enumerate(purposes):
                    consent_seq += 1
                    cid = f"cns_{consent_seq:04d}"
                    if purpose == "emergency_protection":
                        emg_consent_id = cid
                    if purpose == "ai_memory":
                        mem_consent_id = cid
                    safe_insert(cur, col_meta, "anon_clinical", "consents", {
                        "consent_id": cid,
                        "id": cid,
                        "subject_id": subj_id,
                        "purpose": purpose,
                        "version": "v2.0",
                        "decision": "accepted",
                        "accepted": 1,
                        "created_at": ts(p_i, 9, 10),
                        "recorded_at": ts(p_i, 9, 10),
                        "updated_at": ts(p_i, 9, 10),
                    })

                safe_insert(cur, col_meta, "anon_clinical", "emergency_preferences", {
                    "subject_id": subj_id,
                    "share_mode": share_mode,
                    "emergency_contact": phone,
                    "contact_info": phone,
                    "consent_id": emg_consent_id,
                    "created_at": ts(1, 10, idx),
                    "updated_at": ts(15, 10, idx),
                })

                # Mood entries (tổng 208)
                for m_i in range(n_mood):
                    mood_seq += 1
                    day_off = min(30, int((m_i + 1) * (29 / max(1, n_mood))))
                    if tier == "stable":
                        lvl = [4, 5, 4, 3, 5][(idx + m_i) % 5]
                    elif tier == "moderate":
                        lvl = [3, 2, 3, 4, 2][(idx + m_i) % 5]
                    else:
                        lvl = 3 if m_i == n_mood - 1 else [1, 2, 2, 1][(idx + m_i) % 4]
                    safe_insert(cur, col_meta, "anon_clinical", "mood_entries", {
                        "entry_id": f"mood_{mood_seq:04d}",
                        "id": f"mood_{mood_seq:04d}",
                        "subject_id": subj_id,
                        "mood_level": lvl,
                        "mood_score": lvl,
                        "mood_choice": mood_labels[lvl],
                        "mood_label": mood_labels[lvl],
                        "note": f"Check-in ngày {day_off + 1}: trạng thái {mood_labels[lvl].lower()}.",
                        "optional_note": f"Check-in ngày {day_off + 1}: trạng thái {mood_labels[lvl].lower()}.",
                        "recorded_at": ts(day_off, 20, (m_i * 5) % 55),
                        "created_at": ts(day_off, 20, (m_i * 5) % 55),
                    })

                # Activity progress (2-3 bài mỗi SV -> tổng 46)
                n_act = 3 if idx <= 6 else 2
                acts = [("breath_4444", "Hít thở hộp 4-4-4-4"), ("cbt_reframe", "Ghi chép nhận thức CBT"), ("grounding_54321", "Grounding 5-4-3-2-1")]
                for a_i in range(n_act):
                    act_seq += 1
                    aid, atitle = acts[a_i % len(acts)]
                    safe_insert(cur, col_meta, "anon_clinical", "activity_progress", {
                        "progress_id": f"act_{act_seq:04d}",
                        "id": f"act_{act_seq:04d}",
                        "subject_id": subj_id,
                        "activity_id": aid,
                        "activity_type": aid,
                        "title": atitle,
                        "status": "completed",
                        "duration_seconds": 180 + a_i * 60,
                        "completed_at": ts(4 + a_i * 8, 21, 0),
                        "created_at": ts(4 + a_i * 8, 21, 0),
                        "updated_at": ts(4 + a_i * 8, 21, 0),
                    })

                # Screening sessions (44 completed + 4 abandoned = 48)
                for s_i in range(n_scr):
                    scr_seq += 1
                    tool = tools[(idx + s_i) % len(tools)]
                    if tier == "stable":
                        score, sev, attn = 4 + (s_i % 3), "minimal", 0
                    elif tier == "moderate":
                        score, sev, attn = 10 + (s_i % 4), "moderate", 0
                    else:
                        score, sev, attn = 17 + (s_i % 4), "severe", 1
                    safe_insert(cur, col_meta, "anon_clinical", "screening_sessions", {
                        "session_id": f"scr_{scr_seq:04d}",
                        "id": f"scr_{scr_seq:04d}",
                        "subject_id": subj_id,
                        "tool_id": tool,
                        "tool_name": tool,
                        "faculty": faculty,
                        "academic_year": year,
                        "status": "completed",
                        "score": score,
                        "total_score": score,
                        "severity": sev,
                        "risk_level": "high" if attn else ("moderate" if tier == "moderate" else "low"),
                        "requires_attention": attn,
                        "answers_json": json.dumps([1, 2, 1, 1, 2]),
                        "created_at": ts(6 + s_i * 9, 14, 20),
                        "completed_at": ts(6 + s_i * 9, 14, 28),
                        "updated_at": ts(6 + s_i * 9, 14, 28),
                    })

                for _ in range(n_abn):
                    scr_seq += 1
                    tool = tools[idx % len(tools)]
                    safe_insert(cur, col_meta, "anon_clinical", "screening_sessions", {
                        "session_id": f"scr_{scr_seq:04d}",
                        "id": f"scr_{scr_seq:04d}",
                        "subject_id": subj_id,
                        "tool_id": tool,
                        "tool_name": tool,
                        "faculty": faculty,
                        "academic_year": year,
                        "status": "abandoned",
                        "score": None,
                        "total_score": None,
                        "severity": None,
                        "risk_level": "none",
                        "requires_attention": 0,
                        "answers_json": json.dumps([1]),
                        "created_at": ts(18, 16, 10),
                        "completed_at": None,
                        "updated_at": ts(18, 16, 12),
                    })

                # Chat sessions & messages (tổng 37 phiên)
                chat_templates = {
                    "stable": [
                        ("Lên kế hoạch học tập & kỹ năng", "Học tập", "Mình muốn chia lịch ôn thi cuối kỳ hợp lý để không bị dồn bài.", "Chia nhỏ mục tiêu 25 phút"),
                        ("Tán gẫu & gợi ý giải trí cuối tuần", "Đời sống", "Cuối tuần này ở Cần Thơ có hoạt động nào nhẹ nhàng để thư giãn không?", None),
                    ],
                    "moderate": [
                        ("Tháo gỡ áp lực đồ án & làm thêm", "Tâm sự CBT", "Mình vừa làm đồ án vừa đi làm thêm nên dạo này khá mệt và khó tập trung.", "Thử bài tập thở 4-4-4-4"),
                        ("Cân bằng kỳ vọng gia đình", "Gia đình", "Mình hơi áp lực khi gia đình kỳ vọng điểm học kỳ này rất cao.", "Đọc bài viết giao tiếp lành mạnh"),
                    ],
                    "high": [
                        ("Tâm sự mất ngủ & quá tải kéo dài", "Hỗ trợ ưu tiên", "Mấy tuần nay mình mất ngủ liên tục và cảm thấy rất kiệt sức vì áp lực dồn lại.", "Kết nối Chuyên viên tâm lý"),
                    ],
                }
                for c_i in range(n_chat):
                    chat_seq += 1
                    title, badge, msg_text, action = chat_templates[tier][c_i % len(chat_templates[tier])]
                    csid = f"chat_{chat_seq:04d}"
                    safe_insert(cur, col_meta, "anon_clinical", "chat_sessions", {
                        "session_id": csid,
                        "id": csid,
                        "subject_id": subj_id,
                        "title": title,
                        "mode": badge,
                        "topic": badge,
                        "created_at": ts(10 + c_i * 10, 21, 10),
                        "updated_at": ts(10 + c_i * 10, 21, 25),
                    })
                    safe_insert(cur, col_meta, "anon_clinical", "chat_messages", {
                        "message_id": f"msg_{chat_seq:04d}",
                        "id": f"msg_{chat_seq:04d}",
                        "session_id": csid,
                        "subject_id": subj_id,
                        "sender": "user",
                        "role": "user",
                        "text": msg_text,
                        "content": msg_text,
                        "provider_badge": badge,
                        "suggested_action": action,
                        "risk_flag": "high" if tier == "high" else "none",
                        "created_at": ts(10 + c_i * 10, 21, 12),
                    })

                # Approved memories (tổng 26)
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
                    safe_insert(cur, col_meta, "anon_clinical", "approved_memories", {
                        "memory_id": f"mem_{mem_seq:04d}",
                        "id": f"mem_{mem_seq:04d}",
                        "subject_id": subj_id,
                        "consent_id": mem_consent_id,
                        "category": "context",
                        "text": m_text,
                        "content": m_text,
                        "created_at": ts(12 + mem_i * 5, 21, 30),
                        "updated_at": ts(12 + mem_i * 5, 21, 30),
                    })

            # 3. Counselor slots (8 khung giờ)
            for sl_id, c_id, c_name, sl_time, mode, loc, avail in slots:
                safe_insert(cur, col_meta, "identity_vault", "counselor_slots", {
                    "slot_id": sl_id,
                    "id": sl_id,
                    "counselor_id": c_id,
                    "counselor_name": c_name,
                    "slot_time": sl_time,
                    "time_label": sl_time,
                    "consultation_mode": mode,
                    "mode": mode,
                    "location": loc,
                    "is_available": avail,
                    "is_active": avail,
                    "status": "open" if avail else "closed",
                    "created_at": ts(10, 8, 0),
                    "updated_at": ts(10, 8, 0),
                })

            # 4. Counseling requests (14 lịch hẹn)
            for req_id, st_idx, c_id, c_name, sl_id, sl_time, mode, contact, status, snote, cnote, day_off in bookings:
                safe_insert(cur, col_meta, "identity_vault", "counseling_requests", {
                    "request_id": req_id,
                    "id": req_id,
                    "subject_id": f"subj_ctuet_{st_idx:02d}",
                    "counselor_id": c_id,
                    "counselor_name": c_name,
                    "slot_id": sl_id,
                    "slot_time": sl_time,
                    "consultation_mode": mode,
                    "mode": mode,
                    "contact_info": contact,
                    "student_contact": contact,
                    "status": status,
                    "student_note": snote,
                    "note": snote,
                    "counselor_note": cnote,
                    "consent_id": f"cns_{(st_idx * 6):04d}",
                    "created_at": ts(day_off, 10, 0),
                    "updated_at": ts(day_off, 15, 0),
                })

            # 5. Crisis alerts (5 ca cảnh báo)
            for aid, ccode, subj, src, rlvl, smode, stt, fac, yr, reason, contact, assigned, cnote, day_off in crises:
                safe_insert(cur, col_meta, "identity_vault", "crisis_alerts", {
                    "alert_id": aid,
                    "id": aid,
                    "case_code": ccode,
                    "subject_id": subj,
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
                })

            # 6. Knowledge articles (7 bài)
            for art_id, cat, title, body, src in articles:
                safe_insert(cur, col_meta, "identity_vault", "knowledge_articles", {
                    "id": art_id,
                    "article_id": art_id,
                    "category": cat,
                    "title": title,
                    "summary": body,
                    "content": body,
                    "body": body,
                    "verified_source": src,
                    "source": src,
                    "is_published": 1,
                    "created_at": ts(5, 9, 0),
                    "updated_at": ts(29, 9, 0),
                })

            # 7. Safety hotlines (3 số)
            for hid, hname, hphone, hhours, hdesc, isnat in hotlines:
                safe_insert(cur, col_meta, "identity_vault", "safety_hotlines", {
                    "hotline_id": hid,
                    "id": hid,
                    "name": hname,
                    "phone": hphone,
                    "hours": hhours,
                    "description": hdesc,
                    "is_national": isnat,
                    "is_active": 1,
                    "created_at": ts(0, 8, 0),
                    "updated_at": ts(0, 8, 0),
                })

            # 8. Audit events (32 dòng)
            for eid, day_off, actor, action, target, res in audits:
                safe_insert(cur, col_meta, "identity_vault", "audit_events", {
                    "event_id": eid,
                    "id": eid,
                    "timestamp": ts(day_off, 11, 15),
                    "created_at": ts(day_off, 11, 15),
                    "actor": actor,
                    "action": action,
                    "target": target,
                    "result": res,
                    "details": f"{action} -> {res}",
                })

        conn.commit()
    print("[OK] Da nap tron bo du lieu thuc te 30 ngay vao PostgreSQL 16 (identity_vault + anon_clinical)!")


if __name__ == "__main__":
    main()