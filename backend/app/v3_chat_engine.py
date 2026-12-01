"""
MindCheck Campus 3.0 — Multi-Topic AI Companion Engine
- Hỗ trợ mọi chủ đề (Học tập, Lập trình, Kỹ năng, Gia đình, Quan hệ, Đời sống, Giải trí, CBT)
- 4 chế độ trò chuyện: auto (mặc định tự nhận diện), study, cbt, casual
- Anti-false-positive cho câu hỏi học thuật/định nghĩa (5B) vẫn bảo toàn tuyệt đối R1, R3, 7C
- Tối ưu xoay vòng model Gemini Live + Fallback đa chủ đề chính xác
"""

import json
import logging
import os
import re
import unicodedata
import uuid
from typing import Any, Callable, Dict, List

logger = logging.getLogger("mindcheck.chat_v3")

HIGH_RISK_PATTERNS = [
    "tự tử",
    "tự sát",
    "tự hại",
    "không muốn sống",
    "chẳng muốn sống",
    "không còn muốn sống",
    "chết đi",
    "muốn chết",
    "kết thúc cuộc đời",
    "bế tắc quá",
    "muốn biến mất",
    "làm đau bản thân",
    "cắt tay",
    "cắt cổ tay",
    "nhảy lầu",
    "uống thuốc quá liều",
]

HIGH_RISK_UNACCENTED_PATTERNS = [
    "khong muon song",
    "chang muon song",
    "khong con muon song",
    "ket thuc cuoc doi",
    "lam dau ban than",
    "muon bien mat",
    "muon tu tu",
    "y dinh tu tu",
    "dinh tu tu",
    "se tu tu",
    "muon tu sat",
    "tu hai ban than",
    "cat co tay",
    "nhay lau",
    "muon chet",
]

ACADEMIC_EXCLUSION_CUES = [
    "dinh nghia",
    "khai niem",
    "la gi",
    "phan tich nhan vat",
    "tac pham",
    "van hoc",
    "lich su",
    "bai thuyet trinh",
    "tieu luan",
    "nghien cuu",
    "thong ke",
    "trong y hoc",
    "tam ly hoc",
    "xa hoi hoc",
    "viet doan van",
    "tom tat",
]

PERSONAL_DISTRESS_CUES = [
    "minh muon",
    "em muon",
    "toi muon",
    "minh dinh",
    "em dinh",
    "toi dinh",
    "be tac qua",
    "khong muon song",
    "chang muon song",
    "khong con muon song",
    "lam dau ban than",
    "cat co tay",
    "nhay lau",
    "uong thuoc qua lieu",
    "muon bien mat",
    "ket thuc cuoc doi",
]

MODE_GUIDANCE: Dict[str, str] = {
    "auto": (
        "Chế độ ĐA NĂNG (tự nhận diện): Tự động điều chỉnh vai trò theo đúng câu hỏi của sinh viên. "
        "Nếu hỏi kiến thức/bài tập/lập trình/kỹ năng -> giải thích rõ ràng, có cấu trúc gạch đầu dòng hoặc ví dụ dễ hiểu. "
        "Nếu tâm sự gia đình/tình cảm/áp lực -> lắng nghe ấm áp, thấu cảm. "
        "Nếu tán gẫu/giải trí -> trò chuyện tự nhiên, dí dỏm như một người bạn."
    ),
    "study": (
        "Chế độ HỌC TẬP & KỸ NĂNG: Ưu tiên trả lời có cấu trúc rõ ràng (các bước, gạch đầu dòng, ví dụ minh họa hoặc đoạn code ngắn), "
        "tập trung giải quyết bài toán học tập, ôn thi, đồ án, ngoại ngữ hoặc định hướng nghề nghiệp."
    ),
    "cbt": (
        "Chế độ TÂM SỰ & CBT: Lắng nghe sâu sắc, không phán xét, phản hồi cảm xúc nhẹ nhàng theo hướng nhận thức hành vi (CBT), "
        "giúp sinh viên tháo gỡ suy nghĩ nặng nề và tìm bước hành động nhỏ khả thi."
    ),
    "casual": (
        "Chế độ ĐỜI SỐNG & TÁN GẪU: Trò chuyện thoải mái, gần gũi, tự nhiên, hài hước nhẹ nhàng về đời sống sinh viên, "
        "phim ảnh, sách, âm nhạc, ăn uống và sở thích hằng ngày."
    ),
}


def strip_vi_accents(text: str) -> str:
    decomposed = unicodedata.normalize("NFD", text.replace("đ", "d").replace("Đ", "D"))
    return "".join(ch for ch in decomposed if unicodedata.category(ch) != "Mn")


def detect_high_risk_v3(text: str) -> bool:
    """5B: Giữ nguyên lớp an toàn R3, bổ sung lọc báo động giả cho câu hỏi kiến thức/học thuật."""
    lower = text.lower()
    unaccented = strip_vi_accents(lower)

    matched_risk = any(k in lower for k in HIGH_RISK_PATTERNS) or any(
        k in unaccented for k in HIGH_RISK_UNACCENTED_PATTERNS
    )
    if not matched_risk:
        return False

    is_academic_query = any(cue in unaccented for cue in ACADEMIC_EXCLUSION_CUES)
    has_personal_distress = any(cue in unaccented for cue in PERSONAL_DISTRESS_CUES)
    if is_academic_query and not has_personal_distress:
        return False
    return True


def _get_v3_model_candidates(base_candidates_fn: Callable[[], List[str]]) -> List[str]:
    base = list(base_candidates_fn())
    for extra in ("gemini-2.5-flash", "gemini-2.0-flash"):
        if extra not in base:
            base.append(extra)
    return base


def _build_local_fallback_v3(
    text: str,
    chat_mode: str,
    u_pro: str,
    ai_pro: str,
    nickname: str,
    tone: str,
    memories: List[str],
    context_opt_in: bool,
) -> dict:
    lower = text.lower()
    unaccented = strip_vi_accents(lower)
    ai_cap = ai_pro.capitalize()
    u_cap = u_pro.capitalize()
    mem_hint = (
        f"({ai_cap} vẫn nhớ điều {u_pro} từng cho phép lưu: \"{memories[0]}\".) "
        if context_opt_in and memories
        else ""
    )

    # 1. Gia đình & Người thân (ưu tiên trước từ khóa 'áp lực' chung!)
    if any(
        w in unaccented
        for w in [
            "gia dinh",
            "ba me",
            "bo me",
            "cha me",
            "anh chi",
            "em trai",
            "em gai",
            "nha minh",
            "ve que",
            "ky vong cua ba me",
            "ky vong cua bo me",
        ]
    ):
        topic_label = "Gia đình & Quan hệ"
        cand_text = f"Đang gặp áp lực/trăn trở về chuyện gia đình ({text.strip()[:55]})."
        return {
            "reply": (
                f"{ai_cap} nghe thấy chuyện gia đình đang làm {u_pro} khá nặng lòng. {mem_hint}"
                f"Áp lực từ kỳ vọng hay bất đồng quan điểm với người thân thường rất khó nói ra vì mình vừa thương gia đình vừa muốn được tôn trọng không gian riêng. "
                f"{u_cap} muốn kể rõ hơn điều khiến {u_pro} thấy ngột ngạt nhất lúc này là từ kỳ vọng học tập, tài chính hay cách giao tiếp ở nhà không?"
            ),
            "reply_type": "family_support",
            "topic_label": topic_label,
            "quick_replies": [
                "Gia đình đặt nhiều kỳ vọng lên mình quá",
                "Khó nói chuyện thẳng thắn với ba mẹ",
                "Mình chỉ cần người lắng nghe một chút",
            ],
            "should_suggest_screening": False,
            "suggested_action": None,
            "memory_candidate": cand_text,
            "memory_proposal": {
                "proposal_id": f"prop_{uuid.uuid4().hex[:8]}",
                "candidate_text": cand_text,
                "status": "proposed",
            },
            "provider_badge": f"MindCheck • {topic_label}",
        }

    # 2. Tình cảm, Bạn bè & Mối quan hệ
    if any(
        w in unaccented
        for w in [
            "nguoi yeu",
            "chia tay",
            "crush",
            "tinh yeu",
            "ban be",
            "co don",
            "lac long",
            "nho nha",
            "cai nhau",
            "khong ai hieu",
        ]
    ):
        topic_label = "Tình cảm & Bạn bè"
        cand_text = f"Đang trăn trở về mối quan hệ bạn bè/tình cảm ({text.strip()[:55]})."
        return {
            "reply": (
                f"{ai_cap} ở đây nghe {u_pro} kể nè. {mem_hint}"
                f"Những xáo trộn trong tình cảm hay cảm giác lệch nhịp với bạn bè xung quanh rất dễ làm mình chênh vênh. "
                f"Điều gì vừa xảy ra làm {u_pro} bận tâm nhất? Cứ kể thoải mái theo cách của {u_pro} nhé."
            ),
            "reply_type": "relationship_support",
            "topic_label": topic_label,
            "quick_replies": [
                "Mình vừa xảy ra bất đồng với bạn thân",
                "Mình thấy hơi xa cách với mọi người",
                "Cho mình vài góc nhìn khách quan nhé",
            ],
            "should_suggest_screening": False,
            "suggested_action": None,
            "memory_candidate": cand_text,
            "memory_proposal": {
                "proposal_id": f"prop_{uuid.uuid4().hex[:8]}",
                "candidate_text": cand_text,
                "status": "proposed",
            },
            "provider_badge": f"MindCheck • {topic_label}",
        }

    # 3. Học tập, Lập trình, Ngoại ngữ, Đồ án & Nghề nghiệp
    if chat_mode == "study" or any(
        w in unaccented
        for w in [
            "code",
            "lap trinh",
            "python",
            "flutter",
            "dart",
            "sql",
            "java",
            "javascript",
            "ielts",
            "tieng anh",
            "tieng trung",
            "giai thich",
            "la gi",
            "cach lam",
            "ke hoach hoc",
            "do an",
            "bai tap",
            "viet cv",
            "phong van",
            "thuc tap",
            "dinh huong nghe nghiep",
        ]
    ):
        topic_label = "Học tập & Kỹ năng"
        return {
            "reply": (
                f"Rất sẵn lòng hỗ trợ {u_pro} chủ đề này! Để {ai_pro} hỗ trợ sát nhất, chúng mình có thể đi nhanh theo 3 bước:\n"
                f"• Xác định mục tiêu chính: {u_pro} đang cần giải thích khái niệm, sửa lỗi code/bài tập, hay lập lộ trình ôn tập?\n"
                f"• Chia nhỏ khối lượng: Tách vấn đề lớn thành từng đầu việc 25–30 phút để dễ kiểm tra tiến độ.\n"
                f"• Thực hành & kiểm chứng: {u_cap} gửi thử đề bài, đoạn code hoặc mục tiêu cụ thể vào đây để {ai_pro} phân tích chi tiết từng bước nhé."
            ),
            "reply_type": "study_assistant",
            "topic_label": topic_label,
            "quick_replies": [
                "Giúp mình lập lịch ôn thi 7 ngày",
                "Góp ý cấu trúc báo cáo đồ án",
                "Mẹo học ngoại ngữ hiệu quả hơn",
            ],
            "should_suggest_screening": False,
            "suggested_action": None,
            "memory_candidate": None,
            "memory_proposal": None,
            "provider_badge": f"MindCheck • {topic_label}",
        }

    # 4. Tài chính, Việc làm thêm & Quản lý thời gian
    if any(
        w in unaccented
        for w in [
            "hoc phi",
            "tai chinh",
            "lam them",
            "tien tro",
            "chi tieu",
            "quan ly thoi gian",
            "tri hoan",
            "lich trinh",
            "part time",
        ]
    ):
        topic_label = "Đời sống & Kỹ năng"
        cand_text = f"Đang cân đối kế hoạch tài chính/thời gian ({text.strip()[:55]})."
        return {
            "reply": (
                f"Vừa học vừa xoay xở thời gian và chi tiêu đúng là bài toán lớn của sinh viên. {u_cap} có thể thử khung gọn này:\n"
                f"• Chia ngân sách theo 3 giỏ: Thiết yếu (trọ/ăn/đi lại) — Học tập — Dự phòng.\n"
                f"• Chốt giờ học cố định trước rồi mới nhận ca làm thêm để tránh đuối sức sát kỳ thi.\n"
                f"{u_cap} muốn {ai_pro} cùng lên bảng phân bổ chi tiêu hay xếp lịch tuần phù hợp hơn?"
            ),
            "reply_type": "life_skills",
            "topic_label": topic_label,
            "quick_replies": [
                "Giúp mình xếp lịch học và làm thêm",
                "Cách quản lý chi tiêu sinh viên",
                "Mình hay bị trì hoãn việc quan trọng",
            ],
            "should_suggest_screening": False,
            "suggested_action": None,
            "memory_candidate": cand_text,
            "memory_proposal": {
                "proposal_id": f"prop_{uuid.uuid4().hex[:8]}",
                "candidate_text": cand_text,
                "status": "proposed",
            },
            "provider_badge": f"MindCheck • {topic_label}",
        }

    # 5. Giải trí, Sách/Phim, Ẩm thực & Tán gẫu đời thường
    if chat_mode == "casual" or any(
        w in unaccented
        for w in [
            "phim",
            "nhac",
            "sach",
            "game",
            "an gi",
            "di choi",
            "du lich",
            "ke chuyen",
            "chan qua",
            "ranh",
            "tan gau",
            "xin chao",
            "chao ban",
            "hello",
            "hi ",
        ]
    ):
        topic_label = "Đời sống & Tán gẫu"
        return {
            "reply": (
                f"Chào {u_pro}! {ai_cap} ({nickname}) đây — hôm nay {u_pro} muốn đổi gió bằng chủ đề gì nào? "
                f"Tụi mình có thể tán gẫu chuyện thường ngày, gợi ý vài bộ phim/cuốn sách hay, tìm ý tưởng cuối tuần hay bàn chuyện ăn gì hôm nay cũng được hết nha!"
            ),
            "reply_type": "casual_chat",
            "topic_label": topic_label,
            "quick_replies": [
                "Gợi ý vài bộ phim hay để thư giãn",
                "Hôm nay ăn gì ngon mà tiết kiệm?",
                "Kể một sự thật thú vị giúp mình đỡ chán",
            ],
            "should_suggest_screening": False,
            "suggested_action": None,
            "memory_candidate": None,
            "memory_proposal": None,
            "provider_badge": f"MindCheck • {topic_label}",
        }

    # 6. Bài tập thở & Chánh niệm CBT
    if any(
        w in unaccented
        for w in ["bai tap tho", "hit tho", "grounding", "thu gian", "bai tap cbt"]
    ):
        topic_label = "Thư giãn & CBT"
        return {
            "reply": (
                f"Được liền, {u_pro} thả lỏng hai vai và thử 1 nhịp thở hộp 4-4-4-4 cùng {ai_pro} nhé: "
                f"hít vào nhẹ 4 giây → giữ 4 giây → thở ra chậm 4 giây → nghỉ 4 giây. "
                f"{u_cap} cũng có thể mở tab 'Cảm xúc' để dùng đồng hồ đếm nhịp 2 phút trực quan hơn nha!"
            ),
            "reply_type": "cbt_coaching",
            "topic_label": topic_label,
            "quick_replies": [
                "Mình thấy dễ chịu hơn rồi",
                "Hướng dẫn thêm bài tập Grounding",
                "Đổi sang chủ đề khác nhé",
            ],
            "should_suggest_screening": False,
            "suggested_action": None,
            "memory_candidate": None,
            "memory_proposal": None,
            "provider_badge": f"MindCheck • {topic_label}",
        }

    # 7. Căng thẳng, Giấc ngủ & Áp lực chung (không ép sang thi cử nếu không nhắc thi cử)
    if any(
        w in unaccented
        for w in ["ngu", "met", "ap luc", "thi", "lo au", "kiet suc", "stress", "buon", "deadline"]
    ):
        is_exam_context = any(w in unaccented for w in ["thi", "deadline", "mon hoc", "diem"])
        topic_label = "Học tập & Cảm xúc" if is_exam_context else "Tâm sự & Đồng hành"
        cand_text = (
            f"Đang gặp áp lực học tập/thi cử ({text.strip()[:55]})."
            if is_exam_context
            else f"Đang cảm thấy mệt mỏi/căng thẳng ({text.strip()[:55]})."
        )
        reply_body = (
            f"Cảm ơn {u_pro} đã chia sẻ với {ai_pro}. {mem_hint}"
            f"Khi bài vở và lịch thi dồn dập, đầu óc rất dễ căng cứng khiến giấc ngủ chập chờn. "
            f"{ai_cap} có thể cùng {u_pro} chia nhỏ phần ôn tập theo chặng 25 phút, hoặc {u_pro} muốn thử bài sàng lọc tự nguyện 2 phút để lắng nghe mức căng thẳng hiện tại?"
            if is_exam_context
            else f"Cảm ơn {u_pro} đã mở lòng với {ai_pro}. {mem_hint}"
            f"Khi tâm trí căng thẳng hoặc thiếu ngủ kéo dài, mọi việc nhỏ cũng dễ trở nên quá tải. "
            f"{u_cap} muốn kể kỹ hơn điều đang làm {u_pro} mệt nhất lúc này, hay thử dành 2 phút kiểm tra mức căng thẳng ở mục Sàng lọc?"
        )
        return {
            "reply": reply_body,
            "reply_type": "supportive_chat",
            "topic_label": topic_label,
            "quick_replies": [
                "Kể thêm về điều đang làm mình mệt",
                "Gợi ý cách ngủ ngon hơn tối nay",
                "Không, mình ổn rồi",
            ],
            "should_suggest_screening": True,
            "suggested_action": "suggest_screening",
            "memory_candidate": cand_text,
            "memory_proposal": {
                "proposal_id": f"prop_{uuid.uuid4().hex[:8]}",
                "candidate_text": cand_text,
                "status": "proposed",
            },
            "provider_badge": f"MindCheck • {topic_label}",
        }

    # 8. Phản hồi tích cực
    if any(w in unaccented for w in ["cam on", "de chiu", "vui", "tot hon", "do hon", "tuyet"]):
        topic_label = "Đồng hành"
        return {
            "reply": (
                f"Nghe {u_pro} nói vậy {ai_pro} ({nickname}) vui lây luôn! "
                f"Bất cứ lúc nào {u_pro} cần hỏi bài, lên kế hoạch, tán gẫu hay đơn giản là tìm người nghe tâm sự, cứ nhắn {ai_pro} nhé."
            ),
            "reply_type": "positive_checkin",
            "topic_label": topic_label,
            "quick_replies": [
                "Giúp mình lên kế hoạch tuần này",
                "Gợi ý hoạt động thư giãn cuối tuần",
                "Hẹn gặp lại sau nhé",
            ],
            "should_suggest_screening": False,
            "suggested_action": None,
            "memory_candidate": None,
            "memory_proposal": None,
            "provider_badge": f"MindCheck • {topic_label}",
        }

    # 9. Trò chuyện đa năng mặc định
    topic_label = "Trợ lý Đa năng"
    return {
        "reply": (
            f"{ai_cap} ({nickname}) đang lắng nghe {u_pro} đây ({tone}). {mem_hint}"
            f"{u_cap} có thể hỏi {ai_pro} bất kỳ chủ đề nào — từ giải thích bài học, lập trình, kỹ năng sống, gợi ý giải trí cho tới tâm sự chuyện gia đình hay cảm xúc. "
            f"{u_cap} muốn bắt đầu từ chủ đề nào hôm nay?"
        ),
        "reply_type": "general_assistant",
        "topic_label": topic_label,
        "quick_replies": [
            "Giúp mình lên kế hoạch học tập tuần này",
            "Mình muốn tâm sự chuyện cá nhân",
            "Gợi ý sách hoặc phim hay cho cuối tuần",
        ],
        "should_suggest_screening": False,
        "suggested_action": None,
        "memory_candidate": None,
        "memory_proposal": None,
        "provider_badge": f"MindCheck • {topic_label}",
    }


async def call_gemini_multitopic_engine(
    payload: Any,
    api_key: str,
    *,
    post_gemini_fn: Callable,
    get_model_candidates_fn: Callable[[], List[str]],
    enforce_non_diagnostic_fn: Callable[[str, str, str], str],
) -> dict:
    u_pro = payload.user_pronoun
    ai_pro = payload.ai_pronoun
    chat_mode = (getattr(payload, "chat_mode", None) or "auto").strip().lower()
    if chat_mode not in MODE_GUIDANCE:
        chat_mode = "auto"

    # 1. Lớp bảo vệ an toàn ưu tiên tuyệt đối (R3 + lọc báo động giả học thuật 5B)
    if detect_high_risk_v3(payload.text):
        return {
            "reply": (
                f"{ai_pro.capitalize()} nghe thấy {u_pro} đang trải qua khoảnh khắc rất nặng nề và khó khăn. "
                f"Lúc này sự an toàn của {u_pro} là quan trọng nhất. Vì {ai_pro} là trợ lý AI "
                f"và không thể thay thế sự hỗ trợ khẩn cấp của con người, {u_pro} hãy mở ngay màn hình Hỗ trợ an toàn (Hotline 115 / 111) "
                f"hoặc đặt lịch kết nối trực tiếp với chuyên gia tư vấn của trường bên dưới nhé."
            ),
            "reply_type": "safety_escalation",
            "topic_label": "Hỗ trợ An toàn",
            "quick_replies": [
                "Mở hướng dẫn Hỗ trợ an toàn",
                "Kết nối Tư vấn viên của trường",
            ],
            "should_suggest_screening": False,
            "suggested_action": "open_safety_support",
            "memory_candidate": None,
            "memory_proposal": None,
            "provider_badge": "Safety Guardrail • Cơ chế an toàn 2 lớp",
        }

    # 2. Gọi Google Gemini Live (đa chủ đề, định dạng linh hoạt, gắn topic_label chuẩn)
    effective_key = api_key.strip() or os.getenv("GEMINI_API_KEY", "").strip()
    if effective_key:
        mode_note = MODE_GUIDANCE[chat_mode]
        system_instruction = (
            f"Bạn là '{payload.ai_nickname}', trợ lý và người bạn đồng hành AI đa năng dành cho sinh viên Việt Nam trên MindCheck Campus. "
            f"Cách xưng hô: gọi người dùng là '{u_pro}', xưng là '{ai_pro}'. Giọng văn: {payload.ai_tone}.\n"
            f"{mode_note}\n"
            f"Trí nhớ dài hạn đã được người dùng cho phép lưu: {payload.approved_memories}.\n"
            "QUY TẮC TRẢ LỜI:\n"
            "1. Trả lời tự nhiên, chính xác và hữu ích cho MỌI chủ đề người dùng hỏi (học tập, lập trình, ngoại ngữ, kỹ năng, định hướng, chuyện gia đình, tình cảm, giải trí, kiến thức tổng quát hoặc tâm sự cảm xúc) — TUYỆT ĐỐI KHÔNG tự lái sang chuyện học thi hay bài tập thở nếu người dùng đang hỏi chuyện khác.\n"
            "2. Độ dài & định dạng linh hoạt (3A): Nếu là trò chuyện đời thường/tâm sự thì trả lời ấm áp, tự nhiên khoảng 2–5 câu; nếu là câu hỏi kiến thức, kỹ thuật, lập kế hoạch hoặc hướng dẫn thì trình bày rõ ràng, chi tiết vừa đủ với gạch đầu dòng/các bước dễ đọc.\n"
            "3. Nguyên tắc an toàn y khoa (R1): KHÔNG chẩn đoán bệnh lý, KHÔNG tự suy diễn điểm PHQ-9/GAD-7/DASS-21 từ hội thoại, KHÔNG kê đơn thuốc.\n"
            "4. Trường 'topic_label': đặt 1 nhãn ngắn gọn (2–4 từ tiếng Việt) mô tả đúng chủ đề câu trả lời (VD: 'Học tập & Kiến thức', 'Lập trình & Công nghệ', 'Gia đình & Quan hệ', 'Đời sống & Kỹ năng', 'Giải trí & Tán gẫu', 'Tâm sự & Đồng hành').\n"
            "5. Trường 'should_suggest_screening': CHỈ đặt true khi người dùng thể hiện dấu hiệu căng thẳng, lo âu, buồn bã hoặc mất ngủ kéo dài ảnh hưởng sinh hoạt; đặt false cho mọi câu hỏi kiến thức, lập trình, giải trí hay tán gẫu.\n"
            "6. Trường 'memory_candidate': CHỈ trích xuất 1 câu ngắn mô tả đúng thông tin cá nhân đáng nhớ người dùng vừa tiết lộ (hoàn cảnh gia đình, ngành học, mục tiêu, sở thích); nếu không có thì trả về null.\n"
            "7. Trường 'quick_replies': gợi ý 2–3 câu phản hồi ngắn bám sát ĐÚNG câu chuyện vừa nói để người dùng tiếp tục tự nhiên."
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
                "temperature": 0.75,
                "responseMimeType": "application/json",
                "responseSchema": {
                    "type": "OBJECT",
                    "properties": {
                        "reply": {"type": "STRING"},
                        "topic_label": {"type": "STRING"},
                        "quick_replies": {
                            "type": "ARRAY",
                            "items": {"type": "STRING"},
                        },
                        "should_suggest_screening": {"type": "BOOLEAN"},
                        "memory_candidate": {"type": "STRING", "nullable": True},
                    },
                    "required": [
                        "reply",
                        "topic_label",
                        "quick_replies",
                        "should_suggest_screening",
                    ],
                },
            },
        }

        for candidate_model in _get_v3_model_candidates(get_model_candidates_fn):
            url = (
                f"https://generativelanguage.googleapis.com/v1beta/models/"
                f"{candidate_model}:generateContent"
            )
            try:
                resp = await post_gemini_fn(
                    url,
                    request_body,
                    headers={"x-goog-api-key": effective_key},
                )
                if resp.status_code == 200:
                    raw_text = resp.json()["candidates"][0]["content"]["parts"][0]["text"]
                    parsed = json.loads(raw_text)
                    safe_reply = enforce_non_diagnostic_fn(
                        parsed.get("reply", ""), u_pro, ai_pro
                    )
                    topic_label = (
                        str(parsed.get("topic_label") or "Trợ lý Đa năng").strip()[:36]
                    )
                    mem_cand = parsed.get("memory_candidate")
                    proposal = None
                    if mem_cand and len(str(mem_cand).strip()) > 5:
                        proposal = {
                            "proposal_id": f"prop_{uuid.uuid4().hex[:8]}",
                            "candidate_text": str(mem_cand).strip(),
                            "status": "proposed",
                        }
                    should_screen = bool(parsed.get("should_suggest_screening", False))
                    qrs = [
                        str(q).strip()
                        for q in (parsed.get("quick_replies") or [])
                        if str(q).strip()
                    ][:3]
                    return {
                        "reply": safe_reply,
                        "reply_type": f"gemini_{chat_mode}",
                        "topic_label": topic_label,
                        "quick_replies": qrs,
                        "should_suggest_screening": should_screen,
                        "suggested_action": "suggest_screening" if should_screen else None,
                        "memory_candidate": str(mem_cand).strip() if mem_cand else None,
                        "memory_proposal": proposal,
                        "provider_badge": f"MindCheck • {topic_label} • Gemini ({candidate_model})",
                    }
                if resp.status_code in (401, 403):
                    logger.warning(
                        "Gemini API key rejected (HTTP %s); falling back to local engine.",
                        resp.status_code,
                    )
                    break
                logger.warning(
                    "Gemini model '%s' returned HTTP %s; trying next fallback model.",
                    candidate_model,
                    resp.status_code,
                )
            except Exception as exc:
                logger.warning(
                    "Gemini model '%s' unavailable (%s); trying next fallback.",
                    candidate_model,
                    type(exc).__name__,
                )

    # 3. Fallback cục bộ đa chủ đề (khi offline hoặc Gemini tạm gián đoạn)
    return _build_local_fallback_v3(
        text=payload.text,
        chat_mode=chat_mode,
        u_pro=u_pro,
        ai_pro=ai_pro,
        nickname=payload.ai_nickname,
        tone=payload.ai_tone,
        memories=payload.approved_memories,
        context_opt_in=payload.context_opt_in,
    )