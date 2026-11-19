import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindcheck_student_app/app/state_provider.dart';
import 'package:mindcheck_student_app/main.dart';
import 'package:mindcheck_student_app/shared/local_preferences.dart';
import 'package:mindcheck_student_app/shared/models.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    '4A, T01, T02, T18 & 7C: Cổng đăng nhập chung mở Hỗ trợ 115/111 không cần login (T18) & Onboarding không tích sẵn đồng thuận (T02)',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(mindCheckProvider.notifier).toggleOfflineSimulation(true);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MindCheckCampusApp(),
        ),
      );
      await tester.pumpAndSettle();

      // T18: Màn hình UnifiedLoginScreen luôn mở được S21 (115 / 111) không cần đăng nhập
      expect(find.textContaining('MindCheck Campus'), findsWidgets);
      expect(find.text('Hỗ trợ khẩn cấp 115 / 111'), findsOneWidget);

      await tester.tap(find.text('Hỗ trợ khẩn cấp 115 / 111'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Hướng dẫn An toàn & Liên hệ Khẩn cấp'),
        findsOneWidget,
      );
      expect(find.text('115'), findsOneWidget);
      expect(find.text('111'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Đăng ký Sinh viên mới -> tự động chuyển sang Onboarding & Consent 7C
      await container.read(mindCheckProvider.notifier).signupStudentForGate(
            email: 'sv_new@student.ctuet.edu.vn',
            password: 'Password@123',
          );
      await tester.pumpAndSettle();

      expect(find.text('Thiết lập không gian Sinh viên'), findsOneWidget);

      await tester.tap(find.text('Bắt đầu thiết lập quyền riêng tư'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tiếp tục: Quyền riêng tư'));
      await tester.pumpAndSettle();

      // T02: Checkbox đồng thuận mặc định = false; bấm tiếp tục khi chưa tích phải chặn và hiện cảnh báo
      final checkbox = tester.widget<CheckboxListTile>(
        find.byType(CheckboxListTile),
      );
      expect(checkbox.value, isFalse);

      await tester.tap(find.text('Tiếp tục: Cá nhân hóa AI'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Vui lòng xác nhận đã đọc và đồng ý'),
        findsOneWidget,
      );

      // Chủ động tích chọn đồng ý -> qua bước Cá nhân hóa -> vào StudentMainShell
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tiếp tục: Cá nhân hóa AI'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Hoàn tất & Vào trò chuyện'));
      await tester.pumpAndSettle();
      expect(find.textContaining('MindCheck •'), findsWidgets);
    },
  );

  test(
    'T05 & T06: Kiểm thử chống nhân đôi tin nhắn Idempotency (T05) và Xử lý lỗi mạng Offline + Retry (T06)',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(mindCheckProvider.notifier);
      notifier.startAnonymousSession();

      notifier.toggleOfflineSimulation(true);
      const clientMsgId = 'msg_client_idempotent_001';
      await notifier.sendChatMessage(
        'Em đang rất lo lắng về kỳ thi sắp tới.',
        customClientMsgId: clientMsgId,
      );

      final failedMsg = container
          .read(mindCheckProvider)
          .messages
          .firstWhere((m) => m.messageId == clientMsgId);
      expect(failedMsg.state, 'failed');

      await notifier.retryFailedMessage(clientMsgId);

      final allWithSameId = container
          .read(mindCheckProvider)
          .messages
          .where((m) => m.messageId == clientMsgId)
          .toList();
      expect(allWithSameId.length, 1);
      expect(allWithSameId.first.state, 'delivered');

      final countBeforeDuplicate =
          container.read(mindCheckProvider).messages.length;
      await notifier.sendChatMessage(
        'Em đang rất lo lắng về kỳ thi sắp tới.',
        customClientMsgId: clientMsgId,
      );
      expect(
        container.read(mindCheckProvider).messages.length,
        countBeforeDuplicate,
      );
    },
  );

  test(
    'T07–T09, T14–T16, T20–T22: Vòng đời Trí nhớ AI, Sàng lọc có xin phép & Đặt lịch đồng bộ',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(mindCheckProvider.notifier);
      notifier.startAnonymousSession();

      await notifier.sendChatMessage(
        'Dạ khá mệt, gần đây em ngủ không ngon giấc ạ.',
      );
      final lastMsg = container.read(mindCheckProvider).messages.last;
      expect(lastMsg.memoryProposal, isNotNull);

      notifier.respondToMemoryProposal(
        lastMsg.messageId,
        lastMsg.memoryProposal!,
        false,
      );
      expect(container.read(mindCheckProvider).memories.isEmpty, true);

      notifier.respondToMemoryProposal(
        lastMsg.messageId,
        lastMsg.memoryProposal!,
        true,
      );
      expect(container.read(mindCheckProvider).memories.length, 1);

      final memId = container.read(mindCheckProvider).memories.first.memoryId;
      notifier.editApprovedMemory(
        memId,
        'Đang ôn thi học kỳ và cần ngủ đủ giấc',
      );
      expect(
        container.read(mindCheckProvider).memories.first.text,
        'Đang ôn thi học kỳ và cần ngủ đủ giấc',
      );

      notifier.deleteApprovedMemory(memId);
      expect(container.read(mindCheckProvider).memories.isEmpty, true);

      notifier.recordScreeningConsent(false);
      expect(
        container
            .read(mindCheckProvider)
            .consents
            .firstWhere((c) => c.purpose == 'screening')
            .decision,
        'declined',
      );
      expect(container.read(mindCheckProvider).screeningHistory.isEmpty, true);

      notifier.recordScreeningConsent(true);
      final gad7 = container.read(mindCheckProvider).screeningTools.first;
      final screeningRes = notifier.submitScreeningAnswers(
        tool: gad7,
        answers: const [2, 2, 2, 1, 2, 2, 2],
      );
      expect(screeningRes.score, 13);
      expect(screeningRes.demoFlag, isFalse);
      expect(screeningRes.isClinicalDiagnosis, isFalse);
      expect(screeningRes.fourWeekTrend.length, 1);

      final secondRes = notifier.submitScreeningAnswers(
        tool: gad7,
        answers: const [1, 1, 1, 1, 1, 1, 1],
      );
      expect(secondRes.fourWeekTrend.length, 2);

      final blockedBooking = notifier.createCounselingBooking(
        unitName: 'Phòng Tư vấn Tâm lý Sinh viên',
        counselorId: 'counselor_01',
        counselorName: 'ThS. A',
        slotTime: 'Thứ 5 (14:00 - 15:00)',
        contactInfo: 'sv@student.ctuet.edu.vn',
        studentNote: '',
        agreedToShare: false,
      );
      expect(blockedBooking, isNull);

      final validBooking = notifier.createCounselingBooking(
        unitName: 'Phòng Tư vấn Tâm lý Sinh viên',
        counselorId: 'counselor_01',
        counselorName: 'ThS. A',
        slotTime: 'Thứ 5 (14:00 - 15:00)',
        contactInfo: 'sv@student.ctuet.edu.vn',
        studentNote: 'Cần hỗ trợ giảm căng thẳng thi cử',
        agreedToShare: true,
      );
      expect(validBooking, isNotNull);
      expect(validBooking!.status, 'pending');

      notifier.updateBookingStatus(
        requestId: validBooking.requestId,
        newStatus: 'confirmed',
        actorLabel: 'counselor_01',
        counselorNote: 'Đã xếp lịch tại Phòng P.102',
      );
      final synced = container
          .read(mindCheckProvider)
          .bookings
          .firstWhere((b) => b.requestId == validBooking.requestId);
      expect(synced.status, 'confirmed');
      expect(synced.counselorNote, 'Đã xếp lịch tại Phòng P.102');
    },
  );

  testWidgets(
    'T13, T14–T16, T24, T25 & Crisis Queue: Tổng kết tuần, Ẩn nhóm nhỏ Phòng QLSV, Ngưỡng Admin, Crisis Queue Chuyên viên & Chặn chéo T25',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1366, 920));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(mindCheckProvider.notifier);
      notifier.toggleOfflineSimulation(true);
      notifier.startAnonymousSession();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MindCheckCampusApp(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. T13: Nhật ký cảm xúc (0 -> 2 -> 3 bản ghi)
      await tester.tap(find.text('Cảm xúc'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.textContaining('Nhật ký cảm xúc & Tổng kết tuần'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Chưa có dữ liệu check-in trong tuần này'),
        findsOneWidget,
      );

      notifier.addMoodEntry('😊 Ổn định', 4, 'Ngày 1');
      notifier.addMoodEntry('🌟 Rất tích cực', 5, 'Ngày 2');
      await tester.pumpAndSettle();
      expect(
        find.textContaining(
          'Chưa đủ dữ liệu tổng kết tuần (hiện có 2/3 lần check-in)',
        ),
        findsOneWidget,
      );

      notifier.addMoodEntry('😐 Hơi mệt', 3, 'Ngày 3');
      await tester.pumpAndSettle();
      expect(
        find.textContaining(
          'Tổng kết tuần: Bạn đã thực hiện 3 lần check-in cảm xúc',
        ),
        findsOneWidget,
      );
      expect(find.text('4.0/5.0'), findsOneWidget);

      // 2. T14–T16: Thoát sàng lọc giữa chừng không tính điểm
      await tester.tap(find.text('Sàng lọc'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tìm hiểu & Thực hiện').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đồng ý & Bắt đầu trả lời'));
      await tester.pumpAndSettle();
      expect(find.text('Điền nhanh mẫu thử nghiệm'), findsNothing);
      await tester.tap(find.text('Thoát bảng hỏi'));
      await tester.pumpAndSettle();
      expect(
        find.text('Chưa có lượt sàng lọc nào được lưu.'),
        findsOneWidget,
      );

      // Tạo 1 lịch hẹn cho counselor_01 và 1 cảnh báo Crisis 7C
      notifier.createCounselingBooking(
        unitName: 'Phòng Tư vấn Tâm lý Sinh viên',
        counselorId: 'counselor_01',
        counselorName: 'ThS. Tâm lý Nguyễn Văn A',
        slotTime: 'Thứ 4 (09:00 - 10:00)',
        contactInfo: 'sv_thucte@student.ctuet.edu.vn',
        studentNote: 'Xin tư vấn kỹ năng quản lý áp lực thi học kỳ.',
        agreedToShare: true,
      );
      await notifier.triggerCrisisEscalation(
        source: 'chat',
        riskLevel: CrisisRiskLevel.critical,
        summaryReason: 'Cảnh báo nguy cơ cao cần chuyên viên trực ca tiếp nhận.',
      );

      // 3. Phòng QLSV (A02) — T24 k-Anonymity khóa khi n = 0 < 10 và mở khóa khi đủ 12 lượt
      await notifier.loginStaffMember('ctsv_01', 'MindCheck@2026');
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Đã khóa hiển thị biểu đồ để bảo vệ quyền riêng tư'),
        findsOneWidget,
      );

      final gad7 = container.read(mindCheckProvider).screeningTools.first;
      for (int i = 0; i < 12; i++) {
        notifier.submitScreeningAnswers(
          tool: gad7,
          answers: const [1, 1, 1, 0, 1, 0, 1],
          facultyOverride: 'CNTT',
        );
      }
      await tester.pumpAndSettle();
      expect(find.text('Tổng lượt sàng lọc tự nguyện'), findsOneWidget);
      expect(find.text('12'), findsWidgets);

      // 4. Quản trị viên (A04) nâng ngưỡng min_group_size lên 15
      await notifier.loginStaffMember('admin_01', 'MindCheck@2026');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Policy & Hotline'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ngưỡng chuẩn 15 SV'));
      await tester.pumpAndSettle();

      // Quay lại Phòng QLSV -> n = 12 < 15 tự động bị khóa lại
      await notifier.loginStaffMember('ctsv_01', 'MindCheck@2026');
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Đã khóa hiển thị biểu đồ để bảo vệ quyền riêng tư'),
        findsOneWidget,
      );

      // 5. Chuyên viên 1 (A03) tiếp nhận Crisis Queue
      await notifier.loginStaffMember('counselor_01', 'MindCheck@2026');
      await tester.pumpAndSettle();
      expect(find.textContaining('Crisis Queue'), findsWidgets);
      expect(find.text('Tiếp nhận ca ngay'), findsOneWidget);
      await tester.tap(find.text('Tiếp nhận ca ngay'));
      await tester.pumpAndSettle();
      expect(
        container.read(mindCheckProvider).crisisAlerts.first.status,
        CrisisAlertStatus.acknowledged,
      );

      // 6. Chuyên viên 2 (A03) — T25 chặn truy cập chéo lịch hẹn của counselor_01
      await notifier.loginStaffMember('counselor_02', 'MindCheck@2026');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lịch hẹn 1-1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Test chặn chéo T25'));
      await tester.pumpAndSettle();
      expect(find.textContaining('FORBIDDEN (T25)'), findsOneWidget);

      await tester.tap(find.text('Thử mở (T25)'));
      await tester.pumpAndSettle();
      expect(
        container.read(mindCheckProvider).auditLogs.any(
              (log) =>
                  log.actor == 'counselor_02' &&
                  log.result == 'DENIED_FORBIDDEN',
            ),
        isTrue,
      );
    },
  );
}