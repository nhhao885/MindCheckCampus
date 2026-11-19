import 'models.dart';

/// Mức độ chia sẻ khi kích hoạt cảnh báo rủi ro cao (chọn tại Onboarding / Cài đặt)
enum EmergencyShareMode {
  /// Chuyên viên nhận ca qua mã ẩn danh, không thấy tên/liên hệ cá nhân
  anonymousCode,

  /// Cho phép chuyên viên trực ca thấy thông tin liên hệ để chủ động gọi hỗ trợ
  identifiedEmergency,
}

enum CrisisRiskLevel { low, medium, high, critical }

enum CrisisAlertStatus { open, acknowledged, inProgress, resolved }

extension EmergencyShareModeX on EmergencyShareMode {
  String get apiValue => switch (this) {
        EmergencyShareMode.anonymousCode => 'anonymous_code',
        EmergencyShareMode.identifiedEmergency => 'identified_emergency',
      };

  String get displayLabel => switch (this) {
        EmergencyShareMode.anonymousCode => 'Ẩn danh có mã ca',
        EmergencyShareMode.identifiedEmergency => 'Định danh khẩn cấp',
      };

  static EmergencyShareMode fromApi(String? raw) {
    if (raw == 'identified_emergency') {
      return EmergencyShareMode.identifiedEmergency;
    }
    return EmergencyShareMode.anonymousCode;
  }
}

extension CrisisRiskLevelX on CrisisRiskLevel {
  String get apiValue => name;

  String get labelVi => switch (this) {
        CrisisRiskLevel.low => 'Thấp',
        CrisisRiskLevel.medium => 'Trung bình',
        CrisisRiskLevel.high => 'Nguy cơ cao',
        CrisisRiskLevel.critical => 'Khẩn cấp',
      };

  static CrisisRiskLevel fromApi(String? raw) {
    return CrisisRiskLevel.values.firstWhere(
      (e) => e.name == raw?.toLowerCase(),
      orElse: () => CrisisRiskLevel.high,
    );
  }
}

extension CrisisAlertStatusX on CrisisAlertStatus {
  String get apiValue => switch (this) {
        CrisisAlertStatus.open => 'open',
        CrisisAlertStatus.acknowledged => 'acknowledged',
        CrisisAlertStatus.inProgress => 'in_progress',
        CrisisAlertStatus.resolved => 'resolved',
      };

  String get labelVi => switch (this) {
        CrisisAlertStatus.open => 'Chờ tiếp nhận',
        CrisisAlertStatus.acknowledged => 'Đã tiếp nhận',
        CrisisAlertStatus.inProgress => 'Đang hỗ trợ',
        CrisisAlertStatus.resolved => 'Đã ổn định',
      };

  static CrisisAlertStatus fromApi(String? raw) {
    return switch (raw?.toLowerCase()) {
      'acknowledged' => CrisisAlertStatus.acknowledged,
      'in_progress' => CrisisAlertStatus.inProgress,
      'resolved' => CrisisAlertStatus.resolved,
      _ => CrisisAlertStatus.open,
    };
  }
}

/// Ánh xạ chuẩn hóa 4 Actor nghiệp vụ (giữ tương thích với enum ActorRole cũ)
extension ActorRoleMeta on ActorRole {
  bool get isStudent => this == ActorRole.student;
  bool get isStudentAffairs => this == ActorRole.ctsv;
  bool get isCounselor =>
      this == ActorRole.counselor1 || this == ActorRole.counselor2;
  bool get isSystemAdmin => this == ActorRole.admin;
  bool get isPortalStaff => !isStudent;

  String get canonicalRoleKey => switch (this) {
        ActorRole.student => 'student',
        ActorRole.ctsv => 'student_affairs',
        ActorRole.counselor1 || ActorRole.counselor2 => 'counselor',
        ActorRole.admin => 'system_admin',
      };

  String get displayNameVi => switch (this) {
        ActorRole.student => 'Sinh viên',
        ActorRole.ctsv => 'Phòng QLSV',
        ActorRole.counselor1 ||
        ActorRole.counselor2 =>
          'Chuyên viên tư vấn tâm lý',
        ActorRole.admin => 'Quản trị viên hệ thống',
      };

  static ActorRole fromApiRole(String? raw, {String? staffId}) {
    final normalized = (raw ?? '').trim().toLowerCase();
    return switch (normalized) {
      'ctsv' || 'student_affairs' || 'qlsv' => ActorRole.ctsv,
      'counselor' || 'counselor1' || 'counselor_01' =>
        staffId == 'counselor_02' ? ActorRole.counselor2 : ActorRole.counselor1,
      'counselor2' || 'counselor_02' => ActorRole.counselor2,
      'admin' || 'system_admin' => ActorRole.admin,
      _ => ActorRole.student,
    };
  }
}

/// Bản ghi cảnh báo rủi ro cao đẩy vào Crisis Queue của Chuyên viên tâm lý
class CrisisAlertModel {
  final String alertId;
  final String caseCode;
  final String source; // 'chat' | 'screening'
  final CrisisRiskLevel riskLevel;
  final EmergencyShareMode shareMode;
  final CrisisAlertStatus status;
  final String faculty;
  final String academicYear;
  final String summaryReason;
  final String? contactInfo; // Chỉ có giá trị khi shareMode == identifiedEmergency
  final String? assignedCounselorId;
  final String counselorNote;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const CrisisAlertModel({
    required this.alertId,
    required this.caseCode,
    required this.source,
    required this.riskLevel,
    required this.shareMode,
    this.status = CrisisAlertStatus.open,
    this.faculty = 'UNKNOWN',
    this.academicYear = 'UNKNOWN',
    required this.summaryReason,
    this.contactInfo,
    this.assignedCounselorId,
    this.counselorNote = '',
    required this.createdAt,
    this.updatedAt,
  });

  CrisisAlertModel copyWith({
    CrisisAlertStatus? status,
    String? assignedCounselorId,
    String? counselorNote,
    DateTime? updatedAt,
  }) {
    return CrisisAlertModel(
      alertId: alertId,
      caseCode: caseCode,
      source: source,
      riskLevel: riskLevel,
      shareMode: shareMode,
      status: status ?? this.status,
      faculty: faculty,
      academicYear: academicYear,
      summaryReason: summaryReason,
      contactInfo: contactInfo,
      assignedCounselorId: assignedCounselorId ?? this.assignedCounselorId,
      counselorNote: counselorNote ?? this.counselorNote,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'alertId': alertId,
        'caseCode': caseCode,
        'source': source,
        'riskLevel': riskLevel.apiValue,
        'shareMode': shareMode.apiValue,
        'status': status.apiValue,
        'faculty': faculty,
        'academicYear': academicYear,
        'summaryReason': summaryReason,
        'contactInfo': contactInfo,
        'assignedCounselorId': assignedCounselorId,
        'counselorNote': counselorNote,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt?.toIso8601String(),
      };

  factory CrisisAlertModel.fromJson(Map<String, dynamic> json) {
    return CrisisAlertModel(
      alertId: (json['alertId'] ?? json['alert_id'])?.toString() ?? '',
      caseCode: (json['caseCode'] ?? json['case_code'])?.toString() ?? '',
      source: json['source']?.toString() ?? 'chat',
      riskLevel: CrisisRiskLevelX.fromApi(
        (json['riskLevel'] ?? json['risk_level'])?.toString(),
      ),
      shareMode: EmergencyShareModeX.fromApi(
        (json['shareMode'] ?? json['share_mode'])?.toString(),
      ),
      status: CrisisAlertStatusX.fromApi(json['status']?.toString()),
      faculty: json['faculty']?.toString() ?? 'UNKNOWN',
      academicYear:
          (json['academicYear'] ?? json['academic_year'])?.toString() ??
              'UNKNOWN',
      summaryReason:
          (json['summaryReason'] ?? json['summary_reason'])?.toString() ?? '',
      contactInfo:
          (json['contactInfo'] ?? json['contact_info'])?.toString(),
      assignedCounselorId:
          (json['assignedCounselorId'] ?? json['assigned_counselor_id'])
              ?.toString(),
      counselorNote:
          (json['counselorNote'] ?? json['counselor_note'])?.toString() ?? '',
      createdAt: DateTime.tryParse(
            (json['createdAt'] ?? json['created_at'])?.toString() ?? '',
          ) ??
          DateTime.now(),
      updatedAt: DateTime.tryParse(
        (json['updatedAt'] ?? json['updated_at'])?.toString() ?? '',
      ),
    );
  }
}