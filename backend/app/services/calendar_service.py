"""
MindCheck Campus v4 — Google Calendar Dual-Mode & Vietnamese Schedule Service (Pillar 2)
- Hỗ trợ 2 chế độ: `google_oauth` (Production HTTPS + Fernet encryption) & `sandbox` (mặc định khi thiếu GOOGLE_CLIENT_ID + deeplink Google Calendar).
- Trích xuất thời gian tương đối tiếng Việt chính xác theo múi giờ Asia/Ho_Chi_Minh (+07:00).
- Bảo toàn tách biệt PII: Toàn bộ token & lịch định danh nằm trong `identity_vault`; tuyệt đối không lộ sang `anon_clinical`.
- Bắt buộc đồng thuận `purpose = 'google_calendar_sync'` & chặn tuyệt đối nhân sự (`ctsv`, `counselor`, `admin`) truy cập `/v1/calendar/*`.
"""

import base64
from datetime import datetime, timedelta, timezone
import hashlib
import hmac
import logging
import os
import re
import unicodedata
from urllib.parse import quote, urlencode
import uuid
from typing import Any, Callable, Dict, List, Optional, Tuple

from cryptography.fernet import Fernet, InvalidToken
from fastapi import APIRouter, FastAPI, Header, Query
from fastapi.responses import HTMLResponse
import httpx
from pydantic import BaseModel, Field

logger = logging.getLogger("mindcheck.calendar")

VN_TZ = timezone(timedelta(hours=7))
GOOGLE_CALENDAR_SCOPE = "https://www.googleapis.com/auth/calendar.events"
VALID_SCHEDULE_CATEGORIES = ("study", "exam", "work", "self_care", "other")


def now_vn() -> datetime:
    return datetime.now(VN_TZ)


def _strip_accents(text: str) -> str:
    decomposed = unicodedata.normalize("NFD", (text or "").replace("đ", "d").replace("Đ", "D"))
    return "".join(ch for ch in decomposed if unicodedata.category(ch) != "Mn").lower()


def get_effective_calendar_mode() -> str:
    raw_mode = (os.getenv("CALENDAR_MODE", "sandbox") or "sandbox").strip().lower()
    client_id = (os.getenv("GOOGLE_CLIENT_ID", "") or "").strip()
    client_secret = (os.getenv("GOOGLE_CLIENT_SECRET", "") or "").strip()
    if raw_mode == "google_oauth" and client_id and client_secret:
        return "google_oauth"
    return "sandbox"


def _get_fernet() -> Fernet:
    raw_key = (os.getenv("CALENDAR_TOKEN_ENCRYPTION_KEY", "") or "").strip()
    if raw_key:
        try:
            return Fernet(raw_key.encode("utf-8"))
        except Exception:
            pass
    seed_material = (raw_key or "mindcheck-campus-dev-calendar-key-v4").encode("utf-8")
    derived = hashlib.pbkdf2_hmac("sha256", seed_material, b"mindcheck_fernet_salt_v4", 100_000, dklen=32)
    return Fernet(base64.urlsafe_b64encode(derived))


def encrypt_calendar_token(plain_token: str) -> str:
    if not plain_token:
        return ""
    return _get_fernet().encrypt(plain_token.encode("utf-8")).decode("utf-8")


def decrypt_calendar_token(cipher_text: str) -> str:
    if not cipher_text:
        return ""
    try:
        return _get_fernet().decrypt(cipher_text.encode("utf-8")).decode("utf-8")
    except InvalidToken:
        logger.warning("Failed to decrypt calendar OAuth token (key rotated or corrupted).")
        return ""


def _parse_iso_vn(iso_str: str) -> datetime:
    cleaned = (iso_str or "").strip()
    if cleaned.endswith("Z"):
        cleaned = cleaned[:-1] + "+00:00"
    dt = datetime.fromisoformat(cleaned)
    if dt.tzinfo is None:
        return dt.replace(tzinfo=VN_TZ)
    return dt.astimezone(VN_TZ)


def build_google_calendar_deeplink(
    title: str,
    start_iso: str,
    end_iso: str,
    notes: str = "",
) -> str:
    try:
        s_dt = _parse_iso_vn(start_iso).astimezone(timezone.utc)
        e_dt = _parse_iso_vn(end_iso).astimezone(timezone.utc)
    except Exception:
        s_dt = datetime.now(timezone.utc) + timedelta(hours=2)
        e_dt = s_dt + timedelta(hours=1)

    dates_param = f"{s_dt.strftime('%Y%m%dT%H%M%SZ')}/{e_dt.strftime('%Y%m%dT%H%M%SZ')}"
    details = (notes or "Tạo từ người bạn đồng hành MindCheck Campus").strip()
    return (
        "https://calendar.google.com/calendar/render?action=TEMPLATE"
        f"&text={quote(title.strip() or 'Lịch sinh viên MindCheck')}"
        f"&dates={dates_param}"
        f"&details={quote(details)}"
        "&ctz=Asia/Ho_Chi_Minh"
    )


# ============================================================================
# BỘ PHÂN TÍCH LỊCH TRÌNH TIẾNG VIỆT (FALLBACK PARSER - ASIA/HO_CHI_MINH)
# ============================================================================

_CATEGORY_KEYWORDS: List[Tuple[str, Tuple[str, ...], str]] = [
    ("exam", ("thi ", "thi cuoi ky", "thi giua ky", "kiem tra", "bao ve do an", "bao ve", "van dap", "kiem tra giua ky"), "Lịch thi / kiểm tra"),
    ("work", ("ca lam", "lam them", "di lam", "part-time", "part time", "truc ca", "gia su", "phuc vu"), "Ca làm thêm"),
    ("study", ("hoc ", "on thi", "on bai", "do an", "hop nhom", "thuyet trinh", "thuc hanh", "len lop", "nop bai", "deadline"), "Lịch học / ôn tập"),
    ("self_care", ("tap tho", "thien", "chay bo", "tap the duc", "nghi ngoi", "ngu som"), "Chăm sóc bản thân"),
]

_WEEKDAY_MAP = {
    "2": 0,
    "hai": 0,
    "3": 1,
    "ba": 1,
    "4": 2,
    "tu": 2,
    "5": 3,
    "nam": 3,
    "6": 4,
    "sau": 4,
    "7": 5,
    "bay": 5,
    "cn": 6,
    "chu nhat": 6,
}


def _detect_category_and_default_title(clause: str, unaccented: str) -> Tuple[str, str]:
    padded = f" {unaccented} "
    for cat, kws, fallback_title in _CATEGORY_KEYWORDS:
        if any(k in padded for k in kws):
            cleaned = re.sub(
                r"(?i)\b(nhắc\s*(mình|em|tôi)?\s*trước\s*\d+\s*(phút|p|tiếng|giờ)|nhé|nha|ạ|với)\b",
                "",
                clause,
            ).strip(" ,.;:-")
            title = cleaned[:78] if len(cleaned) >= 6 else fallback_title
            title = title[0].upper() + title[1:] if title else fallback_title
            return cat, title
    if any(w in padded for w in ("nhac lich", "dat lich", "hen ", "lich ")):
        cleaned = clause.strip(" ,.;:-")[:78]
        return "other", (cleaned[0].upper() + cleaned[1:] if cleaned else "Lời nhắc cá nhân")
    return "", ""


def _parse_reminder_minutes(full_unaccented: str) -> int:
    m = re.search(r"nhac(?:\s+\w+){0,2}\s+truoc\s+(\d{1,3})\s*(phut|p|tieng|gio|h)\b", full_unaccented)
    if not m:
        return 30
    val = int(m.group(1))
    unit = m.group(2)
    if unit in ("tieng", "gio", "h"):
        return min(val * 60, 1440)
    return min(max(val, 5), 1440)


def _resolve_target_date(unaccented: str, base_dt: datetime) -> Tuple[datetime, bool]:
    # 1. Ngày cụ thể DD/MM(/YYYY)
    m_date = re.search(r"\b(\d{1,2})[/-](\d{1,2})(?:[/-](\d{2,4}))?\b", unaccented)
    if m_date:
        day, month = int(m_date.group(1)), int(m_date.group(2))
        year = int(m_date.group(3)) if m_date.group(3) else base_dt.year
        if year < 100:
            year += 2000
        try:
            return base_dt.replace(year=year, month=month, day=day), True
        except ValueError:
            pass

    # 2. Tương đối: hôm nay, ngày mai, ngày mốt/ngày kia
    if any(k in unaccented for k in ("ngay mot", "ngay kia")):
        return base_dt + timedelta(days=2), True
    if any(k in unaccented for k in ("ngay mai", "sang mai", "trua mai", "chieu mai", "toi mai", "dem mai", " mai ")):
        return base_dt + timedelta(days=1), True
    if any(k in unaccented for k in ("hom nay", "sang nay", "trua nay", "chieu nay", "toi nay", "dem nay")):
        return base_dt, True

    # 3. Thứ trong tuần (thứ 2..7, chủ nhật + tuần này / tuần sau)
    m_wd = re.search(r"\b(?:thu\s*(2|3|4|5|6|7|hai|ba|tu|nam|sau|bay)|(chu nhat|cn))\b", unaccented)
    if m_wd:
        key = (m_wd.group(1) or m_wd.group(2) or "").strip()
        target_wd = _WEEKDAY_MAP.get(key, 0)
        days_ahead = target_wd - base_dt.weekday()
        if "tuan sau" in unaccented or "tuan toi" in unaccented:
            if days_ahead <= 0:
                days_ahead += 7
            else:
                days_ahead += 7
        else:
            if days_ahead < 0 or (days_ahead == 0 and base_dt.hour >= 21):
                days_ahead += 7
        return base_dt + timedelta(days=days_ahead), True

    return base_dt + timedelta(days=1), False


def _adjust_hour_by_period(hour: int, unaccented: str) -> int:
    if hour > 12:
        return min(hour, 23)
    if any(p in unaccented for p in ("toi", "dem")) and hour < 12:
        return min(hour + 12, 23)
    if "chieu" in unaccented and 1 <= hour <= 11:
        return hour + 12
    if "trua" in unaccented and hour == 12:
        return 12
    return hour


def _parse_time_window(unaccented: str) -> Tuple[int, int, int, int, bool]:
    # Dạng khoảng: từ 18h đến 22h / 18h30 - 21h30 / 18:00 den 22:00
    m_range = re.search(
        r"(?:tu\s*)?(\d{1,2})(?:[:h](\d{1,2})|\s*gio(?:\s*(\d{1,2}))?)?\s*(?:h|gio)?\s*(?:den|toi|-|–)\s*(\d{1,2})(?:[:h](\d{1,2})|\s*gio(?:\s*(\d{1,2}))?)?",
        unaccented,
    )
    if m_range:
        sh = int(m_range.group(1))
        sm = int(m_range.group(2) or m_range.group(3) or 0)
        eh = int(m_range.group(4))
        em = int(m_range.group(5) or m_range.group(6) or 0)
        sh = _adjust_hour_by_period(sh, unaccented)
        if eh <= sh and eh < 12:
            eh += 12
        eh = min(max(eh, sh + 1 if em <= sm else sh), 23)
        return sh, min(sm, 59), eh, min(em, 59), True

    # Dạng 1 mốc giờ: 7h30, 07:30, 7 giờ 30, 19h
    m_single = re.search(r"\b(\d{1,2})(?:[:h](\d{1,2})?|\s+gio(?:\s*(\d{1,2}))?)\b", unaccented)
    if m_single and (
        ":" in m_single.group(0)
        or "h" in m_single.group(0)
        or "gio" in m_single.group(0)
    ):
        sh = _adjust_hour_by_period(int(m_single.group(1)), unaccented)
        sm = int(m_single.group(2) or m_single.group(3) or 0)
        end_total = min(sh * 60 + sm + 90, 23 * 60 + 45)
        return sh, min(sm, 59), end_total // 60, end_total % 60, True

    # Buổi không ghi giờ cụ thể
    if "sang" in unaccented:
        return 8, 0, 9, 30, True
    if "chieu" in unaccented:
        return 14, 0, 15, 30, True
    if "toi" in unaccented:
        return 19, 0, 21, 0, True

    return 9, 0, 10, 30, False


def extract_schedule_proposals_vi(
    text: str,
    reference_vn: Optional[datetime] = None,
) -> List[Dict[str, Any]]:
    """
    Trích xuất danh sách đề xuất lịch trình tiếng Việt (hỗ trợ đa mệnh đề trong cùng 1 câu nói).
    """
    raw = (text or "").strip()
    if len(raw) < 6:
        return []

    base_dt = (reference_vn or now_vn()).astimezone(VN_TZ).replace(second=0, microsecond=0)
    full_unacc = f" {_strip_accents(raw)} "
    default_reminder = _parse_reminder_minutes(full_unacc)

    # Tách câu ghép nhiều sự kiện (VD: "sáng mai 7h30 thi CSDL, còn tối thứ 5 từ 18h đến 22h có ca làm thêm")
    clauses = re.split(
        r"(?i)(?:;\s*|\.\s+|\n+|,\s*(?:còn|và|rồi|sau đó|đồng thời)\s+|\s+(?:còn|và)\s+(?=(?:sáng|trưa|chiều|tối|đêm|thứ|chủ nhật|ngày)\b))",
        raw,
    )

    proposals: List[Dict[str, Any]] = []
    seen_slots = set()

    for clause in clauses:
        c_clean = clause.strip()
        if len(c_clean) < 5:
            continue
        c_unacc = f" {_strip_accents(c_clean)} "
        cat, title = _detect_category_and_default_title(c_clean, c_unacc)
        if not cat:
            continue

        target_day, has_date = _resolve_target_date(c_unacc, base_dt)
        sh, sm, eh, em, has_time = _parse_time_window(c_unacc)
        if not has_date and not has_time:
            continue

        start_dt = target_day.replace(hour=sh, minute=sm, second=0, microsecond=0)
        end_dt = target_day.replace(hour=eh, minute=em, second=0, microsecond=0)
        if end_dt <= start_dt:
            end_dt = start_dt + timedelta(minutes=90)

        slot_key = (cat, start_dt.isoformat())
        if slot_key in seen_slots:
            continue
        seen_slots.add(slot_key)

        clause_rem = _parse_reminder_minutes(c_unacc) if "nhac" in c_unacc else default_reminder
        proposals.append(
            {
                "proposal_id": f"sprop_{uuid.uuid4().hex[:8]}",
                "title": title,
                "category": cat,
                "start_time": start_dt.isoformat(),
                "end_time": end_dt.isoformat(),
                "reminder_minutes": clause_rem,
                "notes": f"Gợi ý từ trò chuyện MindCheck ({cat})",
            }
        )

    return proposals[:3]


def normalize_llm_schedule_proposals(
    raw_items: Any,
    fallback_text: str,
    reference_vn: Optional[datetime] = None,
) -> List[Dict[str, Any]]:
    """Chuẩn hóa danh sách schedule_proposals từ LLM; tự động bổ sung từ parser tiếng Việt nếu LLM bỏ sót."""
    ref = (reference_vn or now_vn()).astimezone(VN_TZ)
    normalized: List[Dict[str, Any]] = []

    if isinstance(raw_items, list):
        for item in raw_items[:3]:
            if not isinstance(item, dict):
                continue
            title = str(item.get("title") or "").strip()[:100]
            if not title:
                continue
            cat = str(item.get("category") or "other").strip().lower()
            if cat not in VALID_SCHEDULE_CATEGORIES:
                cat = "other"
            try:
                s_dt = _parse_iso_vn(str(item.get("start_time") or ""))
            except Exception:
                continue
            try:
                e_dt = _parse_iso_vn(str(item.get("end_time") or ""))
                if e_dt <= s_dt:
                    e_dt = s_dt + timedelta(minutes=90)
            except Exception:
                e_dt = s_dt + timedelta(minutes=90)
            rem = item.get("reminder_minutes")
            try:
                rem_int = min(max(int(rem if rem is not None else 30), 5), 1440)
            except Exception:
                rem_int = 30
            normalized.append(
                {
                    "proposal_id": str(item.get("proposal_id") or f"sprop_{uuid.uuid4().hex[:8]}"),
                    "title": title,
                    "category": cat,
                    "start_time": s_dt.isoformat(),
                    "end_time": e_dt.isoformat(),
                    "reminder_minutes": rem_int,
                    "notes": str(item.get("notes") or "").strip()[:240],
                }
            )

    if normalized:
        return normalized
    return extract_schedule_proposals_vi(fallback_text, reference_vn=ref)


def build_anonymized_48h_schedule_context(conn: Any, user_id: str) -> str:
    """
    Chỉ trích xuất khung ngữ cảnh ẩn danh (loại sự kiện + buổi tương đối) trong 48h tới trên RAM.
    TUYỆT ĐỐI KHÔNG đưa email, tên riêng, địa chỉ hay PII sang vùng anon_clinical.
    """
    if not user_id:
        return ""
    cur_vn = now_vn()
    win_start = (cur_vn - timedelta(hours=3)).isoformat()
    win_end = (cur_vn + timedelta(hours=48)).isoformat()
    try:
        rows = conn.execute(
            """
            SELECT category, start_time
            FROM student_schedule_events
            WHERE user_id = ? AND status = 'scheduled'
              AND start_time >= ? AND start_time <= ?
            ORDER BY start_time ASC
            LIMIT 4
            """,
            (user_id, win_start, win_end),
        ).fetchall()
    except Exception:
        return ""

    if not rows:
        return ""

    cat_vi = {
        "exam": "kỳ thi/kiểm tra",
        "work": "ca làm thêm",
        "study": "buổi học/ôn bài",
        "self_care": "giờ nghỉ ngơi tự chăm sóc",
        "other": "lịch cá nhân",
    }
    hints: List[str] = []
    for r in rows:
        try:
            s_dt = _parse_iso_vn(r["start_time"])
            day_lbl = "hôm nay" if s_dt.date() == cur_vn.date() else "ngày mai/sắp tới"
            hints.append(f"{cat_vi.get(r['category'], 'lịch cá nhân')} ({day_lbl} lúc {s_dt.strftime('%H:%M')})")
        except Exception:
            continue
    return "; ".join(hints)


# ============================================================================
# PYDANTIC SCHEMAS & GOOGLE CALENDAR SYNC HELPERS
# ============================================================================


class CalendarEventCreateInput(BaseModel):
    proposal_id: Optional[str] = ""
    title: str
    category: str = "study"
    start_time: str
    end_time: Optional[str] = None
    reminder_minutes: int = Field(default=30, ge=0, le=1440)
    notes: str = ""
    consent_id: Optional[str] = None


class CalendarEventPatchInput(BaseModel):
    title: Optional[str] = None
    category: Optional[str] = None
    start_time: Optional[str] = None
    end_time: Optional[str] = None
    reminder_minutes: Optional[int] = Field(default=None, ge=0, le=1440)
    notes: Optional[str] = None
    status: Optional[str] = None


async def _refresh_google_access_token_if_needed(conn: Any, integration_row: Any, now_iso_fn: Callable) -> str:
    access_tok = decrypt_calendar_token(integration_row["encrypted_access_token"] or "")
    refresh_tok = decrypt_calendar_token(integration_row["encrypted_refresh_token"] or "")
    expiry_raw = (integration_row["token_expiry"] or "").strip()

    still_valid = False
    if access_tok and expiry_raw:
        try:
            exp_dt = datetime.fromisoformat(expiry_raw.replace("Z", "+00:00"))
            if exp_dt > datetime.now(timezone.utc) + timedelta(seconds=90):
                still_valid = True
        except Exception:
            pass

    if still_valid:
        return access_tok
    if not refresh_tok:
        return access_tok

    client_id = os.getenv("GOOGLE_CLIENT_ID", "").strip()
    client_secret = os.getenv("GOOGLE_CLIENT_SECRET", "").strip()
    if not client_id or not client_secret:
        return access_tok

    try:
        async with httpx.AsyncClient(timeout=10.0) as client:
            resp = await client.post(
                "https://oauth2.googleapis.com/token",
                data={
                    "client_id": client_id,
                    "client_secret": client_secret,
                    "refresh_token": refresh_tok,
                    "grant_type": "refresh_token",
                },
            )
            if resp.status_code == 200:
                body = resp.json()
                new_access = body.get("access_token", "")
                expires_in = int(body.get("expires_in", 3500))
                new_exp = (datetime.now(timezone.utc) + timedelta(seconds=expires_in)).isoformat()
                if new_access:
                    conn.execute(
                        """
                        UPDATE calendar_integrations
                        SET encrypted_access_token = ?, token_expiry = ?, updated_at = ?
                        WHERE user_id = ?
                        """,
                        (
                            encrypt_calendar_token(new_access),
                            new_exp,
                            now_iso_fn(),
                            integration_row["user_id"],
                        ),
                    )
                    return new_access
    except Exception as exc:
        logger.warning("Google token refresh failed: %s", type(exc).__name__)
    return access_tok


async def _push_event_to_google_calendar(
    access_token: str,
    title: str,
    start_iso: str,
    end_iso: str,
    reminder_minutes: int,
    notes: str,
) -> Optional[str]:
    if not access_token:
        return None
    payload = {
        "summary": title,
        "description": notes or "Sự kiện đồng hành từ MindCheck Campus",
        "start": {"dateTime": start_iso, "timeZone": "Asia/Ho_Chi_Minh"},
        "end": {"dateTime": end_iso, "timeZone": "Asia/Ho_Chi_Minh"},
        "reminders": {
            "useDefault": False,
            "overrides": [{"method": "popup", "minutes": reminder_minutes}],
        },
    }
    try:
        async with httpx.AsyncClient(timeout=12.0) as client:
            resp = await client.post(
                "https://www.googleapis.com/calendar/v3/calendars/primary/events",
                headers={"Authorization": f"Bearer {access_token}"},
                json=payload,
            )
            if resp.status_code in (200, 201):
                return str(resp.json().get("id") or "")
    except Exception as exc:
        logger.warning("Google Calendar event insert failed: %s", type(exc).__name__)
    return None


async def _delete_event_on_google_calendar(access_token: str, external_event_id: str) -> None:
    if not access_token or not external_event_id:
        return
    try:
        async with httpx.AsyncClient(timeout=10.0) as client:
            await client.delete(
                f"https://www.googleapis.com/calendar/v3/calendars/primary/events/{external_event_id}",
                headers={"Authorization": f"Bearer {access_token}"},
            )
    except Exception:
        pass


def _serialize_schedule_event(row: Any) -> Dict[str, Any]:
    return {
        "event_id": row["event_id"],
        "proposal_id": row["proposal_id"] or "",
        "title": row["title"],
        "category": row["category"],
        "start_time": row["start_time"],
        "end_time": row["end_time"],
        "reminder_minutes": int(row["reminder_minutes"] or 30),
        "notes": row["notes"] or "",
        "sync_mode": row["sync_mode"] or "sandbox",
        "external_event_id": row["external_event_id"] or "",
        "google_calendar_deeplink": row["google_calendar_deeplink"] or "",
        "status": row["status"] or "scheduled",
        "created_at": row["created_at"],
        "updated_at": row["updated_at"],
    }


def _sign_oauth_state(user_id: str, consent_id: str) -> str:
    secret = (os.getenv("CALENDAR_TOKEN_ENCRYPTION_KEY", "") or "mindcheck-oauth-state-secret").encode("utf-8")
    msg = f"{user_id}|{consent_id}".encode("utf-8")
    sig = hmac.new(secret, msg, hashlib.sha256).hexdigest()[:20]
    raw = f"{user_id}|{consent_id}|{sig}"
    return base64.urlsafe_b64encode(raw.encode("utf-8")).decode("utf-8")


def _verify_oauth_state(state_token: str) -> Optional[Tuple[str, str]]:
    try:
        decoded = base64.urlsafe_b64decode(state_token.encode("utf-8")).decode("utf-8")
        user_id, consent_id, sig = decoded.split("|", 2)
        secret = (os.getenv("CALENDAR_TOKEN_ENCRYPTION_KEY", "") or "mindcheck-oauth-state-secret").encode("utf-8")
        expected = hmac.new(secret, f"{user_id}|{consent_id}".encode("utf-8"), hashlib.sha256).hexdigest()[:20]
        if hmac.compare_digest(sig, expected):
            return user_id, consent_id
    except Exception:
        return None
    return None


def register_calendar_routes(app: FastAPI, deps: Dict[str, Any]) -> None:
    get_db: Callable = deps["get_db"]
    now_iso: Callable = deps["now_iso"]
    resolve_bearer_session: Callable = deps["resolve_bearer_session"]
    log_audit_event: Callable = deps["log_audit_event"]
    verify_consent: Callable = deps["verify_consent"]
    ApiError = deps["ApiError"]

    router = APIRouter(prefix="/v1/calendar", tags=["Google Calendar & Student Schedule"])

    def _guard_student_calendar_actor(
        conn: Any,
        target: str,
        authorization: str = "",
        x_subject_id: str = "",
        x_staff_id: str = "",
        x_staff_role: str = "",
        x_admin_actor: str = "",
    ) -> Tuple[str, str, str]:
        """
        Chặn tuyệt đối ctsv, counselor, admin truy cập /v1/calendar/* (ghi log DENIED).
        Trả về (user_id_in_identity_vault, subject_id_in_ram, email).
        """
        session = resolve_bearer_session(conn, authorization)
        if session and session["role"] in ("ctsv", "counselor", "admin"):
            log_audit_event(
                conn,
                actor=session["principal_id"],
                action="ACCESS_STUDENT_CALENDAR",
                target=target,
                result="DENIED_STAFF_CALENDAR_ACCESS",
            )
            raise ApiError(
                status_code=403,
                code="FORBIDDEN_STAFF_CALENDAR_ACCESS",
                message="Nhân sự nhà trường / Quản trị viên bị cấm truy cập lịch cá nhân của sinh viên.",
            )

        staff_hdr_actor = (x_admin_actor or x_staff_id or x_staff_role).strip()
        if staff_hdr_actor:
            log_audit_event(
                conn,
                actor=staff_hdr_actor,
                action="ACCESS_STUDENT_CALENDAR",
                target=target,
                result="DENIED_STAFF_CALENDAR_ACCESS",
            )
            raise ApiError(
                status_code=403,
                code="FORBIDDEN_STAFF_CALENDAR_ACCESS",
                message="Tài khoản nhân sự không được phép truy cập API lịch cá nhân của sinh viên.",
            )

        if session and session["role"] in ("student", "guest"):
            user_id = session["principal_id"]
            subj = (session["subject_id"] or x_subject_id or "").strip()
            email = (session["email"] or "").strip()
            return user_id, subj, email

        hdr_subj = (x_subject_id or "").strip()
        if hdr_subj:
            # Phiên khách cục bộ dùng mã băm một chiều làm khóa tách biệt ở identity_vault (không lưu subject_id gốc)
            anon_vault_key = "guest_cal_" + hashlib.sha256(hdr_subj.encode("utf-8")).hexdigest()[:14]
            return anon_vault_key, hdr_subj, ""

        raise ApiError(
            status_code=401,
            code="CALENDAR_AUTH_REQUIRED",
            message="Vui lòng đăng nhập tài khoản sinh viên để quản lý lịch trình.",
        )

    def _find_active_calendar_consent(conn: Any, subject_id: str, explicit_consent_id: Optional[str] = None) -> str:
        if explicit_consent_id and explicit_consent_id.strip():
            row = verify_consent(
                conn,
                explicit_consent_id.strip(),
                expected_purpose="google_calendar_sync",
                expected_subject_id=subject_id or None,
            )
            return row["consent_id"]

        if not subject_id:
            raise ApiError(
                status_code=403,
                code="CONSENT_REQUIRED",
                message="Vui lòng bật đồng thuận 'google_calendar_sync' trước khi đồng bộ lịch.",
            )

        latest = conn.execute(
            """
            SELECT consent_id, decision FROM consents
            WHERE subject_id = ? AND purpose = 'google_calendar_sync'
            ORDER BY created_at DESC LIMIT 1
            """,
            (subject_id,),
        ).fetchone()
        if not latest or latest["decision"] != "accepted":
            raise ApiError(
                status_code=403,
                code="CONSENT_REQUIRED",
                message="Cần đồng thuận tường minh (purpose='google_calendar_sync') trước khi lưu hoặc đồng bộ lịch.",
            )
        return latest["consent_id"]

    @router.get("/status")
    def get_calendar_status(
        authorization: str = Header(default=""),
        x_subject_id: str = Header(default=""),
        x_staff_id: str = Header(default=""),
        x_staff_role: str = Header(default=""),
        x_admin_actor: str = Header(default=""),
    ):
        mode = get_effective_calendar_mode()
        with get_db() as conn:
            user_id, subj, email = _guard_student_calendar_actor(
                conn,
                target="CalendarStatus",
                authorization=authorization,
                x_subject_id=x_subject_id,
                x_staff_id=x_staff_id,
                x_staff_role=x_staff_role,
                x_admin_actor=x_admin_actor,
            )
            consent_row = None
            if subj:
                consent_row = conn.execute(
                    """
                    SELECT consent_id, decision FROM consents
                    WHERE subject_id = ? AND purpose = 'google_calendar_sync'
                    ORDER BY created_at DESC LIMIT 1
                    """,
                    (subj,),
                ).fetchone()
            consent_granted = bool(consent_row and consent_row["decision"] == "accepted")
            integ = conn.execute(
                "SELECT * FROM calendar_integrations WHERE user_id = ?",
                (user_id,),
            ).fetchone()
            now_vn_iso = (now_vn() - timedelta(hours=1)).isoformat()
            upcoming_cnt = conn.execute(
                """
                SELECT COUNT(*) AS cnt FROM student_schedule_events
                WHERE user_id = ? AND status = 'scheduled' AND start_time >= ?
                """,
                (user_id, now_vn_iso),
            ).fetchone()["cnt"]

            sync_status = "disconnected"
            if consent_granted:
                if integ and integ["sync_status"] == "connected" and mode == "google_oauth":
                    sync_status = "connected"
                else:
                    sync_status = "sandbox_active" if mode == "sandbox" else (integ["sync_status"] if integ else "ready_to_connect")

            return {
                "calendar_mode": mode,
                "consent_granted": consent_granted,
                "consent_id": consent_row["consent_id"] if consent_granted and consent_row else None,
                "sync_status": sync_status,
                "connected_email": (integ["calendar_email"] if integ else "") or email,
                "oauth_configured": bool(os.getenv("GOOGLE_CLIENT_ID", "").strip()),
                "upcoming_events_count": int(upcoming_cnt or 0),
                "timezone": "Asia/Ho_Chi_Minh",
            }

    @router.get("/auth-url")
    def get_google_calendar_auth_url(
        authorization: str = Header(default=""),
        x_subject_id: str = Header(default=""),
        x_staff_id: str = Header(default=""),
        x_staff_role: str = Header(default=""),
        x_admin_actor: str = Header(default=""),
    ):
        mode = get_effective_calendar_mode()
        with get_db() as conn:
            user_id, subj, email = _guard_student_calendar_actor(
                conn,
                target="CalendarAuthUrl",
                authorization=authorization,
                x_subject_id=x_subject_id,
                x_staff_id=x_staff_id,
                x_staff_role=x_staff_role,
                x_admin_actor=x_admin_actor,
            )
            consent_id = _find_active_calendar_consent(conn, subj)

            if mode == "sandbox":
                ts = now_iso()
                conn.execute(
                    """
                    INSERT INTO calendar_integrations (
                        user_id, provider, calendar_email, sync_status, consent_id, created_at, updated_at
                    ) VALUES (?, 'sandbox', ?, 'sandbox_active', ?, ?, ?)
                    ON CONFLICT(user_id) DO UPDATE SET
                        provider = 'sandbox',
                        sync_status = 'sandbox_active',
                        consent_id = excluded.consent_id,
                        updated_at = excluded.updated_at
                    """,
                    (user_id, email, consent_id, ts, ts),
                )
                return {
                    "calendar_mode": "sandbox",
                    "auth_url": None,
                    "sync_status": "sandbox_active",
                    "message": "Chế độ Sandbox đang bật: lịch được lưu an toàn nội bộ kèm liên kết mở nhanh Google Calendar 1 chạm.",
                }

            client_id = os.getenv("GOOGLE_CLIENT_ID", "").strip()
            redirect_uri = os.getenv("GOOGLE_REDIRECT_URI", "http://127.0.0.1:8000/v1/calendar/callback").strip()
            state_tok = _sign_oauth_state(user_id, consent_id)
            params = {
                "client_id": client_id,
                "redirect_uri": redirect_uri,
                "response_type": "code",
                "scope": GOOGLE_CALENDAR_SCOPE,
                "access_type": "offline",
                "prompt": "consent",
                "state": state_tok,
            }
            return {
                "calendar_mode": "google_oauth",
                "auth_url": f"https://accounts.google.com/o/oauth2/v2/auth?{urlencode(params)}",
                "scope": GOOGLE_CALENDAR_SCOPE,
            }

    @router.get("/callback")
    async def google_calendar_oauth_callback(
        code: str = Query(default=""),
        state: str = Query(default=""),
        error: str = Query(default=""),
    ):
        if error:
            raise ApiError(status_code=400, code="GOOGLE_OAUTH_DENIED", message=f"Google OAuth từ chối kết nối: {error}")
        verified = _verify_oauth_state(state)
        if not code or not verified:
            raise ApiError(status_code=400, code="INVALID_OAUTH_CALLBACK", message="Tham số xác thực OAuth state/code không hợp lệ.")

        user_id, consent_id = verified
        client_id = os.getenv("GOOGLE_CLIENT_ID", "").strip()
        client_secret = os.getenv("GOOGLE_CLIENT_SECRET", "").strip()
        redirect_uri = os.getenv("GOOGLE_REDIRECT_URI", "http://127.0.0.1:8000/v1/calendar/callback").strip()

        async with httpx.AsyncClient(timeout=12.0) as client:
            resp = await client.post(
                "https://oauth2.googleapis.com/token",
                data={
                    "code": code,
                    "client_id": client_id,
                    "client_secret": client_secret,
                    "redirect_uri": redirect_uri,
                    "grant_type": "authorization_code",
                },
            )
            if resp.status_code != 200:
                raise ApiError(
                    status_code=400,
                    code="OAUTH_TOKEN_EXCHANGE_FAILED",
                    message="Không thể đổi mã xác thực Google OAuth lấy token.",
                )
            tok_data = resp.json()

        access_tok = tok_data.get("access_token", "")
        refresh_tok = tok_data.get("refresh_token", "")
        expires_in = int(tok_data.get("expires_in", 3500))
        expiry_iso = (datetime.now(timezone.utc) + timedelta(seconds=expires_in)).isoformat()
        ts = now_iso()

        with get_db() as conn:
            conn.execute(
                """
                INSERT INTO calendar_integrations (
                    user_id, provider, calendar_email, encrypted_access_token, encrypted_refresh_token,
                    token_expiry, scopes, sync_status, consent_id, created_at, updated_at
                ) VALUES (?, 'google_oauth', '', ?, ?, ?, ?, 'connected', ?, ?, ?)
                ON CONFLICT(user_id) DO UPDATE SET
                    provider = 'google_oauth',
                    encrypted_access_token = excluded.encrypted_access_token,
                    encrypted_refresh_token = CASE
                        WHEN excluded.encrypted_refresh_token != '' THEN excluded.encrypted_refresh_token
                        ELSE calendar_integrations.encrypted_refresh_token
                    END,
                    token_expiry = excluded.token_expiry,
                    scopes = excluded.scopes,
                    sync_status = 'connected',
                    consent_id = excluded.consent_id,
                    updated_at = excluded.updated_at
                """,
                (
                    user_id,
                    encrypt_calendar_token(access_tok),
                    encrypt_calendar_token(refresh_tok),
                    expiry_iso,
                    GOOGLE_CALENDAR_SCOPE,
                    consent_id,
                    ts,
                    ts,
                ),
            )
        return HTMLResponse(
            content=(
                "<html><body style='font-family:sans-serif;text-align:center;padding:40px;'>"
                "<h2 style='color:#0D9488;'>Đã kết nối Google Calendar thành công!</h2>"
                "<p>Bạn có thể đóng tab này và quay lại ứng dụng MindCheck Campus.</p>"
                "</body></html>"
            )
        )

    @router.delete("/disconnect")
    async def disconnect_calendar(
        authorization: str = Header(default=""),
        x_subject_id: str = Header(default=""),
        x_staff_id: str = Header(default=""),
        x_staff_role: str = Header(default=""),
        x_admin_actor: str = Header(default=""),
    ):
        with get_db() as conn:
            user_id, subj, _ = _guard_student_calendar_actor(
                conn,
                target="CalendarDisconnect",
                authorization=authorization,
                x_subject_id=x_subject_id,
                x_staff_id=x_staff_id,
                x_staff_role=x_staff_role,
                x_admin_actor=x_admin_actor,
            )
            integ = conn.execute(
                "SELECT * FROM calendar_integrations WHERE user_id = ?",
                (user_id,),
            ).fetchone()
            tok_to_revoke = ""
            if integ:
                tok_to_revoke = decrypt_calendar_token(
                    integ["encrypted_refresh_token"] or integ["encrypted_access_token"] or ""
                )
            ts = now_iso()
            conn.execute(
                """
                UPDATE calendar_integrations
                SET encrypted_access_token = '',
                    encrypted_refresh_token = '',
                    token_expiry = '',
                    sync_status = 'disconnected',
                    updated_at = ?
                WHERE user_id = ?
                """,
                (ts, user_id),
            )
            if subj:
                conn.execute(
                    """
                    INSERT INTO consents (consent_id, subject_id, purpose, version, decision, created_at)
                    VALUES (?, ?, 'google_calendar_sync', 'v4.0-2026', 'revoked', ?)
                    """,
                    (f"con_{uuid.uuid4().hex[:8]}", subj, ts),
                )

        if tok_to_revoke:
            try:
                async with httpx.AsyncClient(timeout=6.0) as client:
                    await client.post(
                        "https://oauth2.googleapis.com/revoke",
                        params={"token": tok_to_revoke},
                    )
            except Exception:
                pass

        return {"disconnected": True, "sync_status": "disconnected", "updated_at": now_iso()}

    @router.get("/events/upcoming")
    def list_upcoming_calendar_events(
        days: int = Query(default=14, ge=1, le=60),
        authorization: str = Header(default=""),
        x_subject_id: str = Header(default=""),
        x_staff_id: str = Header(default=""),
        x_staff_role: str = Header(default=""),
        x_admin_actor: str = Header(default=""),
    ):
        cur_vn = now_vn()
        lower_bound = (cur_vn - timedelta(hours=2)).isoformat()
        upper_bound = (cur_vn + timedelta(days=days)).isoformat()
        with get_db() as conn:
            user_id, _, _ = _guard_student_calendar_actor(
                conn,
                target="ListUpcomingCalendarEvents",
                authorization=authorization,
                x_subject_id=x_subject_id,
                x_staff_id=x_staff_id,
                x_staff_role=x_staff_role,
                x_admin_actor=x_admin_actor,
            )
            rows = conn.execute(
                """
                SELECT * FROM student_schedule_events
                WHERE user_id = ? AND status = 'scheduled'
                  AND start_time >= ? AND start_time <= ?
                ORDER BY start_time ASC
                LIMIT 50
                """,
                (user_id, lower_bound, upper_bound),
            ).fetchall()
            return {
                "calendar_mode": get_effective_calendar_mode(),
                "timezone": "Asia/Ho_Chi_Minh",
                "items": [_serialize_schedule_event(r) for r in rows],
            }

    @router.post("/events")
    async def create_calendar_event(
        payload: CalendarEventCreateInput,
        authorization: str = Header(default=""),
        x_subject_id: str = Header(default=""),
        x_staff_id: str = Header(default=""),
        x_staff_role: str = Header(default=""),
        x_admin_actor: str = Header(default=""),
    ):
        title = payload.title.strip()
        if not title:
            raise ApiError(status_code=400, code="VALIDATION_FAILED", message="Tiêu đề lịch không được để trống.")
        cat = payload.category.strip().lower()
        if cat not in VALID_SCHEDULE_CATEGORIES:
            cat = "other"

        try:
            s_dt = _parse_iso_vn(payload.start_time)
        except Exception:
            raise ApiError(status_code=400, code="INVALID_START_TIME", message="Thời gian bắt đầu phải theo chuẩn ISO-8601.")

        if payload.end_time and payload.end_time.strip():
            try:
                e_dt = _parse_iso_vn(payload.end_time)
            except Exception:
                e_dt = s_dt + timedelta(minutes=90)
        else:
            e_dt = s_dt + timedelta(minutes=90)
        if e_dt <= s_dt:
            e_dt = s_dt + timedelta(minutes=60)

        start_iso = s_dt.isoformat()
        end_iso = e_dt.isoformat()
        deeplink = build_google_calendar_deeplink(title, start_iso, end_iso, payload.notes)
        mode = get_effective_calendar_mode()
        ts = now_iso()
        event_id = f"sch_{uuid.uuid4().hex[:10]}"

        with get_db() as conn:
            user_id, subj, email = _guard_student_calendar_actor(
                conn,
                target="CreateCalendarEvent",
                authorization=authorization,
                x_subject_id=x_subject_id,
                x_staff_id=x_staff_id,
                x_staff_role=x_staff_role,
                x_admin_actor=x_admin_actor,
            )
            consent_id = _find_active_calendar_consent(conn, subj, payload.consent_id)

            integ = conn.execute(
                "SELECT * FROM calendar_integrations WHERE user_id = ?",
                (user_id,),
            ).fetchone()
            if not integ:
                conn.execute(
                    """
                    INSERT INTO calendar_integrations (
                        user_id, provider, calendar_email, sync_status, consent_id, created_at, updated_at
                    ) VALUES (?, ?, ?, ?, ?, ?, ?)
                    """,
                    (
                        user_id,
                        mode,
                        email,
                        "sandbox_active" if mode == "sandbox" else "ready_to_connect",
                        consent_id,
                        ts,
                        ts,
                    ),
                )
                integ = conn.execute(
                    "SELECT * FROM calendar_integrations WHERE user_id = ?",
                    (user_id,),
                ).fetchone()

            external_id = ""
            effective_sync_mode = "sandbox"
            if mode == "google_oauth" and integ and integ["sync_status"] == "connected":
                access_tok = await _refresh_google_access_token_if_needed(conn, integ, now_iso)
                pushed_id = await _push_event_to_google_calendar(
                    access_token=access_tok,
                    title=title,
                    start_iso=start_iso,
                    end_iso=end_iso,
                    reminder_minutes=payload.reminder_minutes,
                    notes=payload.notes.strip(),
                )
                if pushed_id:
                    external_id = pushed_id
                    effective_sync_mode = "google_oauth"

            conn.execute(
                """
                INSERT INTO student_schedule_events (
                    event_id, user_id, proposal_id, title, category, start_time, end_time,
                    reminder_minutes, notes, sync_mode, external_event_id,
                    google_calendar_deeplink, status, created_at, updated_at
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'scheduled', ?, ?)
                """,
                (
                    event_id,
                    user_id,
                    (payload.proposal_id or "").strip(),
                    title,
                    cat,
                    start_iso,
                    end_iso,
                    payload.reminder_minutes,
                    payload.notes.strip(),
                    effective_sync_mode,
                    external_id,
                    deeplink,
                    ts,
                    ts,
                ),
            )
            saved = conn.execute(
                "SELECT * FROM student_schedule_events WHERE event_id = ?",
                (event_id,),
            ).fetchone()
            return _serialize_schedule_event(saved)

    @router.patch("/events/{event_id}")
    def patch_calendar_event(
        event_id: str,
        payload: CalendarEventPatchInput,
        authorization: str = Header(default=""),
        x_subject_id: str = Header(default=""),
        x_staff_id: str = Header(default=""),
        x_staff_role: str = Header(default=""),
        x_admin_actor: str = Header(default=""),
    ):
        with get_db() as conn:
            user_id, _, _ = _guard_student_calendar_actor(
                conn,
                target=f"PatchCalendarEvent:{event_id}",
                authorization=authorization,
                x_subject_id=x_subject_id,
                x_staff_id=x_staff_id,
                x_staff_role=x_staff_role,
                x_admin_actor=x_admin_actor,
            )
            row = conn.execute(
                "SELECT * FROM student_schedule_events WHERE event_id = ?",
                (event_id,),
            ).fetchone()
            if not row:
                raise ApiError(status_code=404, code="EVENT_NOT_FOUND", message="Không tìm thấy sự kiện lịch.")
            if row["user_id"] != user_id:
                raise ApiError(status_code=403, code="FORBIDDEN_CROSS_USER_ACCESS", message="Không có quyền chỉnh sửa lịch của người khác.")

            new_title = payload.title.strip() if payload.title is not None and payload.title.strip() else row["title"]
            new_cat = (payload.category or row["category"]).strip().lower()
            if new_cat not in VALID_SCHEDULE_CATEGORIES:
                new_cat = row["category"]
            new_start = _parse_iso_vn(payload.start_time).isoformat() if payload.start_time else row["start_time"]
            new_end = _parse_iso_vn(payload.end_time).isoformat() if payload.end_time else row["end_time"]
            new_rem = payload.reminder_minutes if payload.reminder_minutes is not None else row["reminder_minutes"]
            new_notes = payload.notes.strip() if payload.notes is not None else (row["notes"] or "")
            new_status = (payload.status or row["status"]).strip().lower()
            if new_status not in ("scheduled", "completed", "canceled"):
                new_status = row["status"]

            deeplink = build_google_calendar_deeplink(new_title, new_start, new_end, new_notes)
            ts = now_iso()
            conn.execute(
                """
                UPDATE student_schedule_events
                SET title = ?, category = ?, start_time = ?, end_time = ?,
                    reminder_minutes = ?, notes = ?, google_calendar_deeplink = ?,
                    status = ?, updated_at = ?
                WHERE event_id = ?
                """,
                (new_title, new_cat, new_start, new_end, new_rem, new_notes, deeplink, new_status, ts, event_id),
            )
            updated = conn.execute(
                "SELECT * FROM student_schedule_events WHERE event_id = ?",
                (event_id,),
            ).fetchone()
            return _serialize_schedule_event(updated)

    @router.delete("/events/{event_id}")
    async def delete_calendar_event(
        event_id: str,
        authorization: str = Header(default=""),
        x_subject_id: str = Header(default=""),
        x_staff_id: str = Header(default=""),
        x_staff_role: str = Header(default=""),
        x_admin_actor: str = Header(default=""),
    ):
        access_tok = ""
        ext_id = ""
        with get_db() as conn:
            user_id, _, _ = _guard_student_calendar_actor(
                conn,
                target=f"DeleteCalendarEvent:{event_id}",
                authorization=authorization,
                x_subject_id=x_subject_id,
                x_staff_id=x_staff_id,
                x_staff_role=x_staff_role,
                x_admin_actor=x_admin_actor,
            )
            row = conn.execute(
                "SELECT * FROM student_schedule_events WHERE event_id = ?",
                (event_id,),
            ).fetchone()
            if not row:
                raise ApiError(status_code=404, code="EVENT_NOT_FOUND", message="Không tìm thấy sự kiện lịch cần xóa.")
            if row["user_id"] != user_id:
                raise ApiError(status_code=403, code="FORBIDDEN_CROSS_USER_ACCESS", message="Không có quyền xóa lịch của người khác.")

            ext_id = row["external_event_id"] or ""
            if ext_id and row["sync_mode"] == "google_oauth":
                integ = conn.execute(
                    "SELECT * FROM calendar_integrations WHERE user_id = ?",
                    (user_id,),
                ).fetchone()
                if integ:
                    access_tok = await _refresh_google_access_token_if_needed(conn, integ, now_iso)

            conn.execute("DELETE FROM student_schedule_events WHERE event_id = ?", (event_id,))

        if access_tok and ext_id:
            await _delete_event_on_google_calendar(access_tok, ext_id)

        return {"deleted": True, "event_id": event_id}

    app.include_router(router)
