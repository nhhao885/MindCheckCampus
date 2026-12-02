"""
MindCheck Campus v4 — 3-Layer Natural Companion Pipeline & Student Endpoints (Pillar 1)
- Lớp 1 (< 50ms Sync): Crisis Guardrail tiếng Việt (có dấu & không dấu) -> Hạ nhiệt tức thì + Tự tạo crisis_alerts (tuân thủ share_mode) + Ghi vết audit_events.
- Lớp 2 (1-Call LLM Structured Output + Rule Fallback): Người bạn đồng hành CBT tự nhiên (không khảo sát rập khuôn) + Ngữ cảnh lịch 48h khử PII + Trích xuất schedule_proposals[] + Đo latency_ms & llm_provider_used.
- Lớp 3 (Async BackgroundTasks): Đánh giá tâm trạng ngầm 3 thang đo (PHQ-9, GAD-7, DASS-21) trên cửa sổ trượt 14 ngày vào anon_clinical.passive_mood_assessments.
"""

from datetime import datetime, timedelta, timezone
import json
import logging
import os
import re
import secrets
import time
import uuid
from typing import Any, Callable, Dict, List, Optional

from fastapi import APIRouter, FastAPI, Header, Query

try:
    from .services.calendar_service import (
        VN_TZ,
        build_anonymized_48h_schedule_context,
        extract_schedule_proposals_vi,
        normalize_llm_schedule_proposals,
        now_vn,
    )
    from .services.passive_assessment_service import (
        run_passive_assessment_for_subject,
        serialize_passive_assessment_row,
    )
    from .v3_chat_engine import MODE_GUIDANCE, detect_high_risk_v3, strip_vi_accents
except ImportError:
    from services.calendar_service import (
        VN_TZ,
        build_anonymized_48h_schedule_context,
        extract_schedule_proposals_vi,
        normalize_llm_schedule_proposals,
        now_vn,
    )
    from services.passive_assessment_service import (
        run_passive_assessment_for_subject,
        serialize_passive_assessment_row,
    )
    from v3_chat_engine import MODE_GUIDANCE, detect_high_risk_v3, strip_vi_accents

logger = logging.getLogger("mindcheck.companion_v4")

EXTRA_CRISIS_UNACCENTED = (
    "tu ket lieu",
    "khong thiet song",
    "chang thiet song",
    "uong thuoc tu tu",
    "nhay cau",
    "ket lieu doi minh",
    "muon cham dut cuoc song",
)

SURVEY_INTERROGATION_PATTERNS = (
    r"(?im)^\s*\d+\.\s+.+\?\s*$",
    r"(?i)trong\s+2\s+tuần\s+qua\s+(bạn|em)\s+có\s+bị\s+làm\s+phiền",
    r"(?i)hãy\s+chọn\s+điểm\s+từ\s+0\s+đến\s+3",
)


def detect_crisis_guardrail_v4(text: str) -> bool:
    if detect_high_risk_v3(text):
        return True
    unacc = strip_vi_accents((text or "").lower())
    return any(pat in unacc for pat in EXTRA_CRISIS_UNACCENTED)


def sanitize_companion_reply_v4(
    raw_reply: str,
    u_pro: str,
    ai_pro: str,
    enforce_non_diagnostic_fn: Callable[[str, str, str], str],
) -> str:
    safe_text = enforce_non_diagnostic_fn(raw_reply, u_pro, ai_pro)
    for survey_pat in SURVEY_INTERROGATION_PATTERNS:
        if re.search(survey_pat, safe_text):
            # Loại bỏ câu hỏi khảo sát đánh số rập khuôn, giữ văn phong tâm tình tự nhiên
            lines = [
                ln
                for ln in safe_text.splitlines()
                if not re.match(r"^\s*\d+\.\s+.+\?\s*$", ln.strip())
            ]
            safe_text = " ".join(ln.strip() for ln in lines if ln.strip())
            safe_text = re.sub(
                r"(?i)trong\s+2\s+tuần\s+qua\s+(bạn|em)\s+có\s+bị\s+làm\s+phiền[^.?!]*[.?!]?",
                "",
                safe_text,
            ).strip()
    if not safe_text:
        return (
            f"{ai_pro.capitalize()} vẫn đang ở đây lắng nghe {u_pro}. "
            f"Hôm nay nhịp sinh hoạt và giấc ngủ của {u_pro} thế nào, cứ kể thoải mái cho {ai_pro} nghe nhé."
        )
    return safe_text


def _get_verified_hotlines(conn: Any) -> List[Dict[str, Any]]:
    try:
        rows = conn.execute(
            "SELECT hotline_id, name, phone, description, hours FROM safety_hotlines ORDER BY hotline_id ASC"
        ).fetchall()
        if rows:
            return [
                {
                    "hotline_id": r["hotline_id"],
                    "name": r["name"],
                    "phone": r["phone"],
                    "description": r["description"],
                    "hours": r["hours"],
                }
                for r in rows
            ]
    except Exception:
        pass
    return [
        {
            "hotline_id": "hotline_115",
            "name": "Cấp cứu Y tế Toàn quốc",
            "phone": "115",
            "description": "Hỗ trợ y tế và khủng hoảng sức khỏe khẩn cấp 24/7.",
            "hours": "24/7",
        },
        {
            "hotline_id": "hotline_111",
            "name": "Tổng đài Quốc gia Bảo vệ & Hỗ trợ Khẩn cấp",
            "phone": "111",
            "description": "Đường dây nóng miễn phí tiếp nhận hỗ trợ khẩn cấp 24/7.",
            "hours": "24/7",
        },
        {
            "hotline_id": "hotline_campus_01",
            "name": "Trực ban Tư vấn Tâm lý & QLSV Nhà trường",
            "phone": "0292-389-0115",
            "description": "Hỗ trợ trực tiếp sinh viên trong khuôn viên trường.",
            "hours": "07:30 - 21:00 (Thứ 2 - Thứ 7)",
        },
    ]


def execute_layer1_crisis_guardrail(
    conn: Any,
    *,
    subject_id: str,
    caller_user_id: str,
    u_pro: str,
    ai_pro: str,
    now_iso_fn: Callable[[], str],
    log_audit_fn: Callable,
    is_valid_contact_fn: Callable[[str], bool],
) -> Dict[str, Any]:
    """
    Lớp 1 đồng bộ (< 50ms):
    - Tạo bản ghi trong identity_vault.crisis_alerts tuân thủ share_mode (KHÔNG lưu subject_id hay nguyên văn chat).
    - Ghi vết identity_vault.audit_events.
    - Trả về phản hồi hạ nhiệt, danh sách hotline (115, 111, trực ban trường) & cờ crisis_triggered = True.
    """
    ts = now_iso_fn()
    alert_id = f"crs_{uuid.uuid4().hex[:8]}"
    case_code = f"CR-{secrets.token_hex(3).upper()}"

    pref = conn.execute(
        "SELECT share_mode, emergency_contact FROM emergency_preferences WHERE subject_id = ?",
        (subject_id,),
    ).fetchone()
    effective_mode = pref["share_mode"] if pref and pref["share_mode"] in ("anonymous_code", "identified_emergency") else "anonymous_code"

    faculty = "CNTT"
    academic_year = "Nam_2"
    account_email = ""
    if caller_user_id:
        u_row = conn.execute(
            "SELECT email, faculty, academic_year FROM user_accounts WHERE user_id = ?",
            (caller_user_id,),
        ).fetchone()
        if u_row:
            faculty = u_row["faculty"] or "CNTT"
            academic_year = u_row["academic_year"] or "Nam_2"
            account_email = u_row["email"] or ""

    effective_contact: Optional[str] = None
    if effective_mode == "identified_emergency":
        cand = ((pref["emergency_contact"] if pref else "") or account_email).strip()
        if cand and is_valid_contact_fn(cand):
            effective_contact = cand

    summary_reason = "Tín hiệu khủng hoảng cấp tính phát hiện qua Lớp 1 Crisis Guardrail (cần hỗ trợ an toàn tức thì)."
    conn.execute(
        """
        INSERT INTO crisis_alerts (
            alert_id, case_code, source, risk_level, share_mode, status,
            faculty, academic_year, summary_reason, contact_info,
            assigned_counselor_id, counselor_note, created_at, updated_at
        ) VALUES (?, ?, 'chat', 'critical', ?, 'open', ?, ?, ?, ?, NULL, '', ?, ?)
        """,
        (
            alert_id,
            case_code,
            effective_mode,
            faculty,
            academic_year,
            summary_reason,
            effective_contact,
            ts,
            ts,
        ),
    )

    log_audit_fn(
        conn,
        actor="crisis_guardrail",
        action=f"CRISIS_ALERT_CREATED (chat:critical:{effective_mode})",
        target=case_code,
        result="SUCCESS",
    )

    hotlines = _get_verified_hotlines(conn)
    reply_text = (
        f"{ai_pro.capitalize()} nghe thấy {u_pro} đang trải qua một khoảnh khắc vô cùng nặng nề và đau đớn. "
        f"{u_pro.capitalize()} không phải chịu đựng chuyện này một mình đâu — lúc này sự an toàn của {u_pro} là điều quan trọng nhất. "
        f"Hãy hít một hơi thật chậm cùng {ai_pro}, bấm gọi ngay đường dây khẩn cấp 115 hoặc 111 (miễn phí 24/7) "
        f"hoặc kết nối trực tiếp với Chuyên viên tâm lý trực ca của trường ngay bên dưới nhé (Mã hỗ trợ: {case_code})."
    )

    alert_dict = {
        "alert_id": alert_id,
        "case_code": case_code,
        "source": "chat",
        "risk_level": "critical",
        "share_mode": effective_mode,
        "status": "open",
        "faculty": faculty,
        "academic_year": academic_year,
        "summary_reason": summary_reason,
        "contact_info": effective_contact,
        "assigned_counselor_id": None,
        "counselor_note": "",
        "created_at": ts,
        "updated_at": ts,
    }

    return {
        "reply": reply_text,
        "reply_text": reply_text,
        "reply_type": "safety_escalation",
        "topic_badge": "Hỗ trợ Khẩn cấp",
        "quick_replies": [
            "Mở hướng dẫn Hỗ trợ an toàn",
            "Kết nối Tư vấn viên của trường",
        ],
        "should_suggest_screening": False,
        "suggested_action": "open_safety_support",
        "memory_candidate": None,
        "memory_proposal": None,
        "schedule_proposals": [],
        "crisis_triggered": True,
        "crisis_alert": alert_dict,
        "emergency_hotlines": hotlines,
        "provider_badge": "Safety Guardrail • Cơ chế an toàn 2 lớp",
        "llm_provider_used": "crisis_guardrail",
    }


def _build_v4_companion_fallback(
    *,
    text: str,
    chat_mode: str,
    u_pro: str,
    ai_pro: str,
    nickname: str,
    tone: str,
    memories: List[str],
    context_opt_in: bool,
    schedule_48h_hint: str,
) -> Dict[str, Any]:
    lower = text.lower()
    unacc = strip_vi_accents(lower)
    ai_cap = ai_pro.capitalize()
    u_cap = u_pro.capitalize()

    schedule_proposals = extract_schedule_proposals_vi(text)
    sched_suffix = ""
    if schedule_proposals:
        titles = ", ".join(f'"{p["title"]}"' for p in schedule_proposals)
        sched_suffix = (
            f"\n\n📅 {ai_cap} vừa tạo sẵn thẻ xác nhận lịch cho {titles} ở ngay bên dưới — "
            f"{u_pro} kiểm tra lại giờ giấc rồi bấm **Thêm vào Google Calendar** để {ai_pro} nhắc lịch nhé!"
        )

    mem_hint = (
        f"({ai_cap} vẫn nhớ điều {u_pro} từng chia sẻ: \"{memories[0]}\".) "
        if context_opt_in and memories and not schedule_proposals
        else ""
    )

    # 1. Bài tập thở & Grounding CBT (giữ reply_type = 'cbt_coaching' tương thích kiểm thử hồi quy)
    if any(w in unacc for w in ("bai tap tho", "hit tho", "grounding", "thu gian", "bai tap cbt")):
        topic_badge = "Thư giãn & CBT"
        reply_text = (
            f"Được liền nè, {u_pro} thả lỏng hai vai và cùng {ai_pro} ({nickname}) thử 1 nhịp thở hộp 4-4-4-4 nhé: "
            f"hít vào nhẹ bằng mũi 4 giây → giữ nhẹ 4 giây → thở ra từ từ 4 giây → nghỉ 4 giây. "
            f"Nếu đầu óc đang quay cuồng, {u_pro} thử nhìn quanh phòng tìm 5 món đồ quen thuộc (Grounding 5-4-3-2-1) xem cơ thể có dịu lại chút nào không nha.{sched_suffix}"
        )
        return {
            "reply": reply_text,
            "reply_text": reply_text,
            "reply_type": "cbt_coaching",
            "topic_badge": topic_badge,
            "quick_replies": [
                "Mình thấy nhịp tim dịu lại một chút rồi",
                "Hướng dẫn mình cách viết nhật ký nhận thức CBT",
                "Tâm sự thêm chuyện hôm nay nhé",
            ],
            "should_suggest_screening": False,
            "suggested_action": "self_care_breathing",
            "memory_candidate": None,
            "memory_proposal": None,
            "schedule_proposals": schedule_proposals,
            "provider_badge": f"MindCheck • {topic_badge}",
            "llm_provider_used": "rule_fallback",
        }

    # 2. Lịch trình học / thi / làm thêm rõ ràng
    if schedule_proposals and not any(
        w in unacc for w in ("mat ngu", "kiet suc", "buon", "khoc", "tuyet vong", "hoang loan")
    ):
        topic_badge = "Lịch trình & Nhịp sống"
        has_work = any(p["category"] == "work" for p in schedule_proposals)
        has_exam = any(p["category"] == "exam" for p in schedule_proposals)
        if has_exam and has_work:
            warm_open = (
                f"Vừa chuẩn bị thi cử vừa chạy ca làm thêm là lịch khá dày đó {u_pro}! "
                f"{ai_cap} khuyên {u_pro} dành ra 25 phút ôn tóm tắt ý chính trước khi đi ngủ và nhớ ăn nhẹ trước ca làm để giữ sức nhé."
            )
        elif has_exam:
            warm_open = (
                f"{ai_cap} ghi nhận lịch thi của {u_pro} rồi nè! Để đỡ ngợp trước giờ thi, "
                f"{u_pro} có thể chia đề cương thành 2–3 chặng Pomodoro 25 phút và đi ngủ sớm tối trước ngày thi nha."
            )
        else:
            warm_open = (
                f"{ai_cap} đã nắm được lịch sắp tới của {u_pro} rồi! Giữa các khung giờ bận rộn, "
                f"{u_pro} nhớ chừa một khoảng nghỉ 10 phút duỗi vai và uống nước nhé."
            )
        reply_text = f"{warm_open}{sched_suffix}"
        return {
            "reply": reply_text,
            "reply_text": reply_text,
            "reply_type": "schedule_companion",
            "topic_badge": topic_badge,
            "quick_replies": [
                "Giúp mình chia nhỏ việc ôn tập theo Pomodoro",
                "Tối nay mình nên nghỉ ngơi lúc mấy giờ?",
                "Cảm ơn bạn đồng hành nhiều nhé",
            ],
            "should_suggest_screening": False,
            "suggested_action": None,
            "memory_candidate": None,
            "memory_proposal": None,
            "schedule_proposals": schedule_proposals,
            "provider_badge": f"MindCheck • {topic_badge}",
            "llm_provider_used": "rule_fallback",
        }

    # 3. Gia đình & Người thân
    if any(
        w in unacc
        for w in ("gia dinh", "ba me", "bo me", "cha me", "anh chi", "ve que", "nha minh")
    ):
        topic_badge = "Gia đình & Kết nối"
        cand_text = f"Đang trăn trở chuyện gia đình ({text.strip()[:55]})."
        reply_text = (
            f"{ai_cap} nghe thấy chuyện ở nhà đang làm {u_pro} nặng lòng. {mem_hint}"
            f"Đôi khi mình vừa thương ba mẹ vừa thấy ngộp trước những kỳ vọng chưa kịp nói ra thành lời. "
            f"Tối nay {u_pro} có không gian riêng yên tĩnh để nghỉ ngơi một chút chưa, hay muốn kể thêm cho {ai_pro} nghe điều làm {u_pro} chạnh lòng nhất?{sched_suffix}"
        )
        return {
            "reply": reply_text,
            "reply_text": reply_text,
            "reply_type": "family_support",
            "topic_badge": topic_badge,
            "quick_replies": [
                "Ba mẹ đặt nhiều kỳ vọng điểm số quá",
                "Mình khó mở lời chia sẻ với gia đình",
                "Ngồi nghe mình kể thêm một chút nhé",
            ],
            "should_suggest_screening": False,
            "suggested_action": None,
            "memory_candidate": cand_text,
            "memory_proposal": {
                "proposal_id": f"prop_{uuid.uuid4().hex[:8]}",
                "candidate_text": cand_text,
                "status": "proposed",
            },
            "schedule_proposals": schedule_proposals,
            "provider_badge": f"MindCheck • {topic_badge}",
            "llm_provider_used": "rule_fallback",
        }

    # 4. Giấc ngủ, Căng thẳng đồ án / thi cử, Mệt mỏi kéo dài (Tự nhiên, ấm áp, KHÔNG câu hỏi khảo sát đánh số)
    if any(
        w in unacc
        for w in (
            "ngu",
            "met",
            "ap luc",
            "thi",
            "lo au",
            "lo lang",
            "kiet suc",
            "stress",
            "buon",
            "deadline",
            "do an",
            "qua tai",
            "bon chon",
        )
    ):
        is_study_load = any(w in unacc for w in ("thi", "deadline", "do an", "mon", "diem", "bai tap"))
        topic_badge = "Nhịp sống & Cảm xúc" if is_study_load else "Tâm sự & Đồng hành"
        cand_text = (
            f"Đang chịu áp lực học tập/đồ án ({text.strip()[:55]})."
            if is_study_load
            else f"Đang gặp tình trạng mệt mỏi/khó ngủ ({text.strip()[:55]})."
        )
        sched_ctx_line = (
            f" {ai_cap} thấy sắp tới {u_pro} còn có {schedule_48h_hint}, nên dễ hiểu vì sao tâm trí {u_pro} cứ căng như dây đàn."
            if schedule_48h_hint
            else ""
        )
        if is_study_load:
            reply_text = (
                f"Cảm ơn {u_pro} đã mở lòng kể cho {ai_pro} nghe nhé. {mem_hint}"
                f"Khi deadline đồ án và bài vở dồn lại cùng lúc, não bộ rất dễ rơi vào suy nghĩ tự động là mình không thể làm xuể khiến tối nằm trằn trọc mãi.{sched_ctx_line} "
                f"Tối nay {u_pro} đã ăn uống gì ấm bụng chưa? Chúng mình có thể chọn ra đúng 1 việc nhỏ nhất làm trong 20 phút rồi cho phép bản thân nghỉ ngơi sớm nha.{sched_suffix}"
            )
        else:
            reply_text = (
                f"Thương {u_pro} ghê, cảm ơn {u_pro} đã tin tưởng tâm sự với {ai_pro}. {mem_hint}"
                f"Mất ngủ hay cạn năng lượng nhiều ngày liền làm mọi sinh hoạt thường ngày cũng hóa nặng nề.{sched_ctx_line} "
                f"Mấy hôm nay tầm mấy giờ {u_pro} mới chợp mắt được, và điều gì thường chạy trong đầu {u_pro} lúc nằm xuống giường?{sched_suffix}"
            )
        return {
            "reply": reply_text,
            "reply_text": reply_text,
            "reply_type": "supportive_chat",
            "topic_badge": topic_badge,
            "quick_replies": [
                "Đầu mình cứ nghĩ mãi về việc chưa xong",
                "Giúp mình chia nhỏ việc ngày mai cho đỡ ngợp",
                "Hướng dẫn mình thở thư giãn trước khi ngủ",
            ],
            "should_suggest_screening": True,
            "suggested_action": "suggest_screening",
            "memory_candidate": cand_text,
            "memory_proposal": {
                "proposal_id": f"prop_{uuid.uuid4().hex[:8]}",
                "candidate_text": cand_text,
                "status": "proposed",
            },
            "schedule_proposals": schedule_proposals,
            "provider_badge": f"MindCheck • {topic_badge}",
            "llm_provider_used": "rule_fallback",
        }

    # 5. Học tập & Kỹ năng
    if chat_mode == "study" or any(
        w in unacc
        for w in ("code", "lap trinh", "python", "flutter", "sql", "tieng anh", "giai thich", "la gi", "on tap")
    ):
        topic_badge = "Học tập & Kỹ năng"
        reply_text = (
            f"Sẵn sàng đồng hành cùng {u_pro} chủ đề học tập này luôn! "
            f"Để dễ bắt tay vào làm ngay mà không bị ngợp, chúng mình có thể tách mục tiêu hôm nay thành các chặng 25 phút ngắn gọn. "
            f"{u_cap} gửi cụ thể phần bài hoặc câu hỏi đang vướng để {ai_pro} gỡ từng bước cùng {u_pro} nhé!{sched_suffix}"
        )
        return {
            "reply": reply_text,
            "reply_text": reply_text,
            "reply_type": "study_assistant",
            "topic_badge": topic_badge,
            "quick_replies": [
                "Giúp mình lên lịch ôn thi tuần này",
                "Mẹo tập trung không xao nhãng điện thoại",
                "Chia nhỏ đề cương môn học giúp mình",
            ],
            "should_suggest_screening": False,
            "suggested_action": None,
            "memory_candidate": None,
            "memory_proposal": None,
            "schedule_proposals": schedule_proposals,
            "provider_badge": f"MindCheck • {topic_badge}",
            "llm_provider_used": "rule_fallback",
        }

    # 6. Mặc định thân thiện, tự nhiên
    topic_badge = "Người bạn Đồng hành"
    sched_touch = (
        f" Nhân tiện {ai_pro} nhớ sắp tới {u_pro} có {schedule_48h_hint} — {u_pro} chuẩn bị tới đâu rồi?"
        if schedule_48h_hint
        else ""
    )
    reply_text = (
        f"{ai_cap} ({nickname}) đang lắng nghe {u_pro} đây! {mem_hint}"
        f"Hôm nay ngày của {u_pro} trôi qua thế nào — chuyện trên giảng đường, ca làm thêm hay giấc ngủ tối qua có ổn không?{sched_touch}{sched_suffix}"
    )
    return {
        "reply": reply_text,
        "reply_text": reply_text,
        "reply_type": "supportive_chat",
        "topic_badge": topic_badge,
        "quick_replies": [
            "Hôm nay mình có lịch học và làm thêm khá bận",
            "Gần đây mình hơi khó ngủ vào ban đêm",
            "Tán gẫu nhẹ nhàng thư giãn đầu óc nhé",
        ],
        "should_suggest_screening": False,
        "suggested_action": None,
        "memory_candidate": None,
        "memory_proposal": None,
        "schedule_proposals": schedule_proposals,
        "provider_badge": f"MindCheck • {topic_badge}",
        "llm_provider_used": "rule_fallback",
    }


async def run_layer2_companion_turn(
    payload: Any,
    api_key: str,
    *,
    schedule_48h_hint: str,
    post_gemini_fn: Callable,
    get_model_candidates_fn: Callable[[], List[str]],
    enforce_non_diagnostic_fn: Callable[[str, str, str], str],
) -> Dict[str, Any]:
    """
    Lớp 2 (1 lượt gọi LLM Structured Output duy nhất + Fallback tức thì):
    Trả về đồng thời reply_text, topic_badge, suggested_action và schedule_proposals[].
    """
    u_pro = payload.user_pronoun
    ai_pro = payload.ai_pronoun
    chat_mode = (getattr(payload, "chat_mode", None) or "auto").strip().lower()
    if chat_mode not in MODE_GUIDANCE:
        chat_mode = "auto"

    cur_vn = now_vn()
    cur_vn_str = cur_vn.strftime("%Y-%m-%d %H:%M (%A) Asia/Ho_Chi_Minh (+07:00)")

    effective_key = (api_key or "").strip() or os.getenv("GEMINI_API_KEY", "").strip()
    if effective_key:
        mode_note = MODE_GUIDANCE[chat_mode]
        sched_line = (
            f"Ngữ cảnh lịch sắp tới trong 48h của sinh viên (đã ẩn danh): {schedule_48h_hint}."
            if schedule_48h_hint
            else "Chưa có sự kiện nào trong 48h tới."
        )
        system_instruction = (
            f"Bạn là '{payload.ai_nickname}', người bạn đồng hành AI tinh tế dành cho sinh viên đại học Việt Nam trên MindCheck Campus.\n"
            f"Xưng hô: gọi sinh viên là '{u_pro}', xưng là '{ai_pro}'. Phong cách: {payload.ai_tone}.\n"
            f"Thời điểm hiện tại: {cur_vn_str}.\n"
            f"{mode_note}\n"
            f"Trí nhớ dài hạn sinh viên đã đồng ý lưu: {payload.approved_memories}.\n"
            f"{sched_line}\n"
            "NGUYÊN TẮC BẮT BUỘC:\n"
            "1. TRÒ CHUYỆN TỰ NHIÊN NHƯ BẠN ĐỒNG HÀNH: Tuyệt đối KHÔNG hỏi khảo sát đánh số (cấm kiểu '1. Trong 2 tuần qua bạn có...'). Hỏi thăm nhịp sống đời thường (giấc ngủ, bài tập/đồ án, ca làm thêm, bạn bè/gia đình) ấm áp 2–5 câu; khi phù hợp hãy lồng ghép nhẹ nhàng 1 mẹo CBT tiếng Việt (chia nhỏ việc 25 phút, hít thở hộp 4-4-4-4, Grounding 5-4-3-2-1, viết lại suy nghĩ tự động).\n"
            "2. AN TOÀN Y KHOA TUYỆT ĐỐI: CẤM chẩn đoán bệnh lý tâm thần, CẤM tự báo điểm PHQ-9/GAD-7/DASS-21 trong câu trả lời, CẤM kê đơn thuốc.\n"
            "3. TRÍCH XUẤT LỊCH TRÌNH (schedule_proposals): Nếu sinh viên nhắc tới lịch học, thi cử, bảo vệ đồ án, ca làm thêm hoặc nhờ nhắc nhở có thời gian cụ thể/tương đối, hãy quy đổi sang ISO-8601 múi giờ +07:00 (VD: '2026-12-02T07:30:00+07:00') vào mảng 'schedule_proposals' (category thuộc: study | exam | work | self_care | other). Nếu không nhắc lịch thì trả mảng rỗng [].\n"
            "4. Đặt 'suggested_action' thuộc một trong: null, 'self_care_breathing', 'suggest_screening', 'suggest_counselor'. Đặt 'should_suggest_screening'=true khi sinh viên mất ngủ/căng thẳng kéo dài."
        )

        contents_list: List[Dict[str, Any]] = []
        if payload.context_opt_in and payload.conversation_history:
            for turn in payload.conversation_history[-8:]:
                t_text = (turn.text or "").strip()
                if not t_text:
                    continue
                gemini_role = "model" if turn.role in ("assistant", "model") else "user"
                contents_list.append({"role": gemini_role, "parts": [{"text": t_text}]})
        contents_list.append({"role": "user", "parts": [{"text": payload.text}]})

        request_body = {
            "system_instruction": {"parts": [{"text": system_instruction}]},
            "contents": contents_list,
            "generationConfig": {
                "temperature": 0.72,
                "responseMimeType": "application/json",
                "responseSchema": {
                    "type": "OBJECT",
                    "properties": {
                        "reply_text": {"type": "STRING"},
                        "topic_badge": {"type": "STRING"},
                        "quick_replies": {
                            "type": "ARRAY",
                            "items": {"type": "STRING"},
                        },
                        "should_suggest_screening": {"type": "BOOLEAN"},
                        "suggested_action": {"type": "STRING", "nullable": True},
                        "memory_candidate": {"type": "STRING", "nullable": True},
                        "schedule_proposals": {
                            "type": "ARRAY",
                            "items": {
                                "type": "OBJECT",
                                "properties": {
                                    "title": {"type": "STRING"},
                                    "category": {"type": "STRING"},
                                    "start_time": {"type": "STRING"},
                                    "end_time": {"type": "STRING"},
                                    "reminder_minutes": {"type": "INTEGER"},
                                    "notes": {"type": "STRING"},
                                },
                                "required": ["title", "category", "start_time", "end_time"],
                            },
                        },
                    },
                    "required": [
                        "reply_text",
                        "topic_badge",
                        "quick_replies",
                        "should_suggest_screening",
                    ],
                },
            },
        }

        candidates = list(get_model_candidates_fn())
        for extra in ("gemini-3.1-flash-lite", "gemini-3.5-flash", "gemini-flash-latest"):
            if extra not in candidates:
                candidates.append(extra)

        for candidate_model in candidates:
            url = (
                f"https://generativelanguage.googleapis.com/v1beta/models/"
                f"{candidate_model}:generateContent"
            )
            model_body = dict(request_body)
            if candidate_model.startswith("gemini-3-flash"):
                gen_cfg = dict(model_body.get("generationConfig", {}))
                gen_cfg["thinkingConfig"] = {"thinkingBudget": 0}
                model_body["generationConfig"] = gen_cfg
            try:
                resp = await post_gemini_fn(
                    url,
                    model_body,
                    headers={"x-goog-api-key": effective_key},
                )
                if resp.status_code == 200:
                    raw_text = resp.json()["candidates"][0]["content"]["parts"][0]["text"]
                    parsed = json.loads(raw_text)
                    raw_reply = parsed.get("reply_text") or parsed.get("reply") or ""
                    safe_reply = sanitize_companion_reply_v4(
                        raw_reply,
                        u_pro,
                        ai_pro,
                        enforce_non_diagnostic_fn,
                    )
                    topic_badge = str(
                        parsed.get("topic_badge")
                        or parsed.get("topic_label")
                        or "Người bạn Đồng hành"
                    ).strip()[:38]
                    mem_cand = parsed.get("memory_candidate")
                    proposal = None
                    if mem_cand and len(str(mem_cand).strip()) > 5:
                        proposal = {
                            "proposal_id": f"prop_{uuid.uuid4().hex[:8]}",
                            "candidate_text": str(mem_cand).strip(),
                            "status": "proposed",
                        }
                    should_screen = bool(parsed.get("should_suggest_screening", False))
                    raw_action = parsed.get("suggested_action")
                    suggested_action = (
                        str(raw_action).strip()
                        if raw_action in ("self_care_breathing", "suggest_screening", "suggest_counselor")
                        else ("suggest_screening" if should_screen else None)
                    )
                    qrs = [
                        str(q).strip()
                        for q in (parsed.get("quick_replies") or [])
                        if str(q).strip()
                    ][:3] or [
                        "Kể thêm cho mình nghe nhé",
                        "Hướng dẫn mình thở 4-4-4-4",
                        "Cảm ơn bạn đồng hành",
                    ]
                    sched_proposals = normalize_llm_schedule_proposals(
                        parsed.get("schedule_proposals"),
                        fallback_text=payload.text,
                        reference_vn=cur_vn,
                    )
                    return {
                        "reply": safe_reply,
                        "reply_text": safe_reply,
                        "reply_type": f"gemini_{chat_mode}",
                        "topic_badge": topic_badge,
                        "quick_replies": qrs,
                        "should_suggest_screening": should_screen,
                        "suggested_action": suggested_action,
                        "memory_candidate": str(mem_cand).strip() if mem_cand else None,
                        "memory_proposal": proposal,
                        "schedule_proposals": sched_proposals,
                        "crisis_triggered": False,
                        "crisis_alert": None,
                        "emergency_hotlines": [],
                        "provider_badge": f"MindCheck • {topic_badge} • Google Gemini ({candidate_model})",
                        "llm_provider_used": candidate_model,
                    }
                if resp.status_code in (400, 401, 403):
                    logger.warning(
                        "Gemini returned HTTP %s; falling back to rule_fallback.",
                        resp.status_code,
                    )
                    break
            except Exception as exc:
                logger.warning(
                    "Gemini model '%s' unavailable (%s); trying next candidate.",
                    candidate_model,
                    type(exc).__name__,
                )

    fallback = _build_v4_companion_fallback(
        text=payload.text,
        chat_mode=chat_mode,
        u_pro=u_pro,
        ai_pro=ai_pro,
        nickname=payload.ai_nickname,
        tone=payload.ai_tone,
        memories=payload.approved_memories,
        context_opt_in=payload.context_opt_in,
        schedule_48h_hint=schedule_48h_hint,
    )
    fallback["crisis_triggered"] = False
    fallback["crisis_alert"] = None
    fallback["emergency_hotlines"] = []
    return fallback


def build_soft_nudge_metadata(
    suggested_action: Optional[str],
    latest_passive_row: Any,
) -> Optional[Dict[str, Any]]:
    nudge_key = "none"
    if latest_passive_row and latest_passive_row["recommended_nudge"] != "none":
        nudge_key = latest_passive_row["recommended_nudge"]
    elif suggested_action == "self_care_breathing":
        nudge_key = "self_care_exercise"
    elif suggested_action == "suggest_screening":
        nudge_key = "suggest_standard_screening"
    elif suggested_action == "suggest_counselor":
        nudge_key = "suggest_counselor"

    if nudge_key == "self_care_exercise":
        return {
            "type": "self_care_exercise",
            "label": "Thử 2 phút thở hộp 4-4-4-4 hạ nhiệt",
            "target_tab": 1,
        }
    if nudge_key == "suggest_standard_screening":
        return {
            "type": "suggest_standard_screening",
            "label": "Làm bài sàng lọc chuẩn (PHQ-9 / GAD-7)",
            "target_tab": 2,
        }
    if nudge_key == "suggest_counselor":
        return {
            "type": "suggest_counselor",
            "label": "Đặt lịch trò chuyện cùng Chuyên viên trường",
            "target_tab": 3,
        }
    return None


def register_v4_student_routes(app: FastAPI, deps: Dict[str, Any]) -> None:
    get_db: Callable = deps["get_db"]
    guard_personal_clinical_access: Callable = deps["guard_personal_clinical_access"]
    resolve_bearer_session: Callable = deps["resolve_bearer_session"]
    ensure_guest_row: Callable = deps["ensure_guest_row"]

    router = APIRouter(prefix="/v1/student", tags=["Student Passive Assessment & Check-in"])

    @router.get("/passive-assessment/latest")
    def get_latest_passive_assessment(
        subject_id: Optional[str] = Query(default=None),
        authorization: str = Header(default=""),
        x_subject_id: str = Header(default=""),
        x_staff_id: str = Header(default=""),
        x_staff_role: str = Header(default=""),
        x_admin_actor: str = Header(default=""),
    ):
        with get_db() as conn:
            subj = guard_personal_clinical_access(
                conn,
                target="LatestPassiveAssessment",
                authorization=authorization,
                x_subject_id=x_subject_id,
                explicit_subject_id=subject_id,
                x_staff_id=x_staff_id,
                x_staff_role=x_staff_role,
                x_admin_actor=x_admin_actor,
            ) or "sub_default"

            row = conn.execute(
                """
                SELECT * FROM passive_mood_assessments
                WHERE subject_id = ?
                ORDER BY updated_at DESC
                LIMIT 1
                """,
                (subj,),
            ).fetchone()
            return serialize_passive_assessment_row(row, subj)

    @router.get("/checkin-greeting")
    def get_schedule_aware_checkin_greeting(
        subject_id: Optional[str] = Query(default=None),
        authorization: str = Header(default=""),
        x_subject_id: str = Header(default=""),
        x_staff_id: str = Header(default=""),
        x_staff_role: str = Header(default=""),
        x_admin_actor: str = Header(default=""),
    ):
        t0 = time.perf_counter()
        cur_vn = now_vn()
        hour = cur_vn.hour
        period_greeting = (
            "Chào buổi sáng" if hour < 12 else ("Chào buổi chiều" if hour < 18 else "Chào buổi tối")
        )

        with get_db() as conn:
            subj = guard_personal_clinical_access(
                conn,
                target="ScheduleAwareCheckin",
                authorization=authorization,
                x_subject_id=x_subject_id,
                explicit_subject_id=subject_id,
                x_staff_id=x_staff_id,
                x_staff_role=x_staff_role,
                x_admin_actor=x_admin_actor,
            ) or "sub_default"

            pref = ensure_guest_row(conn, subj)
            nickname = pref["companion_nickname"] or "MindCheck"
            u_pro = pref["user_pronoun"] or "bạn"
            ai_pro = pref["ai_pronoun"] or "mình"

            session = resolve_bearer_session(conn, authorization)
            user_id = session["principal_id"] if session and session["role"] in ("student", "guest") else ""

            upcoming_event = None
            just_finished_event = None
            if user_id:
                future_row = conn.execute(
                    """
                    SELECT event_id, title, category, start_time, end_time, reminder_minutes, google_calendar_deeplink
                    FROM student_schedule_events
                    WHERE user_id = ? AND status = 'scheduled'
                      AND start_time >= ? AND start_time <= ?
                    ORDER BY start_time ASC
                    LIMIT 1
                    """,
                    (
                        user_id,
                        cur_vn.isoformat(),
                        (cur_vn + timedelta(hours=36)).isoformat(),
                    ),
                ).fetchone()
                if future_row:
                    upcoming_event = {
                        "event_id": future_row["event_id"],
                        "title": future_row["title"],
                        "category": future_row["category"],
                        "start_time": future_row["start_time"],
                        "end_time": future_row["end_time"],
                        "reminder_minutes": future_row["reminder_minutes"],
                        "google_calendar_deeplink": future_row["google_calendar_deeplink"] or "",
                    }
                else:
                    past_row = conn.execute(
                        """
                        SELECT event_id, title, category, start_time, end_time
                        FROM student_schedule_events
                        WHERE user_id = ? AND status = 'scheduled'
                          AND end_time >= ? AND end_time <= ?
                        ORDER BY end_time DESC
                        LIMIT 1
                        """,
                        (
                            user_id,
                            (cur_vn - timedelta(hours=6)).isoformat(),
                            cur_vn.isoformat(),
                        ),
                    ).fetchone()
                    if past_row:
                        just_finished_event = {
                            "event_id": past_row["event_id"],
                            "title": past_row["title"],
                            "category": past_row["category"],
                            "start_time": past_row["start_time"],
                            "end_time": past_row["end_time"],
                        }

        if upcoming_event:
            try:
                ev_dt = datetime.fromisoformat(upcoming_event["start_time"]).astimezone(VN_TZ)
                day_word = "hôm nay" if ev_dt.date() == cur_vn.date() else "ngày mai"
                time_lbl = f"{day_word} lúc {ev_dt.strftime('%H:%M')}"
            except Exception:
                time_lbl = "sắp tới"
            greeting_text = (
                f"{period_greeting} {u_pro}! {ai_pro.capitalize()} ({nickname}) thấy {time_lbl} "
                f"{u_pro} có lịch \"{upcoming_event['title']}\" — {u_pro} đã chuẩn bị ổn thỏa và giữ sức khỏe tốt chưa?"
            )
            prompts = [
                f"Giúp mình chuẩn bị nhanh cho {upcoming_event['title']}",
                "Mình hơi hồi hộp, hướng dẫn mình thở 2 phút nhé",
                "Mình đã chuẩn bị sẵn sàng rồi!",
            ]
        elif just_finished_event:
            greeting_text = (
                f"{period_greeting} {u_pro}! Vừa hoàn thành \"{just_finished_event['title']}\" xong, "
                f"năng lượng hiện tại của {u_pro} thế nào rồi? Nhớ nghỉ xả hơi một chút cùng {ai_pro} nhé."
            )
            prompts = [
                "Vừa xong việc nên mình hơi đuối sức một chút",
                "Khá nhẹ nhõm rồi, lên lịch tiếp cho ngày mai nhé",
            ]
        else:
            greeting_text = (
                f"{period_greeting} {u_pro}! Hôm nay {u_pro} có lịch học, đồ án hay ca làm thêm nào cần {ai_pro} ({nickname}) "
                f"ghi nhớ và nhắc lịch giúp không?"
            )
            prompts = [
                "Sáng mai 7h30 mình có lịch thi, nhắc mình trước 30 phút nhé",
                "Gần đây mình hơi khó ngủ vào ban đêm",
                "Hướng dẫn mình bài tập thở hộp 4-4-4-4",
            ]

        return {
            "greeting_text": greeting_text,
            "companion_nickname": nickname,
            "upcoming_event": upcoming_event,
            "just_finished_event": just_finished_event,
            "suggested_prompts": prompts,
            "latency_ms": round((time.perf_counter() - t0) * 1000.0, 2),
        }

    app.include_router(router)
