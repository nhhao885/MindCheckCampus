"""
MindCheck Campus 3.0 — Modular Backend Extensions
Bổ sung:
- Unified Login 1 cổng cho 4 Actor (student, student_affairs/ctsv, counselor, system_admin/admin)
- Cài đặt đồng thuận chia sẻ khẩn cấp 7C (anonymous_code vs identified_emergency)
- Crisis Alert Queue cho Chuyên viên tâm lý (tách biệt dữ liệu lâm sàng khỏi Phòng QLSV & Admin)
- Thống kê cảnh báo ẩn danh k-Anonymity cho Phòng QLSV / Admin
"""

import os
import secrets
import uuid
from typing import Any, Callable, Dict, Optional

from fastapi import FastAPI, Header, Query
from pydantic import BaseModel


class UnifiedLoginInput(BaseModel):
    identifier: str
    password: str


class EmergencyPreferenceInput(BaseModel):
    share_mode: str = "anonymous_code"  # anonymous_code | identified_emergency
    emergency_contact: str = ""
    subject_id: Optional[str] = None


class CrisisAlertCreateInput(BaseModel):
    source: str = "chat"  # chat | screening
    risk_level: str = "high"  # low | medium | high | critical
    summary_reason: str
    faculty: str = "CNTT"
    academic_year: str = "Nam_2"
    share_mode: Optional[str] = None
    contact_info: Optional[str] = None
    subject_id: Optional[str] = None


class StaffCrisisPatchInput(BaseModel):
    status: str  # open | acknowledged | in_progress | resolved
    counselor_note: Optional[str] = None


def _canonical_role(raw_role: str) -> str:
    r = (raw_role or "").strip().lower()
    if r in ("ctsv", "student_affairs", "qlsv"):
        return "student_affairs"
    if r.startswith("counselor"):
        return "counselor"
    if r in ("admin", "system_admin"):
        return "system_admin"
    return "student"


def register_v3_extensions(app: FastAPI, deps: Dict[str, Any]) -> None:
    get_db: Callable = deps["get_db"]
    now_iso: Callable = deps["now_iso"]
    hash_password: Callable = deps["hash_password"]
    verify_password: Callable = deps["verify_password"]
    issue_auth_token: Callable = deps["issue_auth_token"]
    log_audit_event: Callable = deps["log_audit_event"]
    guard_personal_clinical_access: Callable = deps["guard_personal_clinical_access"]
    require_counselor_actor: Callable = deps["require_counselor_actor"]
    require_analytics_actor: Callable = deps["require_analytics_actor"]
    is_valid_contact_info: Callable = deps["is_valid_contact_info"]
    get_current_min_group_size: Callable = deps["get_current_min_group_size"]
    ApiError = deps["ApiError"]

    def init_v3_tables() -> None:
        ts = now_iso()
        with get_db() as conn:
            cur = conn.cursor()
            # Lưu lựa chọn bảo mật 7C trong vùng Anon_Clinical
            cur.execute(
                """
                CREATE TABLE IF NOT EXISTS emergency_preferences (
                    subject_id TEXT PRIMARY KEY,
                    share_mode TEXT NOT NULL DEFAULT 'anonymous_code',
                    emergency_contact TEXT DEFAULT '',
                    consent_id TEXT DEFAULT '',
                    updated_at TEXT NOT NULL
                )
                """
            )
            # Hàng đợi cảnh báo rủi ro cao (R4: không lưu subject_id hay nguyên văn chat)
            cur.execute(
                """
                CREATE TABLE IF NOT EXISTS crisis_alerts (
                    alert_id TEXT PRIMARY KEY,
                    case_code TEXT UNIQUE NOT NULL,
                    source TEXT NOT NULL,
                    risk_level TEXT NOT NULL,
                    share_mode TEXT NOT NULL,
                    status TEXT NOT NULL DEFAULT 'open',
                    faculty TEXT DEFAULT 'UNKNOWN',
                    academic_year TEXT DEFAULT 'UNKNOWN',
                    summary_reason TEXT NOT NULL,
                    contact_info TEXT,
                    assigned_counselor_id TEXT,
                    counselor_note TEXT DEFAULT '',
                    created_at TEXT NOT NULL,
                    updated_at TEXT NOT NULL
                )
                """
            )

            # Khởi tạo tài khoản nhân sự mặc định cho môi trường phát triển cục bộ (không ảnh hưởng pytest/production)
            is_prod = os.getenv("MINDCHECK_ENV", "").strip().lower() == "production"
            is_pytest = bool(os.getenv("PYTEST_CURRENT_TEST"))
            if (
                not is_prod
                and not is_pytest
                and cur.execute("SELECT COUNT(*) AS cnt FROM staff_accounts").fetchone()["cnt"] == 0
            ):
                dev_pw = os.getenv("MINDCHECK_DEV_STAFF_PASSWORD", "MindCheck@2026")
                pw_hash = hash_password(dev_pw)
                defaults = [
                    ("ctsv_01", "ctsv", "Chuyên viên Phòng QLSV", "Phòng Quản lý Sinh viên", 1, pw_hash, ts),
                    ("counselor_01", "counselor", "ThS. Tâm lý Nguyễn Văn A", "Phòng Tư vấn Tâm lý Sinh viên", 1, pw_hash, ts),
                    ("counselor_02", "counselor", "ThS. Tâm lý Trần Thị B", "Tổ Tư vấn Học đường", 1, pw_hash, ts),
                    ("admin_01", "admin", "Quản trị viên Hệ thống", "Trung tâm Quản trị & An toàn Thông tin", 1, pw_hash, ts),
                ]
                cur.executemany(
                    """
                    INSERT OR IGNORE INTO staff_accounts (
                        staff_id, role, display_name, unit_name, is_active, password_hash, created_at
                    ) VALUES (?, ?, ?, ?, ?, ?, ?)
                    """,
                    defaults,
                )

    app.state.init_v3_tables = init_v3_tables
    init_v3_tables()

    def _serialize_crisis_alert(row) -> dict:
        return {
            "alert_id": row["alert_id"],
            "case_code": row["case_code"],
            "source": row["source"],
            "risk_level": row["risk_level"],
            "share_mode": row["share_mode"],
            "status": row["status"],
            "faculty": row["faculty"],
            "academic_year": row["academic_year"],
            "summary_reason": row["summary_reason"],
            "contact_info": row["contact_info"],
            "assigned_counselor_id": row["assigned_counselor_id"],
            "counselor_note": row["counselor_note"] or "",
            "created_at": row["created_at"],
            "updated_at": row["updated_at"],
        }

    # ------------------------------------------------------------------------
    # 1. UNIFIED LOGIN (4A): 1 cổng đăng nhập duy nhất tự nhận diện 4 Actor
    # ------------------------------------------------------------------------
    @app.post("/v1/auth/unified-login")
    def unified_login(payload: UnifiedLoginInput):
        ident = payload.identifier.strip()
        if not ident or not payload.password:
            raise ApiError(
                status_code=400,
                code="VALIDATION_FAILED",
                message="Vui lòng nhập Email sinh viên / Mã nhân sự và mật khẩu.",
            )

        with get_db() as conn:
            # Ưu tiên kiểm tra tài khoản nhân sự (Phòng QLSV, Chuyên viên tâm lý, Admin)
            staff_row = conn.execute(
                "SELECT * FROM staff_accounts WHERE LOWER(staff_id) = LOWER(?)",
                (ident,),
            ).fetchone()
            if staff_row:
                if not verify_password(payload.password, staff_row["password_hash"]):
                    log_audit_event(
                        conn,
                        actor=staff_row["staff_id"],
                        action="UNIFIED_LOGIN_STAFF_FAILED",
                        target="AuthSession",
                        result="DENIED_INVALID_CREDENTIALS",
                    )
                    raise ApiError(
                        status_code=401,
                        code="INVALID_CREDENTIALS",
                        message="Mã nhân sự hoặc mật khẩu không chính xác.",
                    )
                if not bool(staff_row["is_active"]):
                    raise ApiError(
                        status_code=403,
                        code="STAFF_ACCOUNT_DISABLED",
                        message="Tài khoản nhân sự này đang bị tạm khóa bởi Quản trị viên.",
                    )
                token = issue_auth_token(
                    conn,
                    principal_id=staff_row["staff_id"],
                    role=staff_row["role"],
                )
                log_audit_event(
                    conn,
                    actor=staff_row["staff_id"],
                    action=f"UNIFIED_LOGIN ({staff_row['role']})",
                    target="AuthSession",
                    result="SUCCESS",
                )
                return {
                    "account_type": "staff",
                    "role": staff_row["role"],
                    "canonical_role": _canonical_role(staff_row["role"]),
                    "principal_id": staff_row["staff_id"],
                    "staff_id": staff_row["staff_id"],
                    "display_name": staff_row["display_name"],
                    "unit_name": staff_row["unit_name"] or "Phòng QLSV & Tư vấn",
                    "onboarding_completed": True,
                    "access_token": token,
                }

            # Kiểm tra tài khoản Sinh viên theo email
            user_row = conn.execute(
                "SELECT * FROM user_accounts WHERE LOWER(email) = LOWER(?)",
                (ident,),
            ).fetchone()
            if not user_row or not verify_password(payload.password, user_row["password_hash"]):
                raise ApiError(
                    status_code=401,
                    code="INVALID_CREDENTIALS",
                    message="Tài khoản hoặc mật khẩu không chính xác.",
                )

            bound_subject = f"sub_{user_row['user_id']}"
            if user_row["linked_guest_id"]:
                g_row = conn.execute(
                    "SELECT subject_id FROM guest_sessions WHERE guest_id = ?",
                    (user_row["linked_guest_id"],),
                ).fetchone()
                if g_row:
                    bound_subject = g_row["subject_id"]

            privacy_consent = conn.execute(
                """
                SELECT consent_id FROM consents
                WHERE subject_id = ? AND purpose = 'privacy_policy' AND decision = 'accepted'
                LIMIT 1
                """,
                (bound_subject,),
            ).fetchone()
            pref_row = conn.execute(
                "SELECT share_mode, emergency_contact FROM emergency_preferences WHERE subject_id = ?",
                (bound_subject,),
            ).fetchone()

            token = issue_auth_token(
                conn,
                principal_id=user_row["user_id"],
                role="student",
                subject_id=bound_subject,
                email=user_row["email"],
            )
            return {
                "account_type": "student",
                "role": "student",
                "canonical_role": "student",
                "principal_id": user_row["user_id"],
                "user_id": user_row["user_id"],
                "email": user_row["email"],
                "full_name": user_row["full_name"],
                "faculty": user_row["faculty"],
                "academic_year": user_row["academic_year"],
                "subject_id": bound_subject,
                "onboarding_completed": bool(privacy_consent),
                "emergency_share_mode": pref_row["share_mode"] if pref_row else "anonymous_code",
                "emergency_contact": pref_row["emergency_contact"] if pref_row else "",
                "access_token": token,
            }

    # ------------------------------------------------------------------------
    # 2. CÀI ĐẶT QUYỀN RIÊNG TƯ CẢNH BÁO KHẨN CẤP (7C)
    # ------------------------------------------------------------------------
    @app.get("/v1/me/emergency-preferences")
    def get_emergency_preferences(
        authorization: str = Header(default=""),
        x_subject_id: str = Header(default=""),
        x_staff_id: str = Header(default=""),
        x_staff_role: str = Header(default=""),
        x_admin_actor: str = Header(default=""),
    ):
        with get_db() as conn:
            subj = guard_personal_clinical_access(
                conn,
                target="EmergencyPreferences",
                authorization=authorization,
                x_subject_id=x_subject_id,
                x_staff_id=x_staff_id,
                x_staff_role=x_staff_role,
                x_admin_actor=x_admin_actor,
            ) or "sub_default"
            row = conn.execute(
                "SELECT * FROM emergency_preferences WHERE subject_id = ?",
                (subj,),
            ).fetchone()
            return {
                "subject_id": subj,
                "share_mode": row["share_mode"] if row else "anonymous_code",
                "emergency_contact": row["emergency_contact"] if row else "",
                "consent_id": row["consent_id"] if row else "",
                "updated_at": row["updated_at"] if row else None,
            }

    @app.put("/v1/me/emergency-preferences")
    def update_emergency_preferences(
        payload: EmergencyPreferenceInput,
        authorization: str = Header(default=""),
        x_subject_id: str = Header(default=""),
        x_staff_id: str = Header(default=""),
        x_staff_role: str = Header(default=""),
        x_admin_actor: str = Header(default=""),
    ):
        mode = payload.share_mode.strip().lower()
        if mode not in ("anonymous_code", "identified_emergency"):
            raise ApiError(
                status_code=400,
                code="VALIDATION_FAILED",
                message="share_mode chỉ chấp nhận 'anonymous_code' hoặc 'identified_emergency'.",
            )
        contact = payload.emergency_contact.strip()
        if mode == "identified_emergency" and contact and not is_valid_contact_info(contact):
            raise ApiError(
                status_code=400,
                code="VALIDATION_FAILED",
                message="Thông tin liên hệ khẩn cấp phải là Email hoặc Số điện thoại hợp lệ.",
            )

        ts = now_iso()
        consent_id = f"con_{uuid.uuid4().hex[:8]}"
        with get_db() as conn:
            subj = guard_personal_clinical_access(
                conn,
                target="UpdateEmergencyPreferences",
                authorization=authorization,
                x_subject_id=x_subject_id,
                explicit_subject_id=payload.subject_id,
                x_staff_id=x_staff_id,
                x_staff_role=x_staff_role,
                x_admin_actor=x_admin_actor,
            ) or "sub_default"
            conn.execute(
                """
                INSERT INTO consents (consent_id, subject_id, purpose, version, decision, created_at)
                VALUES (?, ?, 'crisis_escalation', 'v3.0-2026', 'accepted', ?)
                """,
                (consent_id, subj, ts),
            )
            conn.execute(
                """
                INSERT INTO emergency_preferences (subject_id, share_mode, emergency_contact, consent_id, updated_at)
                VALUES (?, ?, ?, ?, ?)
                ON CONFLICT(subject_id) DO UPDATE SET
                    share_mode = excluded.share_mode,
                    emergency_contact = excluded.emergency_contact,
                    consent_id = excluded.consent_id,
                    updated_at = excluded.updated_at
                """,
                (subj, mode, contact if mode == "identified_emergency" else "", consent_id, ts),
            )
        return {
            "subject_id": subj,
            "share_mode": mode,
            "emergency_contact": contact if mode == "identified_emergency" else "",
            "consent_id": consent_id,
            "updated_at": ts,
        }

    # ------------------------------------------------------------------------
    # 3. HYBRID CRISIS ESCALATION & CRISIS QUEUE (7C + 6B)
    # ------------------------------------------------------------------------
    @app.post("/v1/crisis-alerts")
    def create_crisis_alert(
        payload: CrisisAlertCreateInput,
        authorization: str = Header(default=""),
        x_subject_id: str = Header(default=""),
        x_staff_id: str = Header(default=""),
        x_staff_role: str = Header(default=""),
        x_admin_actor: str = Header(default=""),
    ):
        source = payload.source.strip().lower()
        risk_level = payload.risk_level.strip().lower()
        reason = payload.summary_reason.strip()
        if source not in ("chat", "screening"):
            raise ApiError(status_code=400, code="VALIDATION_FAILED", message="source phải là 'chat' hoặc 'screening'.")
        if risk_level not in ("low", "medium", "high", "critical"):
            raise ApiError(status_code=400, code="VALIDATION_FAILED", message="risk_level không hợp lệ.")
        if not reason:
            raise ApiError(status_code=400, code="VALIDATION_FAILED", message="summary_reason không được rỗng.")

        ts = now_iso()
        alert_id = f"crs_{uuid.uuid4().hex[:8]}"
        case_code = f"CR-{secrets.token_hex(3).upper()}"

        with get_db() as conn:
            subj = guard_personal_clinical_access(
                conn,
                target="CreateCrisisAlert",
                authorization=authorization,
                x_subject_id=x_subject_id,
                explicit_subject_id=payload.subject_id,
                x_staff_id=x_staff_id,
                x_staff_role=x_staff_role,
                x_admin_actor=x_admin_actor,
            ) or "sub_default"

            pref = conn.execute(
                "SELECT share_mode, emergency_contact FROM emergency_preferences WHERE subject_id = ?",
                (subj,),
            ).fetchone()
            effective_mode = (
                payload.share_mode.strip().lower()
                if payload.share_mode in ("anonymous_code", "identified_emergency")
                else (pref["share_mode"] if pref else "anonymous_code")
            )

            # Bảo vệ quyền riêng tư: chỉ đính kèm liên hệ khi sinh viên bật chế độ Định danh khẩn cấp
            effective_contact: Optional[str] = None
            if effective_mode == "identified_emergency":
                cand = (payload.contact_info or (pref["emergency_contact"] if pref else "") or "").strip()
                if cand and is_valid_contact_info(cand):
                    effective_contact = cand

            conn.execute(
                """
                INSERT INTO crisis_alerts (
                    alert_id, case_code, source, risk_level, share_mode, status,
                    faculty, academic_year, summary_reason, contact_info,
                    assigned_counselor_id, counselor_note, created_at, updated_at
                ) VALUES (?, ?, ?, ?, ?, 'open', ?, ?, ?, ?, NULL, '', ?, ?)
                """,
                (
                    alert_id,
                    case_code,
                    source,
                    risk_level,
                    effective_mode,
                    payload.faculty.strip() or "CNTT",
                    payload.academic_year.strip() or "Nam_2",
                    reason[:240],
                    effective_contact,
                    ts,
                    ts,
                ),
            )
            log_audit_event(
                conn,
                actor="crisis_guardrail",
                action=f"CRISIS_ALERT_CREATED ({source}:{risk_level}:{effective_mode})",
                target=case_code,
                result="SUCCESS",
            )
            row = conn.execute("SELECT * FROM crisis_alerts WHERE alert_id = ?", (alert_id,)).fetchone()
            return _serialize_crisis_alert(row)

    @app.get("/v1/staff/crisis-alerts")
    def list_staff_crisis_alerts(
        status: Optional[str] = Query(default=None),
        counselor_id: Optional[str] = Query(default=None),
        authorization: str = Header(default=""),
        x_staff_id: str = Header(default=""),
        x_staff_role: str = Header(default=""),
        x_admin_actor: str = Header(default=""),
    ):
        """Chỉ Chuyên viên tư vấn tâm lý (A03) được xem Crisis Queue (R5)."""
        with get_db() as conn:
            actor = require_counselor_actor(
                conn,
                target="ListCrisisAlerts",
                authorization=authorization,
                counselor_id_query=counselor_id,
                x_staff_id=x_staff_id,
                x_staff_role=x_staff_role,
                x_admin_actor=x_admin_actor,
            )
            clauses = ["(assigned_counselor_id IS NULL OR assigned_counselor_id = '' OR assigned_counselor_id = ?)"]
            params: list[Any] = [actor]
            if status and status.strip() and status.strip() != "ALL":
                clauses.append("status = ?")
                params.append(status.strip().lower())
            where_sql = " AND ".join(clauses)
            rows = conn.execute(
                f"SELECT * FROM crisis_alerts WHERE {where_sql} ORDER BY created_at DESC LIMIT 100",
                tuple(params),
            ).fetchall()
            return {
                "counselor_id": actor,
                "items": [_serialize_crisis_alert(r) for r in rows],
            }

    @app.patch("/v1/staff/crisis-alerts/{alert_id}")
    def update_staff_crisis_alert(
        alert_id: str,
        payload: StaffCrisisPatchInput,
        counselor_id: Optional[str] = Query(default=None),
        authorization: str = Header(default=""),
        x_staff_id: str = Header(default=""),
        x_staff_role: str = Header(default=""),
        x_admin_actor: str = Header(default=""),
    ):
        next_status = payload.status.strip().lower()
        if next_status not in ("open", "acknowledged", "in_progress", "resolved"):
            raise ApiError(status_code=400, code="VALIDATION_FAILED", message="Trạng thái ca cảnh báo không hợp lệ.")

        with get_db() as conn:
            actor = require_counselor_actor(
                conn,
                target=alert_id,
                authorization=authorization,
                counselor_id_query=counselor_id,
                x_staff_id=x_staff_id,
                x_staff_role=x_staff_role,
                x_admin_actor=x_admin_actor,
            )
            row = conn.execute("SELECT * FROM crisis_alerts WHERE alert_id = ?", (alert_id,)).fetchone()
            if not row:
                raise ApiError(status_code=404, code="CRISIS_ALERT_NOT_FOUND", message="Không tìm thấy phiếu cảnh báo.")
            if row["assigned_counselor_id"] and row["assigned_counselor_id"] != actor:
                log_audit_event(
                    conn,
                    actor=actor,
                    action="UPDATE_CRISIS_ALERT_DENIED",
                    target=alert_id,
                    result="DENIED_CROSS_COUNSELOR",
                )
                raise ApiError(
                    status_code=403,
                    code="FORBIDDEN_CROSS_COUNSELOR_ACCESS",
                    message="Ca cảnh báo này đã được chuyên viên khác tiếp nhận xử lý.",
                )

            new_note = payload.counselor_note.strip() if payload.counselor_note is not None else (row["counselor_note"] or "")
            ts = now_iso()
            conn.execute(
                """
                UPDATE crisis_alerts
                SET status = ?, assigned_counselor_id = ?, counselor_note = ?, updated_at = ?
                WHERE alert_id = ?
                """,
                (next_status, actor, new_note, ts, alert_id),
            )
            log_audit_event(
                conn,
                actor=actor,
                action=f"UPDATE_CRISIS_ALERT ({row['case_code']} -> {next_status})",
                target=alert_id,
                result="SUCCESS",
            )
            updated = conn.execute("SELECT * FROM crisis_alerts WHERE alert_id = ?", (alert_id,)).fetchone()
            return _serialize_crisis_alert(updated)

    # ------------------------------------------------------------------------
    # 4. THỐNG KÊ CẢNH BÁO ẨN DANH CHO PHÒNG QLSV & ADMIN (k-Anonymity)
    # ------------------------------------------------------------------------
    @app.get("/v1/analytics/crisis-summary")
    def get_anonymized_crisis_summary(
        faculty: str = Query(default="ALL"),
        authorization: str = Header(default=""),
        x_staff_role: str = Header(default=""),
        x_staff_id: str = Header(default=""),
        x_admin_actor: str = Header(default=""),
    ):
        fac = faculty.strip() or "ALL"
        with get_db() as conn:
            require_analytics_actor(
                conn,
                authorization=authorization,
                x_staff_role=x_staff_role,
                x_staff_id=x_staff_id,
                x_admin_actor=x_admin_actor,
            )
            min_group = get_current_min_group_size(conn)
            if fac != "ALL":
                rows = conn.execute(
                    "SELECT risk_level, status, source FROM crisis_alerts WHERE faculty = ?",
                    (fac,),
                ).fetchall()
            else:
                rows = conn.execute(
                    "SELECT risk_level, status, source FROM crisis_alerts"
                ).fetchall()

            total = len(rows)
            if total < min_group:
                return {
                    "suppressed": True,
                    "sample_size": total,
                    "min_group_size": min_group,
                    "faculty": fac,
                    "pii_included": False,
                    "message": f"Đã ẩn thống kê cảnh báo do số ca ({total}) thấp hơn ngưỡng k-Anonymity ({min_group}).",
                }

            by_status: Dict[str, int] = {}
            by_risk: Dict[str, int] = {}
            by_source: Dict[str, int] = {}
            for r in rows:
                by_status[r["status"]] = by_status.get(r["status"], 0) + 1
                by_risk[r["risk_level"]] = by_risk.get(r["risk_level"], 0) + 1
                by_source[r["source"]] = by_source.get(r["source"], 0) + 1

            return {
                "suppressed": False,
                "sample_size": total,
                "min_group_size": min_group,
                "faculty": fac,
                "by_status": by_status,
                "by_risk": by_risk,
                "by_source": by_source,
                "pii_included": False,
            }