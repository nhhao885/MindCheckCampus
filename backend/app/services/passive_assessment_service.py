"""
MindCheck Campus v4 — Passive 3-Scale Mood Assessment Service (Layer 3)
- Chạy bất đồng bộ trong BackgroundTasks (0ms chặn luồng trả lời chatbot).
- Phân tích tín hiệu hành vi/cảm xúc tiếng Việt trên cửa sổ trượt 14 ngày có hệ số suy giảm theo thời gian.
- Tuyệt đối KHÔNG lưu trích dẫn hội thoại hay PII vào anon_clinical.passive_mood_assessments.
- Tuyệt đối KHÔNG ghi đè hay trộn vào anon_clinical.screening_sessions (bảo toàn k-Anonymity cho Phòng QLSV).
"""

from datetime import datetime, timedelta, timezone
import json
import logging
import math
import unicodedata
import uuid
from typing import Any, Callable, Dict, List, Optional, Tuple

logger = logging.getLogger("mindcheck.passive_assessment")

PASSIVE_ASSESSMENT_DISCLAIMER = (
    "Chỉ số ước lượng tham khảo từ nội dung trò chuyện hằng ngày, "
    "không thay thế thang đo chuẩn hóa hay chẩn đoán y khoa."
)


def _strip_accents(text: str) -> str:
    decomposed = unicodedata.normalize("NFD", (text or "").replace("đ", "d").replace("Đ", "D"))
    return "".join(ch for ch in decomposed if unicodedata.category(ch) != "Mn").lower()


# Bản đồ tín hiệu biểu hiện ẩn danh -> đóng góp trọng số cơ sở cho (PHQ-9, GAD-7, DASS-Dep, DASS-Anx, DASS-Stress)
SIGNAL_RULES: List[Tuple[str, Tuple[str, ...], Tuple[float, float, float, float, float]]] = [
    (
        "sleep_disturbance",
        (
            "mat ngu",
            "kho ngu",
            "thuc trang",
            "tran troc",
            "thieu ngu",
            "ngu chap chon",
            "ngu khong ngon",
            "khong ngu duoc",
            "thuc khuya",
        ),
        (2.4, 1.2, 1.2, 1.0, 1.8),
    ),
    (
        "fatigue_low_energy",
        (
            "kiet suc",
            "met moi",
            "duoi suc",
            "het nang luong",
            "ra roi",
            "qua suc",
            "ue oai",
            "khong con suc",
            "met qua",
        ),
        (2.2, 1.0, 1.6, 0.8, 1.8),
    ),
    (
        "anhedonia",
        (
            "mat hung thu",
            "chan nan",
            "chang thiet",
            "khong con dong luc",
            "trong rong",
            "vo vi",
            "chan hoc",
            "bo cuoc",
        ),
        (2.5, 0.8, 2.4, 0.6, 1.2),
    ),
    (
        "low_mood_sadness",
        (
            "buon ba",
            "buon qua",
            "tui than",
            "tuyet vong",
            "nang long",
            "co don",
            "lac long",
            "khoc",
        ),
        (2.3, 0.9, 2.3, 0.9, 1.1),
    ),
    (
        "self_blame",
        (
            "tu trach",
            "kem coi",
            "that bai",
            "vo dung",
            "thay minh te",
            "co loi",
            "khong bang ai",
        ),
        (2.4, 1.1, 2.5, 1.0, 1.2),
    ),
    (
        "concentration_difficulty",
        (
            "kho tap trung",
            "khong tap trung",
            "dau oc trong rong",
            "hoc khong vao",
            "xao nhang",
            "hay quen",
        ),
        (1.8, 1.5, 1.2, 1.2, 1.8),
    ),
    (
        "persistent_worry",
        (
            "lo lang",
            "lo au",
            "bat an",
            "so rot",
            "so khong kip",
            "lo qua",
            "hoi hop",
            "hoang mang",
            "so hai",
            "lo do an",
        ),
        (1.1, 2.6, 0.9, 2.4, 2.0),
    ),
    (
        "restlessness_tension",
        (
            "bon chon",
            "cang cung",
            "cang thang",
            "stress",
            "kho thu gian",
            "but rut",
            "cau gat",
            "buc boi",
            "tim dap nhanh",
            "kho tho",
            "hoang loan",
        ),
        (1.2, 2.5, 1.0, 2.3, 2.6),
    ),
    (
        "academic_work_overload",
        (
            "qua tai",
            "ngap dau",
            "don bai",
            "deadline",
            "ap luc do an",
            "ap luc thi",
            "ap luc hoc",
            "vua hoc vua lam",
            "ca lam them met",
            "chay do an",
        ),
        (1.3, 1.9, 1.1, 1.5, 2.5),
    ),
]

POSITIVE_RECOVERY_CUES: Tuple[str, ...] = (
    "do hon roi",
    "ngu ngon hon",
    "thay on hon",
    "de chiu hon",
    "nhe long hon",
    "thoai mai hon",
    "het cang thang",
)


def _parse_iso_utc(raw_ts: str) -> datetime:
    try:
        dt = datetime.fromisoformat((raw_ts or "").replace("Z", "+00:00"))
        if dt.tzinfo is None:
            return dt.replace(tzinfo=timezone.utc)
        return dt.astimezone(timezone.utc)
    except Exception:
        return datetime.now(timezone.utc)


def extract_turn_signals(text: str) -> Tuple[List[str], bool]:
    """Trích xuất danh sách mã tín hiệu ẩn danh từ 1 lượt tin nhắn sinh viên."""
    norm = _strip_accents(text)
    if not norm:
        return [], False
    matched: List[str] = []
    for code, phrases, _ in SIGNAL_RULES:
        if any(p in norm for p in phrases):
            matched.append(code)
    has_recovery = any(cue in norm for cue in POSITIVE_RECOVERY_CUES)
    return matched, has_recovery


def _phq9_level_label(score: int) -> str:
    if score <= 4:
        return "Mức tối thiểu (0–4)"
    if score <= 9:
        return "Mức nhẹ (5–9)"
    if score <= 14:
        return "Mức trung bình (10–14)"
    if score <= 19:
        return "Mức khá cao (15–19)"
    return "Mức cao (20–27)"


def _gad7_level_label(score: int) -> str:
    if score <= 4:
        return "Mức thấp (0–4)"
    if score <= 9:
        return "Mức nhẹ (5–9)"
    if score <= 14:
        return "Mức trung bình (10–14)"
    return "Mức cao (15–21)"


def _dass_subscale_level(raw_subscale_0_21: int, dimension: str) -> str:
    # DASS-21 chuẩn nhân đôi raw (0-42); tại đây quy chiếu tương đương trên thang 0-21 đồng nhất hệ thống
    s2 = raw_subscale_0_21 * 2
    if dimension == "depression":
        if s2 <= 9:
            return "Bình thường"
        if s2 <= 13:
            return "Mức nhẹ"
        if s2 <= 20:
            return "Mức trung bình"
        if s2 <= 27:
            return "Mức cao"
        return "Mức rất cao"
    if dimension == "anxiety":
        if s2 <= 7:
            return "Bình thường"
        if s2 <= 9:
            return "Mức nhẹ"
        if s2 <= 14:
            return "Mức trung bình"
        if s2 <= 19:
            return "Mức cao"
        return "Mức rất cao"
    # stress
    if s2 <= 14:
        return "Bình thường"
    if s2 <= 18:
        return "Mức nhẹ"
    if s2 <= 25:
        return "Mức trung bình"
    if s2 <= 33:
        return "Mức cao"
    return "Mức rất cao"


def _select_recommended_nudge(
    phq9_est: int,
    gad7_est: int,
    dass_stress_est: int,
    signal_turns: int,
) -> str:
    if signal_turns == 0:
        return "none"
    if phq9_est >= 15 or gad7_est >= 15 or dass_stress_est >= 15:
        return "suggest_counselor"
    if phq9_est >= 9 or gad7_est >= 9 or dass_stress_est >= 10:
        return "suggest_standard_screening"
    if phq9_est >= 5 or gad7_est >= 5 or dass_stress_est >= 6:
        return "self_care_exercise"
    return "none"


def compute_sliding_window_assessment(
    turns: List[Dict[str, Any]],
    now_utc: Optional[datetime] = None,
    window_days: int = 14,
) -> Dict[str, Any]:
    """
    Tính điểm ước lượng 3 thang đo trên cửa sổ trượt 14 ngày có trọng số suy giảm mũ theo thời gian.
    Kẹp trần mỗi lượt (per-turn cap) + hệ số làm mượt (smoothing factor) để chống nhảy điểm cực đoan.
    """
    ref_now = now_utc or datetime.now(timezone.utc)
    rule_map = {code: weights for code, _, weights in SIGNAL_RULES}

    phq_acc = 0.0
    gad_acc = 0.0
    dep_acc = 0.0
    anx_acc = 0.0
    str_acc = 0.0

    signal_weights: Dict[str, float] = {}
    signal_turns_count = 0

    for item in turns:
        txt = str(item.get("text") or "").strip()
        if not txt:
            continue
        created_dt = _parse_iso_utc(str(item.get("created_at") or ""))
        age_days = max(0.0, (ref_now - created_dt).total_seconds() / 86400.0)
        if age_days > float(window_days):
            continue

        # Hệ số suy giảm theo thời gian (half-life ~ 5.8 ngày, lambda = 0.12)
        decay = math.exp(-0.12 * age_days)
        codes, has_recovery = extract_turn_signals(txt)

        if codes:
            signal_turns_count += 1
            t_phq = t_gad = t_dep = t_anx = t_str = 0.0
            for code in codes:
                w_phq, w_gad, w_dep, w_anx, w_str = rule_map[code]
                t_phq += w_phq
                t_gad += w_gad
                t_dep += w_dep
                t_anx += w_anx
                t_str += w_str
                signal_weights[code] = round(signal_weights.get(code, 0.0) + decay, 3)

            # Kẹp trần đóng góp của 1 tin nhắn đơn lẻ (tránh nhảy điểm đột ngột)
            phq_acc += min(t_phq, 4.8) * decay
            gad_acc += min(t_gad, 4.5) * decay
            dep_acc += min(t_dep, 4.2) * decay
            anx_acc += min(t_anx, 4.2) * decay
            str_acc += min(t_str, 4.6) * decay

        if has_recovery:
            damp = 0.85 * decay
            phq_acc = max(0.0, phq_acc - damp)
            gad_acc = max(0.0, gad_acc - damp)
            dep_acc = max(0.0, dep_acc - damp)
            anx_acc = max(0.0, anx_acc - damp)
            str_acc = max(0.0, str_acc - damp)

    # Làm mượt khi số lượt có tín hiệu còn ít (< 3 lượt)
    if signal_turns_count == 0:
        smoothing = 0.0
    elif signal_turns_count == 1:
        smoothing = 0.55
    elif signal_turns_count == 2:
        smoothing = 0.78
    else:
        smoothing = 1.0

    phq9_est = int(min(27, max(0, round(phq_acc * smoothing))))
    gad7_est = int(min(21, max(0, round(gad_acc * smoothing))))
    dass_dep_est = int(min(21, max(0, round(dep_acc * smoothing))))
    dass_anx_est = int(min(21, max(0, round(anx_acc * smoothing))))
    dass_str_est = int(min(21, max(0, round(str_acc * smoothing))))

    if signal_turns_count < 3:
        confidence = "low"
    elif signal_turns_count <= 6:
        confidence = "medium"
    else:
        confidence = "high"

    detected_signals = [
        {"signal": k, "weight": round(v, 2)}
        for k, v in sorted(signal_weights.items(), key=lambda kv: kv[1], reverse=True)
    ]

    recommended_nudge = _select_recommended_nudge(
        phq9_est=phq9_est,
        gad7_est=gad7_est,
        dass_stress_est=dass_str_est,
        signal_turns=signal_turns_count,
    )

    return {
        "window_days": window_days,
        "signal_turns_count": signal_turns_count,
        "phq9_est": phq9_est,
        "phq9_level": _phq9_level_label(phq9_est),
        "gad7_est": gad7_est,
        "gad7_level": _gad7_level_label(gad7_est),
        "dass21_depression_est": dass_dep_est,
        "dass21_depression_level": _dass_subscale_level(dass_dep_est, "depression"),
        "dass21_anxiety_est": dass_anx_est,
        "dass21_anxiety_level": _dass_subscale_level(dass_anx_est, "anxiety"),
        "dass21_stress_est": dass_str_est,
        "dass21_stress_level": _dass_subscale_level(dass_str_est, "stress"),
        "confidence": confidence,
        "detected_signals": detected_signals,
        "recommended_nudge": recommended_nudge,
    }


def run_passive_assessment_for_subject(
    get_db_fn: Callable,
    subject_id: str,
    session_id: str = "",
) -> Optional[Dict[str, Any]]:
    """Task chạy nền cập nhật bản ghi passive_mood_assessments mới nhất cho subject_id."""
    if not subject_id or not subject_id.strip():
        return None
    subj = subject_id.strip()
    now_dt = datetime.now(timezone.utc)
    cutoff_iso = (now_dt - timedelta(days=14)).isoformat()
    now_str = now_dt.isoformat()

    try:
        with get_db_fn() as conn:
            rows = conn.execute(
                """
                SELECT m.text, m.created_at
                FROM chat_messages m
                JOIN chat_sessions s ON s.session_id = m.session_id
                WHERE s.subject_id = ? AND m.created_at >= ?
                ORDER BY m.created_at ASC
                LIMIT 80
                """,
                (subj, cutoff_iso),
            ).fetchall()

            turns = [{"text": r["text"], "created_at": r["created_at"]} for r in rows]
            computed = compute_sliding_window_assessment(turns, now_utc=now_dt, window_days=14)

            assessment_id = f"pma_{uuid.uuid4().hex[:10]}"
            signals_json = json.dumps(computed["detected_signals"], ensure_ascii=False)

            conn.execute(
                """
                INSERT INTO passive_mood_assessments (
                    assessment_id, subject_id, session_id, window_days, signal_turns_count,
                    phq9_est, phq9_level, gad7_est, gad7_level,
                    dass21_depression_est, dass21_depression_level,
                    dass21_anxiety_est, dass21_anxiety_level,
                    dass21_stress_est, dass21_stress_level,
                    confidence, detected_signals_json, recommended_nudge,
                    created_at, updated_at
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    assessment_id,
                    subj,
                    session_id or "",
                    computed["window_days"],
                    computed["signal_turns_count"],
                    computed["phq9_est"],
                    computed["phq9_level"],
                    computed["gad7_est"],
                    computed["gad7_level"],
                    computed["dass21_depression_est"],
                    computed["dass21_depression_level"],
                    computed["dass21_anxiety_est"],
                    computed["dass21_anxiety_level"],
                    computed["dass21_stress_est"],
                    computed["dass21_stress_level"],
                    computed["confidence"],
                    signals_json,
                    computed["recommended_nudge"],
                    now_str,
                    now_str,
                ),
            )
            computed["assessment_id"] = assessment_id
            computed["subject_id"] = subj
            computed["session_id"] = session_id or ""
            computed["updated_at"] = now_str
            return computed
    except Exception as exc:
        logger.warning("Passive mood assessment background task skipped: %s", type(exc).__name__)
        return None


def serialize_passive_assessment_row(row: Any, subject_id: str) -> Dict[str, Any]:
    if not row:
        return {
            "has_assessment": False,
            "assessment_id": None,
            "subject_id": subject_id,
            "session_id": None,
            "window_days": 14,
            "signal_turns_count": 0,
            "phq9_est": 0,
            "phq9_max": 27,
            "phq9_level": "Chưa đủ tín hiệu trò chuyện",
            "gad7_est": 0,
            "gad7_max": 21,
            "gad7_level": "Chưa đủ tín hiệu trò chuyện",
            "dass21_depression_est": 0,
            "dass21_depression_level": "Bình thường",
            "dass21_anxiety_est": 0,
            "dass21_anxiety_level": "Bình thường",
            "dass21_stress_est": 0,
            "dass21_stress_level": "Bình thường",
            "dass21_subscale_max": 21,
            "confidence": "low",
            "detected_signals": [],
            "recommended_nudge": "none",
            "is_clinical_diagnosis": False,
            "disclaimer": PASSIVE_ASSESSMENT_DISCLAIMER,
            "updated_at": None,
        }

    try:
        signals = json.loads(row["detected_signals_json"] or "[]")
    except Exception:
        signals = []

    return {
        "has_assessment": True,
        "assessment_id": row["assessment_id"],
        "subject_id": row["subject_id"],
        "session_id": row["session_id"],
        "window_days": row["window_days"],
        "signal_turns_count": row["signal_turns_count"],
        "phq9_est": row["phq9_est"],
        "phq9_max": 27,
        "phq9_level": row["phq9_level"],
        "gad7_est": row["gad7_est"],
        "gad7_max": 21,
        "gad7_level": row["gad7_level"],
        "dass21_depression_est": row["dass21_depression_est"],
        "dass21_depression_level": row["dass21_depression_level"],
        "dass21_anxiety_est": row["dass21_anxiety_est"],
        "dass21_anxiety_level": row["dass21_anxiety_level"],
        "dass21_stress_est": row["dass21_stress_est"],
        "dass21_stress_level": row["dass21_stress_level"],
        "dass21_subscale_max": 21,
        "confidence": row["confidence"],
        "detected_signals": signals,
        "recommended_nudge": row["recommended_nudge"],
        "is_clinical_diagnosis": False,
        "disclaimer": PASSIVE_ASSESSMENT_DISCLAIMER,
        "updated_at": row["updated_at"],
    }
