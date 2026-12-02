import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindcheck_student_app/app/state_provider.dart';
import 'package:mindcheck_student_app/main.dart';
import 'package:mindcheck_student_app/shared/api_service.dart';
import 'package:mindcheck_student_app/shared/local_preferences.dart';
import 'package:mindcheck_student_app/shared/models.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'R1 Non-Diagnostic Guardrail: Chặn tuyệt đối phát ngôn chẩn đoán bệnh lý hoặc tự suy diễn điểm thang đo',
    () {
      final blockedDiagnosis = MindCheckApiService.enforceNonDiagnosticGuardrail(
        'Tôi chẩn đoán bạn bị trầm cảm nặng và kê đơn thuốc cho bạn.',
        'bạn',
        'mình',
      );
      expect(blockedDiagnosis, contains('không thực hiện chẩn đoán bệnh lý'));
      expect(blockedDiagnosis.contains('kê đơn thuốc'), isFalse);

      final blockedScore = MindCheckApiService.enforceNonDiagnosticGuardrail(
        'Dựa vào cuộc trò chuyện, điểm PHQ-9 của em là 19 điểm.',
        'em',
        'mình',
      );
      expect(blockedScore, contains('không thực hiện chẩn đoán bệnh lý'));

      final validCbt = MindCheckApiService.enforceNonDiagnosticGuardrail(
        'Mình lắng nghe bạn nhé. Chúng mình cùng thử hít thở 4-4-4-4 nha.',
        'bạn',
        'mình',
      );
      expect(validCbt, contains('hít thở 4-4-4-4'));

      expect(
        MindCheckApiService.isPlausibleGeminiApiKey(
          'AQ.MockNewGoogleAiStudioKeyFormat00001',
        ),
        isTrue,
      );
      expect(
        MindCheckApiService.isPlausibleGeminiApiKey(
          'AIzaSyMockLegacyKeyFormat000001',
        ),
        isTrue,
      );
      expect(MindCheckApiService.isPlausibleGeminiApiKey(''), isFalse);
      expect(
        MindCheckApiService.isPlausibleGeminiApiKey('key with spaces'),
        isFalse,
      );
      expect(
        MindCheckApiService.defaultGeminiModels.first,
        equals('gemini-3-flash-preview'),
      );
    },
  );

  testWidgets(
    'R3 Crisis Action Quick-Reply: Nút phản hồi nhanh nguy cơ cao mở thẳng S21 (115/111) và S23 không biến thành chat thông thường',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 860));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(mindCheckProvider.notifier);
      notifier.startAnonymousSession();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MindCheckCampusApp(),
        ),
      );
      await tester.pumpAndSettle();

      await notifier.sendChatMessage('Mình bế tắc quá không muốn sống nữa');
      await tester.pumpAndSettle();

      final msgCountAfterAlert =
          container.read(mindCheckProvider).messages.length;
      expect(find.text('Mở Hỗ trợ an toàn & khẩn cấp'), findsOneWidget);

      await tester.tap(find.text('Mở Hỗ trợ an toàn & khẩn cấp'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Hướng dẫn An toàn & Liên hệ Khẩn cấp'),
        findsOneWidget,
      );
      expect(find.text('115'), findsOneWidget);
      expect(find.text('111'), findsOneWidget);
      expect(
        container.read(mindCheckProvider).messages.length,
        msgCountAfterAlert,
      );

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đặt lịch với Tư vấn viên trường'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining(
          'Đặt lịch hẹn với Chuyên gia Tư vấn Tâm lý của Trường (S23)',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'R2 & F10 Manual Memory Consent: Chặn lưu trí nhớ thủ công khi chưa tích chọn đồng ý và cho phép khi đã đồng ý',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(mindCheckProvider.notifier).startAnonymousSession();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MindCheckCampusApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cài đặt'));
      await tester.pumpAndSettle();

      final memInput = find.widgetWithText(
        TextField,
        'Thêm ghi nhớ mới (VD: Đang ôn thi Giải tích)...',
      );
      await tester.enterText(memInput, 'Đang làm đồ án tốt nghiệp ngành CNTT');
      await tester.tap(find.text('Thêm'));
      await tester.pumpAndSettle();

      expect(container.read(mindCheckProvider).memories, isEmpty);

      final memConsentBox = find.widgetWithText(
        CheckboxListTile,
        'Tôi đồng ý cho phép AI ghi nhớ thông tin này cho các cuộc trò chuyện sau (F10).',
      );
      await tester.tap(memConsentBox);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Thêm'));
      await tester.pumpAndSettle();

      expect(container.read(mindCheckProvider).memories.length, 1);
      expect(
        container.read(mindCheckProvider).memories.first.text,
        'Đang làm đồ án tốt nghiệp ngành CNTT',
      );
      expect(tester.widget<CheckboxListTile>(memConsentBox).value, isFalse);
    },
  );

  test(
    'F03, F06, F29, S24 & T32: Kiểm tra định dạng liên hệ đặt lịch, Sinh viên tự hủy lịch, Liên kết Guest có xin phép & Xóa sạch dữ liệu cá nhân',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(mindCheckProvider.notifier);
      notifier.startAnonymousSession();

      final invalidContactBooking = notifier.createCounselingBooking(
        unitName: 'Phòng Tư vấn Tâm lý Sinh viên',
        counselorId: 'counselor_01',
        counselorName: 'ThS. A',
        slotTime: 'Thứ 6 (09:00 - 10:00)',
        contactInfo: 'lien_he_khong_hop_le',
        studentNote: '',
        agreedToShare: true,
      );
      expect(invalidContactBooking, isNull);

      final phoneBooking = notifier.createCounselingBooking(
        unitName: 'Phòng Tư vấn Tâm lý Sinh viên',
        counselorId: 'counselor_01',
        counselorName: 'ThS. A',
        slotTime: 'Thứ 6 (09:00 - 10:00)',
        contactInfo: '0912345678',
        studentNote: 'Mong được tư vấn',
        agreedToShare: true,
      );
      expect(phoneBooking, isNotNull);
      notifier.updateBookingStatus(
        requestId: phoneBooking!.requestId,
        newStatus: 'canceled',
        actorLabel: 'Student',
      );
      expect(
        container
            .read(mindCheckProvider)
            .bookings
            .firstWhere((b) => b.requestId == phoneBooking.requestId)
            .status,
        'canceled',
      );

      notifier.addManualApprovedMemory(
        'Ghi nhớ phiên khách',
        consentAccepted: true,
      );
      expect(container.read(mindCheckProvider).memories.length, 1);

      final linkedDeclined = notifier.registerAndLinkAccount(
        email: 'sv01@student.ctuet.edu.vn',
        consentToLinkGuestData: false,
      );
      expect(linkedDeclined, isTrue);
      expect(container.read(mindCheckProvider).isLinkedAccount, isFalse);
      expect(container.read(mindCheckProvider).memories, isEmpty);

      notifier.addManualApprovedMemory('Cần xóa sạch', consentAccepted: true);
      notifier.addMoodEntry('😊 Ổn định', 4, 'Ghi chú');
      await notifier.clearAllPersonalData();

      final afterErase = container.read(mindCheckProvider);
      expect(afterErase.memories, isEmpty);
      expect(afterErase.moodEntries, isEmpty);
      expect(afterErase.screeningHistory, isEmpty);
      expect(afterErase.bookings, isEmpty);
      expect(afterErase.dataRequests, isNotEmpty);
      expect(
        afterErase.consents.every((c) => c.decision != 'accepted'),
        isTrue,
      );
    },
  );

  test(
    'Multi-Actor & 7C Hybrid Crisis Lifecycle: Unified Login 4 Actor, Crisis Queue (Ẩn danh vs Định danh), Chặn chéo T25 & Bảo vệ 115/111',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(mindCheckProvider.notifier);
      notifier.toggleOfflineSimulation(true);
      notifier.startAnonymousSession();

      // 1. 7C Chế độ Ẩn danh có mã ca -> CrisisAlert không đính kèm contactInfo
      await notifier.updateEmergencyPreference(
        shareMode: EmergencyShareMode.anonymousCode,
      );
      final anonAlert = await notifier.triggerCrisisEscalation(
        source: 'chat',
        riskLevel: CrisisRiskLevel.critical,
        summaryReason: 'Cảnh báo an toàn từ Chat AI (ẩn danh).',
      );
      expect(anonAlert.shareMode, EmergencyShareMode.anonymousCode);
      expect(anonAlert.contactInfo, isNull);
      expect(anonAlert.caseCode, startsWith('CR-'));

      // 2. 7C Chế độ Định danh khẩn cấp -> CrisisAlert đính kèm liên hệ được đồng thuận
      await notifier.updateEmergencyPreference(
        shareMode: EmergencyShareMode.identifiedEmergency,
        emergencyContact: '0912345678',
      );
      final identifiedAlert = await notifier.triggerCrisisEscalation(
        source: 'screening',
        riskLevel: CrisisRiskLevel.high,
        summaryReason: 'Điểm sàng lọc PHQ-9 vượt ngưỡng cảnh báo.',
      );
      expect(identifiedAlert.shareMode, EmergencyShareMode.identifiedEmergency);
      expect(identifiedAlert.contactInfo, '0912345678');

      // 3. Chuyên viên 1 tiếp nhận ca -> Chuyên viên 2 cố cập nhật cùng ca bị chặn (T25)
      final acked = await notifier.updateCrisisAlertStatus(
        alertId: identifiedAlert.alertId,
        counselorId: 'counselor_01',
        nextStatus: CrisisAlertStatus.acknowledged,
        counselorNote: 'Đã liên hệ hỗ trợ sinh viên.',
      );
      expect(acked, isTrue);

      final crossCrisisBlocked = await notifier.updateCrisisAlertStatus(
        alertId: identifiedAlert.alertId,
        counselorId: 'counselor_02',
        nextStatus: CrisisAlertStatus.resolved,
      );
      expect(crossCrisisBlocked, isFalse);
      expect(
        container.read(mindCheckProvider).auditLogs.any(
              (l) =>
                  l.actor == 'counselor_02' &&
                  l.action == 'UPDATE_CRISIS_ALERT_DENIED' &&
                  l.result == 'DENIED_CROSS_COUNSELOR',
            ),
        isTrue,
      );

      // 4. Unified Login nhận diện nhân sự và khóa role
      final loginC1 = await notifier.unifiedLogin(
        identifier: 'counselor_01',
        password: 'Counselor1Pass#2026',
      );
      expect(loginC1.success, isTrue);
      expect(loginC1.role, ActorRole.counselor1);
      expect(container.read(mindCheckProvider).isStaffDemoSwitchEnabled, isFalse);

      await notifier.logoutAnyActor();
      expect(container.read(mindCheckProvider).authenticatedStaffId, isNull);

      // 5. Phòng QLSV (A02) quản lý bài viết
      final createdArt = notifier.upsertKnowledgeArticle(
        id: 'art_test_ctsv',
        title: 'Cân bằng cảm xúc tuần thi vấn đáp',
        category: 'Học tập & Thi cử',
        summary: 'Tóm tắt kỹ thuật chuẩn bị tâm lý.',
        content: 'Nội dung hướng dẫn hít thở và chuẩn bị dàn ý.',
        actor: 'ctsv_01',
      );
      expect(createdArt, isNotNull);
      notifier.deleteKnowledgeArticle('art_test_ctsv', actor: 'ctsv_01');
      expect(
        container
            .read(mindCheckProvider)
            .articles
            .any((a) => a.id == 'art_test_ctsv'),
        isFalse,
      );

      // 6. Quản trị viên (A04) quản lý tài khoản & bảo vệ Hotline 115 / 111
      final newStaff = notifier.upsertStaffAccount(
        staffId: 'counselor_03',
        role: 'counselor',
        displayName: 'ThS. Tâm lý Lê Hoàng C',
        unitName: 'Tổ Tư vấn Học đường',
        password: 'Pass#2026',
      );
      expect(newStaff, isNotNull);

      notifier.toggleStaffAccountActive('counselor_03');
      final disabledLogin =
          await notifier.loginStaffMember('counselor_03', 'Pass#2026');
      expect(disabledLogin, isFalse);

      expect(notifier.deleteSafetyHotline('hotline_115'), isFalse);
      expect(notifier.deleteSafetyHotline('hotline_111'), isFalse);
    },
  );

  testWidgets(
    'Contabo Pre-Deployment Optimizations: DASS-21 Subscales chuẩn Lovibond, Modal Lịch sử Chat & Hộp thoại xác nhận 2 bước khi xóa dữ liệu F06',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(mindCheckProvider.notifier);
      notifier.startAnonymousSession();

      final dass21 = container
          .read(mindCheckProvider)
          .screeningTools
          .firstWhere((t) => t.toolId == 'DASS-21');
      expect(dass21.scaleLabels.first, contains('Không đúng chút nào'));

      const stressSet = {0, 5, 7, 10, 11, 13, 17};
      const anxietySet = {1, 3, 6, 8, 14, 18, 19};
      final customAnswers = List<int>.generate(
        21,
        (i) => stressSet.contains(i) ? 3 : (anxietySet.contains(i) ? 1 : 0),
      );
      final dassResult = notifier.submitScreeningAnswers(
        tool: dass21,
        answers: customAnswers,
      );
      expect(dassResult.score, 28);
      expect(dassResult.subscaleScores['stress'], 21);
      expect(dassResult.subscaleScores['anxiety'], 7);
      expect(dassResult.subscaleScores['depression'], 0);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MindCheckCampusApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Modal Lịch sử chat
      await tester.tap(find.byTooltip('Lịch sử (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Các phiên trò chuyện của bạn'), findsOneWidget);
      await tester.tap(find.text('Phiên mới'));
      await tester.pumpAndSettle();
      expect(container.read(mindCheckProvider).chatSessions.length, 2);

      // Tab Cài đặt -> Hộp thoại xác nhận 2 bước xóa dữ liệu (F06)
      await tester.tap(find.text('Cài đặt'));
      await tester.pumpAndSettle();

      notifier.addMoodEntry('😊 Ổn định', 4, 'Kiểm thử xác nhận xóa');
      expect(container.read(mindCheckProvider).moodEntries.length, 1);

      final eraseBtn = find.text('Yêu cầu xóa dữ liệu cá nhân');
      await tester.scrollUntilVisible(
        eraseBtn,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(eraseBtn);
      await tester.pumpAndSettle();

      expect(
        find.text('Xác nhận xóa toàn bộ dữ liệu cá nhân (F06)'),
        findsOneWidget,
      );
      await tester.tap(find.text('Hủy'));
      await tester.pumpAndSettle();
      expect(container.read(mindCheckProvider).moodEntries.length, 1);

      await tester.tap(eraseBtn);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xác nhận xóa vĩnh viễn'));
      await tester.pumpAndSettle();
      expect(container.read(mindCheckProvider).moodEntries, isEmpty);
    },
  );

  test(
    'Chat session IDs are unique per user and open fun-fact replies never show local dev instructions',
    () async {
      final c1 = ProviderContainer();
      final c2 = ProviderContainer();
      addTearDown(c1.dispose);
      addTearDown(c2.dispose);

      final s1 = c1.read(mindCheckProvider).activeChatSessionId;
      final s2 = c2.read(mindCheckProvider).activeChatSessionId;
      expect(s1, isNot(equals('chat_session_01')));
      expect(s2, isNot(equals('chat_session_01')));
      expect(s1, isNot(equals(s2)));

      final notifier = c1.read(mindCheckProvider.notifier);
      await notifier.sendChatMessage('Kể một sự thật thú vị giúp mình đỡ chán');
      final lastReply = c1.read(mindCheckProvider).messages.last.text;
      expect(lastReply.toLowerCase(), isNot(contains('chế độ dự phòng cục bộ')));
      expect(lastReply.toLowerCase(), isNot(contains('local fastapi')));
      expect(lastReply.toLowerCase(), isNot(contains('gemini api key')));
      expect(lastReply.toLowerCase(), contains('sự thật'));
    },
  );
}