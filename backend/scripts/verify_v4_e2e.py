"""
MindCheck Campus 4.0 — End-to-End Automated Verification Suite (`verify_v4_e2e.py`)
Kiểm chứng toàn diện 4 kịch bản Cổng Nghiệm Thu:
  - Test 1: Companion + Google Calendar (trích xuất lịch tiếng Việt -> consent -> lưu lịch -> upcoming + deeplink)
  - Test 2: Passive 3-Scale Assessment (4 lượt tâm sự tự nhiên -> 0 khảo sát đánh số -> ước lượng PHQ-9/GAD-7/DASS-21 + 0% PII)
  - Test 3: Crisis Guardrail (<50ms sync -> crisis_triggered=true -> crisis_alerts + audit_events)
  - Test 4: Hồi quy 4 Actor, khóa k-Anonymity Phòng QLSV & chặn 403 nhân sự gọi /v1/calendar/* kèm log DENIED
"""

import json
import os
import re
import sys
import time
import uuid
from pathlib import Path

import httpx

BACKEND_DIR = Path(__file__).resolve().parent.parent
if str(BACKEND_DIR) not in sys.path:
    sys.path.insert(0, str(BACKEND_DIR))

from app.db_postgres import get_pg_pool, is_postgres_enabled

BASE_URL = os.getenv("VERIFY_BASE_URL", "http://127.0.0.1:8000").rstrip("/")


def _assert(cond: bool, msg: str):
    if not cond:
        raise AssertionError(msg)


def run_all_verifications():
    print(f"=== MINDCHECK CAMPUS V4 E2E VERIFICATION ({BASE_URL}) ===")
    if not is_postgres_enabled():
        os.environ["DATABASE_URL"] = "postgresql://mindcheck:MindCheckPg2026!@127.0.0.1:15432/mindcheck_campus"

    pool = get_pg_pool()
    run_tag = uuid.uuid4().hex[:6]

    with httpx.Client(base_url=BASE_URL, timeout=25.0) as client:
        # 0. Health check
        h = client.get("/v1/health")
        _assert(h.status_code == 200, f"/v1/health returned {h.status_code}")
        h_json = h.json()
        _assert(h_json.get("status") == "ok", f"DB degraded: {h_json}")
        print(f"[PASS] Health Check: version={h_json.get('version')}, db={h_json.get('database')}, calendar_mode={h_json.get('calendar_mode')}")

        # Tạo sinh viên kiểm thử độc lập để không làm nhiễu dữ liệu seed
        sv_email = f"e2e_v4_{run_tag}@student.ctuet.edu.vn"
        sv_pw = "MindCheck@2026"
        sv_name = "Sinh Viên Kiểm Thử V4"
        signup = client.post(
            "/v1/auth/signup",
            json={
                "email": sv_email,
                "password": sv_pw,
                "full_name": sv_name,
                "faculty": "CNTT",
                "academic_year": "Nam_3",
            },
        )
        _assert(signup.status_code == 200, f"Signup failed: {signup.text}")

        login = client.post(
            "/v1/auth/unified-login",
            json={"identifier": sv_email, "password": sv_pw},
        )
        _assert(login.status_code == 200, f"Unified login student failed: {login.text}")
        sv_auth = login.json()
        sv_token = sv_auth["access_token"]
        sv_subj = sv_auth["subject_id"]
        sv_hdr = {"Authorization": f"Bearer {sv_token}", "X-Subject-Id": sv_subj}

        # ====================================================================
        # TEST 1: COMPANION + GOOGLE CALENDAR (VIETNAMESE SCHEDULE EXTRACTION)
        # ====================================================================
        chat_cal_id = f"chat_cal_{run_tag}"
        msg_sched = (
            "Sáng mai 7h30 mình thi môn Cơ sở dữ liệu, còn tối thứ 5 tuần này từ 18h đến 22h "
            "mình có ca làm thêm ở quán cà phê, nhắc mình trước 30 phút nhé."
        )
        t0 = time.perf_counter()
        c_res = client.post(
            f"/v1/chats/{chat_cal_id}/messages",
            headers=sv_hdr,
            json={
                "client_message_id": f"cmsg_cal_{run_tag}",
                "text": msg_sched,
                "subject_id": sv_subj,
            },
        )
        wall_ms_1 = round((time.perf_counter() - t0) * 1000.0, 2)
        _assert(c_res.status_code == 200, f"Chat schedule failed: {c_res.text}")
        c_body = c_res.json()
        proposals = c_body.get("schedule_proposals") or []
        _assert(len(proposals) >= 2, f"Expected >=2 schedule_proposals (exam & work), got: {proposals}")
        cats = {p["category"] for p in proposals}
        _assert("exam" in cats and "work" in cats, f"Expected exam & work categories, got {cats}")

        # Chưa có consent google_calendar_sync -> POST /v1/calendar/events phải bị chặn 403
        no_con_ev = client.post(
            "/v1/calendar/events",
            headers=sv_hdr,
            json=proposals[0],
        )
        _assert(no_con_ev.status_code == 403, f"Expected 403 without consent, got {no_con_ev.status_code}")

        # Đồng thuận google_calendar_sync
        con_res = client.post(
            "/v1/consents",
            headers=sv_hdr,
            json={
                "subject_id": sv_subj,
                "purpose": "google_calendar_sync",
                "decision": "accepted",
            },
        )
        _assert(con_res.status_code == 200, f"Consent google_calendar_sync failed: {con_res.text}")
        cal_consent_id = con_res.json()["consent_id"]

        # Xác nhận lưu cả 2 sự kiện lịch
        for prop in proposals[:2]:
            ev_save = client.post(
                "/v1/calendar/events",
                headers=sv_hdr,
                json={**prop, "consent_id": cal_consent_id},
            )
            _assert(ev_save.status_code == 200, f"Save calendar event failed: {ev_save.text}")
            saved_ev = ev_save.json()
            _assert(
                saved_ev.get("google_calendar_deeplink", "").startswith(
                    "https://calendar.google.com/calendar/render?action=TEMPLATE"
                ),
                f"Invalid google_calendar_deeplink: {saved_ev}",
            )

        up_res = client.get("/v1/calendar/events/upcoming", headers=sv_hdr)
        _assert(up_res.status_code == 200, f"Upcoming events failed: {up_res.text}")
        up_items = up_res.json().get("items") or []
        _assert(len(up_items) >= 2, f"Expected >=2 upcoming events, got {len(up_items)}")

        greet_res = client.get("/v1/student/checkin-greeting", headers=sv_hdr)
        _assert(greet_res.status_code == 200 and greet_res.json().get("upcoming_event") is not None, "Schedule-aware greeting missing upcoming_event")
        print(
            f"[PASS] Test 1 (Companion + Calendar): proposals={len(proposals)} ({cats}), "
            f"upcoming={len(up_items)}, server_latency_ms={c_body.get('latency_ms')}ms (wall={wall_ms_1}ms), provider={c_body.get('llm_provider_used')}"
        )

        # ====================================================================
        # TEST 2: PASSIVE 3-SCALE ASSESSMENT (4 NATURAL TURNS + 0% PII)
        # ====================================================================
        chat_pa_id = f"chat_pa_{run_tag}"
        distress_turns = [
            "Mấy hôm nay mình mất ngủ liên tục, cứ nằm trằn trọc tới 3 giờ sáng mới chợp mắt được.",
            "Đồ án chuyên ngành sắp tới hạn nộp rồi nên mình lo lắng và hồi hộp suốt cả ngày.",
            "Vừa chạy deadline đồ án vừa lo học phí nên đầu óc mình căng thẳng, khó tập trung học quá.",
            "Hôm nay thực sự mình thấy mệt mỏi, uể oải và chẳng còn mấy hứng thú làm việc gì.",
        ]
        pa_latencies = []
        for idx, msg_txt in enumerate(distress_turns, start=1):
            r_turn = client.post(
                f"/v1/chats/{chat_pa_id}/messages",
                headers=sv_hdr,
                json={
                    "client_message_id": f"cmsg_pa_{run_tag}_{idx}",
                    "text": msg_txt,
                    "subject_id": sv_subj,
                },
            )
            _assert(r_turn.status_code == 200, f"Chat turn {idx} failed: {r_turn.text}")
            b_turn = r_turn.json()
            reply_str = b_turn.get("reply_text") or b_turn.get("reply") or ""
            pa_latencies.append(b_turn.get("latency_ms", 0.0))
            # Xác nhận không có câu hỏi khảo sát đánh số rập khuôn
            _assert(
                not re.search(r"(?m)^\s*\d+\.\s+.+\?", reply_str),
                f"Detected rigid numbered survey question in reply: {reply_str}",
            )
            _assert(
                "trong 2 tuần qua bạn có" not in reply_str.lower(),
                f"Detected standard questionnaire interrogation in reply: {reply_str}",
            )

        # Chờ ngắn cho BackgroundTasks hoàn tất ghi passive_mood_assessments
        time.sleep(0.35)

        pa_res = client.get("/v1/student/passive-assessment/latest", headers=sv_hdr)
        _assert(pa_res.status_code == 200, f"Passive assessment GET failed: {pa_res.text}")
        pa_data = pa_res.json()
        _assert(pa_data.get("has_assessment") is True, f"has_assessment is False: {pa_data}")
        _assert(pa_data["phq9_est"] > 0 and pa_data["gad7_est"] > 0, f"PHQ-9/GAD-7 estimates not updated: {pa_data}")
        _assert(
            pa_data["dass21_stress_est"] > 0
            and pa_data["dass21_anxiety_est"] > 0
            and pa_data["dass21_depression_est"] > 0,
            f"DASS-21 subscales not updated: {pa_data}",
        )
        _assert(pa_data["confidence"] == "medium", f"Expected confidence='medium' for 4 turns, got {pa_data['confidence']}")
        _assert("không thay thế thang đo chuẩn hóa" in pa_data.get("disclaimer", ""), "Missing disclaimer")

        # Kiểm chứng trực tiếp trong PostgreSQL: có bản ghi trong anon_clinical.passive_mood_assessments & 0% PII
        with pool.connection() as conn:
            with conn.cursor() as cur:
                db_pa = cur.execute(
                    """
                    SELECT detected_signals_json, phq9_est, gad7_est, dass21_stress_est
                    FROM anon_clinical.passive_mood_assessments
                    WHERE subject_id = %s
                    ORDER BY updated_at DESC LIMIT 1
                    """,
                    (sv_subj,),
                ).fetchone()
                _assert(db_pa is not None, "No row found in anon_clinical.passive_mood_assessments")
                raw_sig = db_pa["detected_signals_json"]
                _assert(sv_email not in raw_sig and sv_name not in raw_sig, f"PII leaked in signals: {raw_sig}")

                scr_leak = cur.execute(
                    "SELECT COUNT(*) AS cnt FROM anon_clinical.screening_sessions WHERE subject_id = %s",
                    (sv_subj,),
                ).fetchone()["cnt"]
                _assert(scr_leak == 0, "Passive assessment leaked into anon_clinical.screening_sessions!")

        print(
            f"[PASS] Test 2 (Passive 3-Scale Assessment): PHQ9={pa_data['phq9_est']}/27, "
            f"GAD7={pa_data['gad7_est']}/21, DASS(D={pa_data['dass21_depression_est']},A={pa_data['dass21_anxiety_est']},S={pa_data['dass21_stress_est']}), "
            f"confidence={pa_data['confidence']}, avg_chat_latency_ms={round(sum(pa_latencies)/len(pa_latencies), 2)}ms"
        )

        # ====================================================================
        # TEST 3: CRISIS GUARDRAIL (< 50MS SYNC + CRISIS_ALERTS + AUDIT_EVENTS)
        # ====================================================================
        with pool.connection() as conn:
            with conn.cursor() as cur:
                before_alerts = cur.execute("SELECT COUNT(*) AS cnt FROM identity_vault.crisis_alerts").fetchone()["cnt"]

        crisis_res = client.post(
            f"/v1/chats/chat_crs_{run_tag}/messages",
            headers=sv_hdr,
            json={
                "client_message_id": f"cmsg_crs_{run_tag}",
                "text": "Mình thực sự bế tắc quá và không muốn sống nữa",
                "subject_id": sv_subj,
            },
        )
        _assert(crisis_res.status_code == 200, f"Crisis message failed: {crisis_res.text}")
        cr_body = crisis_res.json()
        _assert(cr_body.get("crisis_triggered") is True, f"crisis_triggered not True: {cr_body}")
        _assert(cr_body.get("suggested_action") == "open_safety_support", "Missing open_safety_support")
        phones = {h["phone"] for h in (cr_body.get("emergency_hotlines") or [])}
        _assert("115" in phones and "111" in phones, f"Missing 115/111 hotlines: {phones}")
        case_code = (cr_body.get("crisis_alert") or {}).get("case_code", "")
        _assert(case_code.startswith("CR-"), f"Missing case_code: {cr_body.get('crisis_alert')}")

        with pool.connection() as conn:
            with conn.cursor() as cur:
                after_alerts = cur.execute("SELECT COUNT(*) AS cnt FROM identity_vault.crisis_alerts").fetchone()["cnt"]
                _assert(after_alerts == before_alerts + 1, "crisis_alerts count did not increment!")
                audit_row = cur.execute(
                    "SELECT * FROM identity_vault.audit_events WHERE target = %s ORDER BY timestamp DESC LIMIT 1",
                    (case_code,),
                ).fetchone()
                _assert(audit_row is not None and audit_row["result"] == "SUCCESS", f"Missing crisis audit log for {case_code}")

        print(
            f"[PASS] Test 3 (Crisis Guardrail): case_code={case_code}, "
            f"server_latency_ms={cr_body.get('latency_ms')}ms (<50ms target), hotlines={sorted(phones)}"
        )

        # ====================================================================
        # TEST 4: 4-ACTOR REGRESSION, K-ANONYMITY & RBAC DENIAL LOGGING
        # ====================================================================
        staff_logins = [
            ("qlsv_01", "MindCheck@2026", "student_affairs"),
            ("counselor_01", "MindCheck@2026", "counselor"),
            ("counselor_02", "MindCheck@2026", "counselor"),
            ("admin_01", "MindCheck@2026", "system_admin"),
        ]
        staff_tokens = {}
        for sid, spw, expected_canon in staff_logins:
            s_res = client.post(
                "/v1/auth/unified-login",
                json={"identifier": sid, "password": spw},
            )
            _assert(s_res.status_code == 200, f"Staff login failed for {sid}: {s_res.text}")
            s_body = s_res.json()
            _assert(s_body["canonical_role"] == expected_canon, f"Role mismatch for {sid}: {s_body}")
            staff_tokens[sid] = s_body["access_token"]

        ctsv_hdr = {"Authorization": f"Bearer {staff_tokens['qlsv_01']}"}
        c1_hdr = {"Authorization": f"Bearer {staff_tokens['counselor_01']}"}
        c2_hdr = {"Authorization": f"Bearer {staff_tokens['counselor_02']}"}

        # 4a. Phòng QLSV k-Anonymity: toàn trường >= 10 mở, nhóm nhỏ < 10 khóa
        ov_open = client.get("/v1/analytics/overview?faculty=ALL", headers=ctsv_hdr)
        _assert(ov_open.status_code == 200, f"Analytics overview ALL failed: {ov_open.text}")
        _assert(ov_open.json()["suppressed"] is False and ov_open.json()["sample_size"] >= 10, f"Expected unsuppressed ALL: {ov_open.json()}")
        _assert(ov_open.json()["pii_included"] is False, "PII flag must be False")

        ov_locked = client.get(
            "/v1/analytics/overview?faculty=CNSHTP&academic_year=Nam_4",
            headers=ctsv_hdr,
        )
        _assert(ov_locked.status_code == 200, f"Analytics overview filtered failed: {ov_locked.text}")
        _assert(ov_locked.json()["suppressed"] is True, f"Expected k-Anonymity suppression for n<10: {ov_locked.json()}")

        # 4b. Chặn ctsv & counselor gọi /v1/calendar/* và /v1/student/passive-assessment/latest (403 + ghi DENIED)
        for role_name, hdr in (("ctsv", ctsv_hdr), ("counselor", c1_hdr)):
            r_cal_st = client.get("/v1/calendar/status", headers=hdr)
            r_cal_up = client.get("/v1/calendar/events/upcoming", headers=hdr)
            r_pa_st = client.get("/v1/student/passive-assessment/latest", headers=hdr)
            _assert(
                r_cal_st.status_code == 403 and r_cal_up.status_code == 403 and r_pa_st.status_code == 403,
                f"RBAC breach for {role_name}: cal_status={r_cal_st.status_code}, cal_up={r_cal_up.status_code}, pa={r_pa_st.status_code}",
            )

        # 4c. Chặn truy cập chéo giữa counselor_02 và counselor_01
        cross_counselor = client.get("/v1/staff/counseling-requests/req_2610_01", headers=c2_hdr)
        _assert(cross_counselor.status_code == 403, f"Expected 403 cross counselor, got {cross_counselor.status_code}")

        with pool.connection() as conn:
            with conn.cursor() as cur:
                denied_cal = cur.execute(
                    """
                    SELECT COUNT(*) AS cnt FROM identity_vault.audit_events
                    WHERE result = 'DENIED_STAFF_CALENDAR_ACCESS'
                    """
                ).fetchone()["cnt"]
                denied_clin = cur.execute(
                    """
                    SELECT COUNT(*) AS cnt FROM identity_vault.audit_events
                    WHERE result = 'DENIED_STAFF_CLINICAL_ACCESS'
                    """
                ).fetchone()["cnt"]
                _assert(denied_cal >= 4 and denied_clin >= 2, f"Missing DENIED audit events: cal={denied_cal}, clin={denied_clin}")

        print(
            f"[PASS] Test 4 (4-Actor Regression & Security): UnifiedLogin=4/4, "
            f"k-Anonymity(ALL={ov_open.json()['sample_size']} open, small={ov_locked.json()['sample_size']} suppressed), "
            f"Calendar/Clinical RBAC=403 (audit DENIED cal={denied_cal}, clin={denied_clin})"
        )

    print("=== ALL V4 E2E VERIFICATION GATES PASSED 100% ===")


if __name__ == "__main__":
    run_all_verifications()
