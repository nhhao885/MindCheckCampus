/// MindCheck Campus v4 — Models cho Lịch trình Google Calendar & Đánh giá Tâm trạng Ngầm 3 Thang đo

class ScheduleProposalModel {
  final String proposalId;
  final String title;
  final String category; // study | exam | work | self_care | other
  final String startTime;
  final String endTime;
  final int reminderMinutes;
  final String notes;
  final String status; // pending | synced | dismissed
  final String? syncedDeeplink;

  const ScheduleProposalModel({
    required this.proposalId,
    required this.title,
    this.category = 'study',
    required this.startTime,
    required this.endTime,
    this.reminderMinutes = 30,
    this.notes = '',
    this.status = 'pending',
    this.syncedDeeplink,
  });

  ScheduleProposalModel copyWith({
    String? title,
    String? category,
    String? startTime,
    String? endTime,
    int? reminderMinutes,
    String? notes,
    String? status,
    String? syncedDeeplink,
  }) {
    return ScheduleProposalModel(
      proposalId: proposalId,
      title: title ?? this.title,
      category: category ?? this.category,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      reminderMinutes: reminderMinutes ?? this.reminderMinutes,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      syncedDeeplink: syncedDeeplink ?? this.syncedDeeplink,
    );
  }

  Map<String, dynamic> toJson() => {
        'proposalId': proposalId,
        'title': title,
        'category': category,
        'startTime': startTime,
        'endTime': endTime,
        'reminderMinutes': reminderMinutes,
        'notes': notes,
        'status': status,
        'syncedDeeplink': syncedDeeplink,
      };

  factory ScheduleProposalModel.fromJson(Map<String, dynamic> json) {
    return ScheduleProposalModel(
      proposalId:
          (json['proposalId'] ?? json['proposal_id'])?.toString() ?? '',
      title: json['title']?.toString() ?? 'Lịch học tập / cá nhân',
      category: json['category']?.toString() ?? 'study',
      startTime: (json['startTime'] ?? json['start_time'])?.toString() ?? '',
      endTime: (json['endTime'] ?? json['end_time'])?.toString() ?? '',
      reminderMinutes:
          ((json['reminderMinutes'] ?? json['reminder_minutes']) as num?)
                  ?.toInt() ??
              30,
      notes: json['notes']?.toString() ?? '',
      status: json['status']?.toString() ?? 'pending',
      syncedDeeplink:
          (json['syncedDeeplink'] ?? json['synced_deeplink'])?.toString(),
    );
  }
}

class StudentScheduleEventModel {
  final String eventId;
  final String proposalId;
  final String title;
  final String category;
  final String startTime;
  final String endTime;
  final int reminderMinutes;
  final String notes;
  final String syncMode; // sandbox | google_oauth
  final String externalEventId;
  final String googleCalendarDeeplink;
  final String status;

  const StudentScheduleEventModel({
    required this.eventId,
    this.proposalId = '',
    required this.title,
    this.category = 'study',
    required this.startTime,
    required this.endTime,
    this.reminderMinutes = 30,
    this.notes = '',
    this.syncMode = 'sandbox',
    this.externalEventId = '',
    this.googleCalendarDeeplink = '',
    this.status = 'scheduled',
  });

  Map<String, dynamic> toJson() => {
        'eventId': eventId,
        'proposalId': proposalId,
        'title': title,
        'category': category,
        'startTime': startTime,
        'endTime': endTime,
        'reminderMinutes': reminderMinutes,
        'notes': notes,
        'syncMode': syncMode,
        'externalEventId': externalEventId,
        'googleCalendarDeeplink': googleCalendarDeeplink,
        'status': status,
      };

  factory StudentScheduleEventModel.fromJson(Map<String, dynamic> json) {
    return StudentScheduleEventModel(
      eventId: (json['eventId'] ?? json['event_id'])?.toString() ?? '',
      proposalId: (json['proposalId'] ?? json['proposal_id'])?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      category: json['category']?.toString() ?? 'study',
      startTime: (json['startTime'] ?? json['start_time'])?.toString() ?? '',
      endTime: (json['endTime'] ?? json['end_time'])?.toString() ?? '',
      reminderMinutes:
          ((json['reminderMinutes'] ?? json['reminder_minutes']) as num?)
                  ?.toInt() ??
              30,
      notes: json['notes']?.toString() ?? '',
      syncMode: (json['syncMode'] ?? json['sync_mode'])?.toString() ?? 'sandbox',
      externalEventId:
          (json['externalEventId'] ?? json['external_event_id'])?.toString() ??
              '',
      googleCalendarDeeplink: (json['googleCalendarDeeplink'] ??
                  json['google_calendar_deeplink'])
              ?.toString() ??
          '',
      status: json['status']?.toString() ?? 'scheduled',
    );
  }
}

class CalendarStatusModel {
  final String calendarMode; // sandbox | google_oauth
  final bool consentGranted;
  final String? consentId;
  final String syncStatus; // connected | sandbox_active | disconnected | ready_to_connect
  final String connectedEmail;
  final bool oauthConfigured;
  final int upcomingEventsCount;

  const CalendarStatusModel({
    this.calendarMode = 'sandbox',
    this.consentGranted = false,
    this.consentId,
    this.syncStatus = 'disconnected',
    this.connectedEmail = '',
    this.oauthConfigured = false,
    this.upcomingEventsCount = 0,
  });

  CalendarStatusModel copyWith({
    String? calendarMode,
    bool? consentGranted,
    String? consentId,
    String? syncStatus,
    String? connectedEmail,
    bool? oauthConfigured,
    int? upcomingEventsCount,
  }) {
    return CalendarStatusModel(
      calendarMode: calendarMode ?? this.calendarMode,
      consentGranted: consentGranted ?? this.consentGranted,
      consentId: consentId ?? this.consentId,
      syncStatus: syncStatus ?? this.syncStatus,
      connectedEmail: connectedEmail ?? this.connectedEmail,
      oauthConfigured: oauthConfigured ?? this.oauthConfigured,
      upcomingEventsCount: upcomingEventsCount ?? this.upcomingEventsCount,
    );
  }

  Map<String, dynamic> toJson() => {
        'calendarMode': calendarMode,
        'consentGranted': consentGranted,
        'consentId': consentId,
        'syncStatus': syncStatus,
        'connectedEmail': connectedEmail,
        'oauthConfigured': oauthConfigured,
        'upcomingEventsCount': upcomingEventsCount,
      };

  factory CalendarStatusModel.fromJson(Map<String, dynamic> json) {
    return CalendarStatusModel(
      calendarMode:
          (json['calendarMode'] ?? json['calendar_mode'])?.toString() ??
              'sandbox',
      consentGranted:
          (json['consentGranted'] ?? json['consent_granted']) as bool? ?? false,
      consentId: (json['consentId'] ?? json['consent_id'])?.toString(),
      syncStatus: (json['syncStatus'] ?? json['sync_status'])?.toString() ??
          'disconnected',
      connectedEmail:
          (json['connectedEmail'] ?? json['connected_email'])?.toString() ?? '',
      oauthConfigured:
          (json['oauthConfigured'] ?? json['oauth_configured']) as bool? ??
              false,
      upcomingEventsCount: ((json['upcomingEventsCount'] ??
                  json['upcoming_events_count']) as num?)
              ?.toInt() ??
          0,
    );
  }
}

class SoftNudgeModel {
  final String type; // self_care_exercise | suggest_standard_screening | suggest_counselor
  final String label;
  final int targetTab;

  const SoftNudgeModel({
    required this.type,
    required this.label,
    required this.targetTab,
  });

  Map<String, dynamic> toJson() => {
        'type': type,
        'label': label,
        'targetTab': targetTab,
      };

  factory SoftNudgeModel.fromJson(Map<String, dynamic> json) {
    return SoftNudgeModel(
      type: json['type']?.toString() ?? 'self_care_exercise',
      label: json['label']?.toString() ?? 'Thử 2 phút hít thở thư giãn',
      targetTab: ((json['targetTab'] ?? json['target_tab']) as num?)?.toInt() ?? 1,
    );
  }
}

class PassiveMoodAssessmentModel {
  final bool hasAssessment;
  final String? assessmentId;
  final int windowDays;
  final int signalTurnsCount;
  final int phq9Est;
  final int phq9Max;
  final String phq9Level;
  final int gad7Est;
  final int gad7Max;
  final String gad7Level;
  final int dass21DepressionEst;
  final String dass21DepressionLevel;
  final int dass21AnxietyEst;
  final String dass21AnxietyLevel;
  final int dass21StressEst;
  final String dass21StressLevel;
  final int dass21SubscaleMax;
  final String confidence; // low | medium | high
  final String recommendedNudge;
  final String disclaimer;
  final DateTime? updatedAt;

  const PassiveMoodAssessmentModel({
    this.hasAssessment = false,
    this.assessmentId,
    this.windowDays = 14,
    this.signalTurnsCount = 0,
    this.phq9Est = 0,
    this.phq9Max = 27,
    this.phq9Level = 'Chưa đủ dữ liệu trò chuyện',
    this.gad7Est = 0,
    this.gad7Max = 21,
    this.gad7Level = 'Chưa đủ dữ liệu trò chuyện',
    this.dass21DepressionEst = 0,
    this.dass21DepressionLevel = 'Bình thường',
    this.dass21AnxietyEst = 0,
    this.dass21AnxietyLevel = 'Bình thường',
    this.dass21StressEst = 0,
    this.dass21StressLevel = 'Bình thường',
    this.dass21SubscaleMax = 21,
    this.confidence = 'low',
    this.recommendedNudge = 'none',
    this.disclaimer =
        'Chỉ số ước lượng tham khảo từ nội dung trò chuyện hằng ngày, không thay thế thang đo chuẩn hóa hay chẩn đoán y khoa.',
    this.updatedAt,
  });

  String get confidenceLabelVi => switch (confidence) {
        'high' => 'Độ tin cậy Cao (≥7 lượt)',
        'medium' => 'Độ tin cậy Trung bình (3–6 lượt)',
        _ => 'Độ tin cậy Thấp (<3 lượt)',
      };

  Map<String, dynamic> toJson() => {
        'hasAssessment': hasAssessment,
        'assessmentId': assessmentId,
        'windowDays': windowDays,
        'signalTurnsCount': signalTurnsCount,
        'phq9Est': phq9Est,
        'phq9Max': phq9Max,
        'phq9Level': phq9Level,
        'gad7Est': gad7Est,
        'gad7Max': gad7Max,
        'gad7Level': gad7Level,
        'dass21DepressionEst': dass21DepressionEst,
        'dass21DepressionLevel': dass21DepressionLevel,
        'dass21AnxietyEst': dass21AnxietyEst,
        'dass21AnxietyLevel': dass21AnxietyLevel,
        'dass21StressEst': dass21StressEst,
        'dass21StressLevel': dass21StressLevel,
        'dass21SubscaleMax': dass21SubscaleMax,
        'confidence': confidence,
        'recommendedNudge': recommendedNudge,
        'disclaimer': disclaimer,
        'updatedAt': updatedAt?.toIso8601String(),
      };

  factory PassiveMoodAssessmentModel.fromJson(Map<String, dynamic> json) {
    return PassiveMoodAssessmentModel(
      hasAssessment:
          (json['hasAssessment'] ?? json['has_assessment']) as bool? ?? false,
      assessmentId:
          (json['assessmentId'] ?? json['assessment_id'])?.toString(),
      windowDays:
          ((json['windowDays'] ?? json['window_days']) as num?)?.toInt() ?? 14,
      signalTurnsCount: ((json['signalTurnsCount'] ??
                  json['signal_turns_count']) as num?)
              ?.toInt() ??
          0,
      phq9Est: ((json['phq9Est'] ?? json['phq9_est']) as num?)?.toInt() ?? 0,
      phq9Max: ((json['phq9Max'] ?? json['phq9_max']) as num?)?.toInt() ?? 27,
      phq9Level:
          (json['phq9Level'] ?? json['phq9_level'])?.toString() ?? 'Mức tối thiểu',
      gad7Est: ((json['gad7Est'] ?? json['gad7_est']) as num?)?.toInt() ?? 0,
      gad7Max: ((json['gad7Max'] ?? json['gad7_max']) as num?)?.toInt() ?? 21,
      gad7Level:
          (json['gad7Level'] ?? json['gad7_level'])?.toString() ?? 'Mức thấp',
      dass21DepressionEst: ((json['dass21DepressionEst'] ??
                  json['dass21_depression_est']) as num?)
              ?.toInt() ??
          0,
      dass21DepressionLevel: (json['dass21DepressionLevel'] ??
                  json['dass21_depression_level'])
              ?.toString() ??
          'Bình thường',
      dass21AnxietyEst: ((json['dass21AnxietyEst'] ??
                  json['dass21_anxiety_est']) as num?)
              ?.toInt() ??
          0,
      dass21AnxietyLevel: (json['dass21AnxietyLevel'] ??
                  json['dass21_anxiety_level'])
              ?.toString() ??
          'Bình thường',
      dass21StressEst:
          ((json['dass21StressEst'] ?? json['dass21_stress_est']) as num?)
                  ?.toInt() ??
              0,
      dass21StressLevel:
          (json['dass21StressLevel'] ?? json['dass21_stress_level'])
                  ?.toString() ??
              'Bình thường',
      dass21SubscaleMax: ((json['dass21SubscaleMax'] ??
                  json['dass21_subscale_max']) as num?)
              ?.toInt() ??
          21,
      confidence: json['confidence']?.toString() ?? 'low',
      recommendedNudge:
          (json['recommendedNudge'] ?? json['recommended_nudge'])?.toString() ??
              'none',
      disclaimer: json['disclaimer']?.toString() ??
          'Chỉ số ước lượng tham khảo từ nội dung trò chuyện hằng ngày, không thay thế thang đo chuẩn hóa hay chẩn đoán y khoa.',
      updatedAt: DateTime.tryParse(
        (json['updatedAt'] ?? json['updated_at'])?.toString() ?? '',
      ),
    );
  }
}

class ScheduleCheckinGreetingModel {
  final String greetingText;
  final String companionNickname;
  final StudentScheduleEventModel? upcomingEvent;
  final List<String> suggestedPrompts;

  const ScheduleCheckinGreetingModel({
    required this.greetingText,
    this.companionNickname = 'MindCheck',
    this.upcomingEvent,
    this.suggestedPrompts = const [],
  });

  factory ScheduleCheckinGreetingModel.fromJson(Map<String, dynamic> json) {
    final rawUpcoming = json['upcomingEvent'] ?? json['upcoming_event'];
    final rawPrompts =
        (json['suggestedPrompts'] ?? json['suggested_prompts']) as List<dynamic>?;
    return ScheduleCheckinGreetingModel(
      greetingText:
          (json['greetingText'] ?? json['greeting_text'])?.toString() ?? '',
      companionNickname:
          (json['companionNickname'] ?? json['companion_nickname'])?.toString() ??
              'MindCheck',
      upcomingEvent: rawUpcoming is Map
          ? StudentScheduleEventModel.fromJson(
              Map<String, dynamic>.from(rawUpcoming),
            )
          : null,
      suggestedPrompts: rawPrompts != null
          ? rawPrompts.map((e) => e.toString()).toList()
          : const [],
    );
  }
}
