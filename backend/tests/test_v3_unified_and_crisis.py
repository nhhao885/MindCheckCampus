import os
import sys
from pathlib import Path

import pytest
from fastapi.testclient import TestClient

BACKEND_DIR = Path(__file__).resolve().parents[1]
if str(BACKEND_DIR) not in sys.path:
    sys.path.insert(0, str(BACKEND_DIR))

from app import main as app_main  # noqa: E402


@pytest.fixture()
def v3_client(tmp_path, monkeypatch):
    db_file = tmp_path / "mindcheck_v3_test.db"
    monkeypatch.setenv("MINDCHECK_DB_PATH", str(db_file))
    monkeypatch.setenv("MINDCHECK_SEED_DEMO", "0")
    monkeypatch.setenv("MINDCHECK_CTSV_PASSWORD", "CtsvPass#2026")
    monkeypatch.setenv("MINDCHECK_COUNSELOR1_PASSWORD", "Counselor1Pass#2026")
    monkeypatch.setenv("MINDCHECK_COUNSELOR2_PASSWORD", "Counselor2Pass#2026")
    monkeypatch.setenv("MINDCHECK_ADMIN_PASSWORD", "AdminPass#2026")

    app_main.init_db()
    app_main.app.state.init_v3_tables()
    return TestClient(app_main.app)


def test_unified_login_all_four_actors(v3_client: TestClient):
    # 1. Đăng ký Sinh viên mới -> đăng nhập qua Unified Login
    s_signup = v3_client.post(
        "/v1/auth/signup",
        json={
            "email": "sv_v3@student.ctuet.edu.vn",
            "password": "StudentPass#2026",
            "full_name": "Sinh viên V3",
            "faculty": "CNTT",
            "academic_year": "Nam_2",
        },
    )
    assert s_signup.status_code == 200

    sv_login = v3_client.post(
        "/v1/auth/unified-login",
        json={"identifier": "sv_v3@student.ctuet.edu.vn", "password": "StudentPass#2026"},
    )
    assert sv_login.status_code == 200
    sv_data = sv_login.json()
    assert sv_data["canonical_role"] == "student"
    assert sv_data["onboarding_completed"] is False
    assert sv_data["access_token"]

    # 2. Đăng nhập 3 Actor Nhà trường qua cùng 1 endpoint
    staff_cases = [
        ("ctsv_01", "CtsvPass#2026", "student_affairs"),
        ("counselor_01", "Counselor1Pass#2026", "counselor"),
        ("admin_01", "AdminPass#2026", "system_admin"),
    ]
    for staff_id, pw, expected_role in staff_cases:
        res = v3_client.post(
            "/v1/auth/unified-login",
            json={"identifier": staff_id, "password": pw},
        )
        assert res.status_code == 200
        body = res.json()
        assert body["account_type"] == "staff"
        assert body["canonical_role"] == expected_role
        assert body["access_token"]


def test_hybrid_crisis_escalation_and_rbac_isolation(v3_client: TestClient):
    # Tạo tài khoản Sinh viên và đăng nhập
    v3_client.post(
        "/v1/auth/signup",
        json={
            "email": "sv_crisis@student.ctuet.edu.vn",
            "password": "StudentPass#2026",
            "faculty": "CNTT",
            "academic_year": "Nam_3",
        },
    )
    sv_tok = v3_client.post(
        "/v1/auth/unified-login",
        json={"identifier": "sv_crisis@student.ctuet.edu.vn", "password": "StudentPass#2026"},
    ).json()["access_token"]
    sv_hdr = {"Authorization": f"Bearer {sv_tok}"}

    # 1. Chế độ Ẩn danh có mã ca -> tuyệt đối không lưu contact_info kể cả khi gửi kèm
    pref_anon = v3_client.put(
        "/v1/me/emergency-preferences",
        headers=sv_hdr,
        json={"share_mode": "anonymous_code", "emergency_contact": "0912345678"},
    )
    assert pref_anon.status_code == 200
    assert pref_anon.json()["emergency_contact"] == ""

    anon_alert = v3_client.post(
        "/v1/crisis-alerts",
        headers=sv_hdr,
        json={
            "source": "chat",
            "risk_level": "critical",
            "summary_reason": "Tín hiệu nguy cơ cao từ Chat AI",
            "faculty": "CNTT",
            "academic_year": "Nam_3",
            "contact_info": "0912345678",
        },
    )
    assert anon_alert.status_code == 200
    assert anon_alert.json()["share_mode"] == "anonymous_code"
    assert anon_alert.json()["contact_info"] is None

    # 2. Chế độ Định danh khẩn cấp -> đính kèm thông tin liên hệ được đồng thuận
    pref_id = v3_client.put(
        "/v1/me/emergency-preferences",
        headers=sv_hdr,
        json={"share_mode": "identified_emergency", "emergency_contact": "0912345678"},
    )
    assert pref_id.status_code == 200

    id_alert = v3_client.post(
        "/v1/crisis-alerts",
        headers=sv_hdr,
        json={
            "source": "screening",
            "risk_level": "high",
            "summary_reason": "PHQ-9 câu 9 >= 1",
            "faculty": "CNTT",
            "academic_year": "Nam_3",
        },
    )
    assert id_alert.status_code == 200
    alert_id = id_alert.json()["alert_id"]
    assert id_alert.json()["contact_info"] == "0912345678"

    # 3. RBAC: Phòng QLSV (ctsv_01) & Admin (admin_01) bị chặn 403 khi xem Crisis Queue
    ctsv_tok = v3_client.post(
        "/v1/auth/unified-login",
        json={"identifier": "ctsv_01", "password": "CtsvPass#2026"},
    ).json()["access_token"]
    admin_tok = v3_client.post(
        "/v1/auth/unified-login",
        json={"identifier": "admin_01", "password": "AdminPass#2026"},
    ).json()["access_token"]

    assert v3_client.get(
        "/v1/staff/crisis-alerts",
        headers={"Authorization": f"Bearer {ctsv_tok}"},
    ).status_code == 403
    assert v3_client.get(
        "/v1/staff/crisis-alerts",
        headers={"Authorization": f"Bearer {admin_tok}"},
    ).status_code == 403

    # Phòng QLSV chỉ xem thống kê ẩn danh k-Anonymity (n = 2 < 10 -> suppressed = True, 0% PII)
    summary_res = v3_client.get(
        "/v1/analytics/crisis-summary",
        headers={"Authorization": f"Bearer {ctsv_tok}"},
    )
    assert summary_res.status_code == 200
    assert summary_res.json()["suppressed"] is True
    assert summary_res.json()["pii_included"] is False

    # 4. Chuyên viên 1 tiếp nhận ca -> Chuyên viên 2 cố cập nhật ca bị chặn 403
    c1_tok = v3_client.post(
        "/v1/auth/unified-login",
        json={"identifier": "counselor_01", "password": "Counselor1Pass#2026"},
    ).json()["access_token"]
    c2_tok = v3_client.post(
        "/v1/auth/unified-login",
        json={"identifier": "counselor_02", "password": "Counselor2Pass#2026"},
    ).json()["access_token"]

    q_res = v3_client.get(
        "/v1/staff/crisis-alerts",
        headers={"Authorization": f"Bearer {c1_tok}"},
    )
    assert q_res.status_code == 200
    assert len(q_res.json()["items"]) == 2

    ack_res = v3_client.patch(
        f"/v1/staff/crisis-alerts/{alert_id}",
        headers={"Authorization": f"Bearer {c1_tok}"},
        json={"status": "acknowledged", "counselor_note": "Đã gọi hỗ trợ sinh viên."},
    )
    assert ack_res.status_code == 200
    assert ack_res.json()["assigned_counselor_id"] == "counselor_01"

    cross_res = v3_client.patch(
        f"/v1/staff/crisis-alerts/{alert_id}",
        headers={"Authorization": f"Bearer {c2_tok}"},
        json={"status": "resolved"},
    )
    assert cross_res.status_code == 403


def test_open_fun_fact_and_casual_chat_never_exposes_dev_fallback(v3_client: TestClient, monkeypatch):
    monkeypatch.delenv("GEMINI_API_KEY", raising=False)
    guest = v3_client.post("/v1/guest-sessions", json={"privacy_accepted": True})
    assert guest.status_code == 200
    tok = guest.json()["session_token"]
    subj = guest.json()["subject_id"]

    res = v3_client.post(
        "/v1/chats/chat_fun_unique_01/messages",
        headers={"Authorization": f"Bearer {tok}", "X-Subject-Id": subj},
        json={
            "client_message_id": "msg_fun_001",
            "text": "Kể một sự thật thú vị giúp mình đỡ chán",
            "subject_id": subj,
            "chat_mode": "auto",
            "ai_nickname": "Rù Rì",
        },
    )
    assert res.status_code == 200
    body = res.json()
    reply = body["reply"]
    assert "chế độ dự phòng cục bộ" not in reply.lower()
    assert "local fastapi" not in reply.lower()
    assert "gemini api key" not in reply.lower()
    assert "sự thật" in reply.lower()
