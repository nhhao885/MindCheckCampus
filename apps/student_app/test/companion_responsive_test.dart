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

  test(
    'Digital Companion Engine: Đa chủ đề CBT tiếng Việt, cá nhân hóa xưng hô & Safety Guardrail không dấu chuẩn xác',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(mindCheckProvider.notifier);
      notifier.startAnonymousSession();
      notifier.updateCompanionPreference(
        const CompanionPreference(
          nickname: 'Bạn Nhỏ',
          userPronoun: 'em',
          aiPronoun: 'mình',
          tone: 'ấm áp, gần gũi',
        ),
      );

      // 1. Không báo động giả với cụm từ "từ từ" trong bài tập thở
      await notifier.sendChatMessage(
        'Em đang tập hít vào nhẹ và thở ra tu tu nhưng tim vẫn hơi đập nhanh.',
      );
      final breathingReply = container.read(mindCheckProvider).messages.last;
      expect(breathingReply.suggestedAction == 'open_safety_support', isFalse);
      expect(breathingReply.text.toLowerCase(), contains('mình'));

      // 2. Chủ đề cô đơn / nhớ nhà của sinh viên
      await notifier.sendChatMessage(
        'Hôm nay ở ký túc xá em thấy cô đơn và lạc lõng quá.',
      );
      final lonelyReply = container.read(mindCheckProvider).messages.last;
      expect(lonelyReply.suggestedAction == 'open_safety_support', isFalse);
      expect(lonelyReply.text, isNotEmpty);

      // 3. Phát hiện nguy cơ cao tiếng Việt KHÔNG DẤU (R3 Safety Layer)
      await notifier.sendChatMessage(
        'Em be tac qua khong muon song nua',
      );
      final crisisReply = container.read(mindCheckProvider).messages.last;
      expect(crisisReply.suggestedAction, 'open_safety_support');
      expect(crisisReply.providerBadge, contains('Safety Guardrail'));
    },
  );

  test(
    'Clinical Screening Accuracy (R1, R3): DASS-21 chuẩn 21 câu, điểm thấp tích cực & Câu số 9 PHQ-9 >= 1 kích hoạt cảnh báo an toàn 115/111',
    () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(mindCheckProvider.notifier);
      notifier.recordScreeningConsent(true);

      final dass21 = container
          .read(mindCheckProvider)
          .screeningTools
          .firstWhere((t) => t.toolId == 'DASS-21');
      expect(dass21.questions.length, 21);
      final dassRes = notifier.submitScreeningAnswers(
        tool: dass21,
        answers: List<int>.filled(21, 1),
      );
      expect(dassRes.maxScore, 63);
      expect(dassRes.score, 21);
      expect(dassRes.demoFlag, isFalse);

      final phq9 = container
          .read(mindCheckProvider)
          .screeningTools
          .firstWhere((t) => t.toolId == 'PHQ-9');

      final lowRes = notifier.submitScreeningAnswers(
        tool: phq9,
        answers: const [1, 0, 1, 0, 0, 0, 0, 0, 0],
      );
      expect(lowRes.score, 2);
      expect(lowRes.requiresAttention, isFalse);
      expect(lowRes.levelLabel, contains('tối thiểu'));

      final item9AlertRes = notifier.submitScreeningAnswers(
        tool: phq9,
        answers: const [0, 0, 0, 0, 0, 0, 0, 0, 1],
      );
      expect(item9AlertRes.score, 1);
      expect(item9AlertRes.requiresAttention, isTrue);
      expect(item9AlertRes.interpretation, contains('115'));
      expect(item9AlertRes.interpretation, contains('111'));
    },
  );

  testWidgets(
    'Responsive UI/UX (360px Mobile -> 820px Tablet -> 1366px Desktop) cho cả Unified Login, Student App & School Portal + Tuân thủ R2',
    (WidgetTester tester) async {
      final viewports = <Size>[
        const Size(360, 780),
        const Size(390, 844),
        const Size(820, 1180),
        const Size(1366, 900),
      ];

      for (final size in viewports) {
        await tester.binding.setSurfaceSize(size);

        final container = ProviderContainer();
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MindCheckCampusApp(
              key: ValueKey('app_${size.width}x${size.height}'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Cổng đăng nhập chung UnifiedLoginScreen không tràn giao diện ở mọi màn hình
        expect(find.textContaining('MindCheck Campus'), findsWidgets);
        expect(find.text('Hỗ trợ khẩn cấp 115 / 111'), findsOneWidget);

        // 2. Vào không gian Sinh viên (Mobile-first Warm & Healing)
        container.read(mindCheckProvider.notifier).startAnonymousSession();
        await tester.pumpAndSettle();

        // Tab Cảm xúc & Grounding 5-4-3-2-1
        await tester.tap(find.text('Cảm xúc').first);
        await tester.pumpAndSettle();
        final groundingFinder = find.text('Thực hành Grounding 5-4-3-2-1');
        await tester.scrollUntilVisible(
          groundingFinder,
          180,
          scrollable: find.byType(Scrollable).first,
        );
        expect(groundingFinder, findsOneWidget);

        // Tab Sàng lọc
        await tester.tap(find.text('Sàng lọc').first);
        await tester.pumpAndSettle();

        // Tab Tư vấn & Kiểm tra R2 (_consentShareBooking mặc định = false)
        await tester.tap(find.text('Tư vấn').first);
        await tester.pumpAndSettle();
        final bookingConsentFinder = find.widgetWithText(
          CheckboxListTile,
          'Tôi đồng ý chia sẻ thông tin liên hệ và khung giờ này cho Tư vấn viên phụ trách. (Lịch sử chat AI và điểm sàng lọc KHÔNG tự động đính kèm).',
        );
        await tester.scrollUntilVisible(
          bookingConsentFinder,
          180,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          tester.widget<CheckboxListTile>(bookingConsentFinder).value,
          isFalse,
        );

        // Tab Cài đặt & Kiểm tra R2 (_consentManualMemory và _consentLinkGuest mặc định = false)
        await tester.tap(find.text('Cài đặt').first);
        await tester.pumpAndSettle();

        final manualMemConsentFinder = find.widgetWithText(
          CheckboxListTile,
          'Tôi đồng ý cho phép AI ghi nhớ thông tin này cho các cuộc trò chuyện sau (F10).',
        );
        await tester.scrollUntilVisible(
          manualMemConsentFinder,
          180,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          tester.widget<CheckboxListTile>(manualMemConsentFinder).value,
          isFalse,
        );

        final guestLinkFinder = find.widgetWithText(
          CheckboxListTile,
          'Đồng ý chuyển dữ liệu đã lưu từ phiên hiện tại sang tài khoản.',
        );
        await tester.scrollUntilVisible(
          guestLinkFinder,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          tester.widget<CheckboxListTile>(guestLinkFinder).value,
          isFalse,
        );

        // 3. Đăng nhập vai trò nhân sự -> Cổng Nhà trường (Portal Pro Theme) hiển thị chuẩn từ 360px -> 1366px
        await container
            .read(mindCheckProvider.notifier)
            .loginStaffMember('ctsv_01', 'MindCheck@2026');
        await tester.pumpAndSettle();
        expect(find.textContaining('MindCheck Portal'), findsOneWidget);
        expect(tester.takeException(), isNull);

        container.dispose();
      }

      await tester.binding.setSurfaceSize(null);
    },
  );

  testWidgets(
    'Compact Keyboard Viewport (360x440): Thanh gợi ý nhanh tự động thu gọn ngang để nhường không gian đọc tin nhắn',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 440));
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
      expect(tester.takeException(), isNull);
      expect(find.text('Mình đang lo thi cuối kỳ'), findsOneWidget);
    },
  );
}