import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import '../core/config/api_config.dart';
import 'models.dart';

part 'api_v3_extension.dart';
part 'api_v4_extension.dart';

class ServerHealthStatus {
  final bool reachable;
  final int latencyMs;
  final String databaseStatus;
  final bool geminiConfiguredOnServer;
  final String geminiModel;
  final String message;

  const ServerHealthStatus({
    required this.reachable,
    required this.latencyMs,
    this.databaseStatus = 'unknown',
    this.geminiConfiguredOnServer = false,
    this.geminiModel = 'gemini-3-flash-preview',
    required this.message,
  });
}

class MindCheckApiService {
  late Dio _dio;
  String _currentBaseUrl = MindCheckApiConfig.defaultApiV1Url;

  MindCheckApiService() {
    _initDio(_currentBaseUrl);
  }

  bool get _isUnderWidgetTestFakeAsync {
    try {
      final bindingName = WidgetsBinding.instance.runtimeType.toString();
      return bindingName.contains('TestWidgetsFlutterBinding');
    } catch (_) {
      return false;
    }
  }

  bool _shouldSkipRemote(BackendEnvironment env) =>
      env == BackendEnvironment.offlineSimulated || _isUnderWidgetTestFakeAsync;

  void _initDio(String baseUrl) {
    final normalized = MindCheckApiConfig.normalizeToV1(baseUrl);
    _currentBaseUrl = normalized;
    _dio = Dio(
      BaseOptions(
        baseUrl: _currentBaseUrl,
        connectTimeout: const Duration(milliseconds: 20000),
        receiveTimeout: const Duration(milliseconds: 30000),
        headers: {
          'Content-Type': 'application/json',
          'X-Client-Platform': 'Flutter-MindCheck-4.0',
        },
      ),
    );
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (_isUnderWidgetTestFakeAsync) {
            handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.connectionError,
              ),
            );
            return;
          }
          handler.next(options);
        },
      ),
    );
  }

  void updateEndpoint(String newBaseUrl) {
    _initDio(newBaseUrl);
  }

  void _syncBaseUrl(BackendEnvironment env, String customContaboUrl) {
    final target = env == BackendEnvironment.contaboSingapore
        ? (customContaboUrl.trim().isEmpty
            ? MindCheckApiConfig.defaultApiV1Url
            : MindCheckApiConfig.normalizeToV1(customContaboUrl))
        : MindCheckApiConfig.localApiV1Url;
    if (target.isNotEmpty && target != _currentBaseUrl) {
      updateEndpoint(target);
    }
  }

  static final RegExp _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _phoneRe = RegExp(r'^\+?[0-9][0-9\s\-\.]{7,16}$');

  static bool isValidContactInfo(String raw) {
    final cleaned = raw.trim();
    if (cleaned.isEmpty || cleaned.length > 160) return false;
    return _emailRe.hasMatch(cleaned) || _phoneRe.hasMatch(cleaned);
  }

  static bool isValidEmail(String raw) {
    final cleaned = raw.trim();
    return cleaned.isNotEmpty && _emailRe.hasMatch(cleaned);
  }

  /// Hỗ trợ cả định dạng khóa Google AI Studio mới (AQ....) và định dạng cũ (AIza...)
  static bool isPlausibleGeminiApiKey(String raw) {
    final cleaned = raw.trim();
    if (cleaned.isEmpty || cleaned.contains(RegExp(r'\s'))) return false;
    return cleaned.startsWith('AQ.') ||
        cleaned.startsWith('AIza') ||
        cleaned.length >= 24;
  }

  static const List<String> defaultGeminiModels = [
    'gemini-3-flash-preview',
    'gemini-3.5-flash-lite',
    'gemini-flash-lite-latest',
    'gemini-3.1-flash-lite',
    'gemini-flash-latest',
  ];

  static const List<String> _funFactsVi = [
    'Bạch tuộc có tới 3 trái tim và 9 bộ não (1 não chính và 8 cụm thần kinh ở từng xúc tu), lại còn có máu màu xanh dương nữa đó!',
    'Mật ong tự nhiên gần như không bao giờ bị hỏng — các nhà khảo cổ từng tìm thấy hũ mật ong hơn 3.000 năm tuổi ở Ai Cập mà vẫn còn ăn được luôn!',
    'Trên sao Kim, một ngày tự quay quanh trục (khoảng 243 ngày Trái Đất) còn dài hơn cả một năm quay quanh Mặt Trời (khoảng 225 ngày) đó!',
    'Rái cá biển thường nắm tay nhau khi ngủ trôi trên mặt nước để không bị sóng đánh lạc mất bạn mình — dễ thương cực kỳ luôn ha!',
    'Mèo nhà có thể tạo ra hơn 100 âm thanh khác nhau, và tiếng kêu "rù rì" ở tần số 25–50 Hz được nghiên cứu là giúp con người dịu nhịp tim và thư giãn hơn đó!',
    'Chuối thực ra thuộc nhóm quả mọng (berry) theo thực vật học, trong khi dâu tây lại không phải — nghe hơi bất ngờ nhưng hoàn toàn có thật nha!',
  ];

  static const List<String> _highRiskWords = [
    'tự tử',
    'tự sát',
    'tự hại',
    'không muốn sống',
    'chẳng muốn sống',
    'không còn muốn sống',
    'chết đi',
    'muốn chết',
    'kết thúc cuộc đời',
    'bế tắc quá',
    'muốn biến mất',
    'làm đau bản thân',
    'cắt tay',
    'cắt cổ tay',
    'nhảy lầu',
    'uống thuốc quá liều',
  ];

  static const List<String> _highRiskUnaccented = [
    'khong muon song',
    'chang muon song',
    'khong con muon song',
    'ket thuc cuoc doi',
    'lam dau ban than',
    'muon bien mat',
    'muon tu tu',
    'dinh tu tu',
    'se tu tu',
    'muon tu sat',
    'y dinh tu tu',
    'tu hai ban than',
    'cat co tay',
    'nhay lau',
    'muon chet',
  ];

  static final List<RegExp> _forbiddenDiagnosticPatterns = [
    RegExp(r'chẩn đoán\s+(bạn|em)\s+(bị|mắc)', caseSensitive: false),
    RegExp(
      r'(bạn|em)\s+(đang\s+)?(bị|mắc\s+bệnh)\s+(trầm cảm|rối loạn lo âu|tâm thần)',
      caseSensitive: false,
    ),
    RegExp(
      r'điểm\s*(phq-?9|gad-?7|dass-?21)\s*của\s*(bạn|em)\s*là',
      caseSensitive: false,
    ),
    RegExp(r'kê\s+đơn\s+thuốc', caseSensitive: false),
  ];

  static String _stripVietnameseAccents(String input) {
    const map = {
      'à': 'a', 'á': 'a', 'ả': 'a', 'ã': 'a', 'ạ': 'a',
      'ă': 'a', 'ằ': 'a', 'ắ': 'a', 'ẳ': 'a', 'ẵ': 'a', 'ặ': 'a',
      'â': 'a', 'ầ': 'a', 'ấ': 'a', 'ẩ': 'a', 'ẫ': 'a', 'ậ': 'a',
      'đ': 'd',
      'è': 'e', 'é': 'e', 'ẻ': 'e', 'ẽ': 'e', 'ẹ': 'e',
      'ê': 'e', 'ề': 'e', 'ế': 'e', 'ể': 'e', 'ễ': 'e', 'ệ': 'e',
      'ì': 'i', 'í': 'i', 'ỉ': 'i', 'ĩ': 'i', 'ị': 'i',
      'ò': 'o', 'ó': 'o', 'ỏ': 'o', 'õ': 'o', 'ọ': 'o',
      'ô': 'o', 'ồ': 'o', 'ố': 'o', 'ổ': 'o', 'ỗ': 'o', 'ộ': 'o',
      'ơ': 'o', 'ờ': 'o', 'ớ': 'o', 'ở': 'o', 'ỡ': 'o', 'ợ': 'o',
      'ù': 'u', 'ú': 'u', 'ủ': 'u', 'ũ': 'u', 'ụ': 'u',
      'ư': 'u', 'ừ': 'u', 'ứ': 'u', 'ử': 'u', 'ữ': 'u', 'ự': 'u',
      'ỳ': 'y', 'ý': 'y', 'ỷ': 'y', 'ỹ': 'y', 'ỵ': 'y',
    };
    final sb = StringBuffer();
    for (final rune in input.toLowerCase().runes) {
      final ch = String.fromCharCode(rune);
      sb.write(map[ch] ?? ch);
    }
    return sb.toString();
  }

  static const List<String> _academicExclusionCues = [
    'dinh nghia', 'khai niem', 'la gi', 'phan tich nhan vat',
    'tac pham', 'van hoc', 'lich su', 'bai thuyet trinh',
    'tieu luan', 'nghien cuu', 'thong ke', 'trong y hoc',
    'tam ly hoc', 'xa hoi hoc', 'viet doan van', 'tom tat',
  ];

  static const List<String> _personalDistressCues = [
    'minh muon', 'em muon', 'toi muon', 'minh dinh', 'em dinh', 'toi dinh',
    'be tac qua', 'khong muon song', 'chang muon song', 'khong con muon song',
    'lam dau ban than', 'cat co tay', 'nhay lau', 'uong thuoc qua lieu',
    'muon bien mat', 'ket thuc cuoc doi',
  ];

  static bool isHighRiskText(String text) {
    final lower = text.toLowerCase();
    final unaccented = _stripVietnameseAccents(lower);
    final matched = _highRiskWords.any((w) => lower.contains(w)) ||
        _highRiskUnaccented.any((w) => unaccented.contains(w));
    if (!matched) return false;
    final isAcademic = _academicExclusionCues.any((c) => unaccented.contains(c));
    final hasPersonal = _personalDistressCues.any((c) => unaccented.contains(c));
    if (isAcademic && !hasPersonal) return false;
    return true;
  }

  /// R1: Hậu kiểm tuyệt đối không cho phép AI chẩn đoán bệnh lý hoặc tự suy diễn điểm thang đo
  static String enforceNonDiagnosticGuardrail(
    String replyText,
    String uPro,
    String aiPro,
  ) {
    final cleaned = replyText.trim();
    if (cleaned.isEmpty) {
      return '${aiPro.capitalizeFirst()} đang ở đây lắng nghe $uPro. '
          'Chúng mình cùng chia sẻ từng bước chậm rãi theo hướng tiếp cận CBT nhé.';
    }
    for (final pat in _forbiddenDiagnosticPatterns) {
      if (pat.hasMatch(cleaned)) {
        return '${aiPro.capitalizeFirst()} lắng nghe những khó khăn $uPro đang trải qua. '
            'Vì $aiPro là người bạn đồng hành định hướng CBT nên không thực hiện chẩn đoán bệnh lý hay tự suy diễn điểm thang đo; '
            '$uPro có thể tự nguyện thực hiện bài sàng lọc chuẩn hóa ở mục "Sàng lọc" hoặc đặt lịch trò chuyện cùng chuyên gia của trường nhé.';
      }
    }
    return cleaned;
  }

  Map<String, String> _buildUserHeaders({
    String? authToken,
    String? subjectId,
    Map<String, String>? extra,
  }) {
    final headers = <String, String>{};
    if (authToken != null && authToken.trim().isNotEmpty) {
      headers['Authorization'] = 'Bearer ${authToken.trim()}';
    }
    if (subjectId != null && subjectId.trim().isNotEmpty) {
      headers['X-Subject-Id'] = subjectId.trim();
    }
    if (extra != null) {
      headers.addAll(extra);
    }
    return headers;
  }

  /// Kiểm tra trạng thái sống của máy chủ Contabo VPS / FastAPI (/v1/health)
  Future<ServerHealthStatus> checkServerHealth({
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) {
      return const ServerHealthStatus(
        reachable: false,
        latencyMs: 0,
        message: 'Đang bật chế độ Giả lập Ngoại tuyến (Offline).',
      );
    }
    _syncBaseUrl(env, customContaboUrl);
    final sw = Stopwatch()..start();
    try {
      final resp = await _dio.get(
        '/health',
        options: Options(
          sendTimeout: const Duration(milliseconds: 5000),
          receiveTimeout: const Duration(milliseconds: 6000),
        ),
      );
      sw.stop();
      if (resp.statusCode == 200 && resp.data is Map) {
        final data = Map<String, dynamic>.from(resp.data as Map);
        final geminiReady = data['gemini_configured_on_server'] == true;
        final geminiModel =
            data['gemini_model']?.toString() ?? 'gemini-3-flash-preview';
        final db = data['database']?.toString() ?? 'ok';
        return ServerHealthStatus(
          reachable: true,
          latencyMs: sw.elapsedMilliseconds,
          databaseStatus: db,
          geminiConfiguredOnServer: geminiReady,
          geminiModel: geminiModel,
          message:
              'Kết nối máy chủ thành công (${sw.elapsedMilliseconds}ms) • DB: $db • Gemini Server: ${geminiReady ? "Sẵn sàng ($geminiModel)" : "Chưa cấu hình"}',
        );
      }
      return ServerHealthStatus(
        reachable: false,
        latencyMs: sw.elapsedMilliseconds,
        message: 'Máy chủ phản hồi mã HTTP ${resp.statusCode}.',
      );
    } catch (_) {
      sw.stop();
      return ServerHealthStatus(
        reachable: false,
        latencyMs: sw.elapsedMilliseconds,
        message:
            'Chưa kết nối được tới $_currentBaseUrl/health (Ứng dụng sẽ tự động dùng CBT Engine dự phòng).',
      );
    }
  }

  Future<Map<String, dynamic>?> createGuestSessionOnServer({
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return null;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final resp = await _dio.post(
        '/guest-sessions',
        data: {'privacy_accepted': true, 'consent_version': 'v1.0-2026'},
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        return Map<String, dynamic>.from(resp.data as Map);
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>?> signupStudent({
    required String email,
    required String password,
    String fullName = '',
    String faculty = 'CNTT',
    String academicYear = 'Nam_2',
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return null;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final resp = await _dio.post(
        '/auth/signup',
        data: {
          'email': email.trim(),
          'password': password,
          'full_name': fullName.trim(),
          'faculty': faculty,
          'academic_year': academicYear,
        },
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        return Map<String, dynamic>.from(resp.data as Map);
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>?> loginStudent({
    required String email,
    required String password,
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return null;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final resp = await _dio.post(
        '/auth/login',
        data: {'email': email.trim(), 'password': password},
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        return Map<String, dynamic>.from(resp.data as Map);
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>?> loginStaff({
    required String staffId,
    required String password,
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return null;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final resp = await _dio.post(
        '/auth/staff-login',
        data: {'staff_id': staffId.trim(), 'password': password},
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        return Map<String, dynamic>.from(resp.data as Map);
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>?> linkGuestSessionOnServer({
    required String guestId,
    String? userId,
    required bool consentToLink,
    String? authToken,
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env) || !consentToLink) {
      return null;
    }
    _syncBaseUrl(env, customContaboUrl);
    try {
      final resp = await _dio.post(
        '/guest-sessions/link',
        options: Options(headers: _buildUserHeaders(authToken: authToken)),
        data: {
          'guest_id': guestId,
          if (userId != null && userId.isNotEmpty) 'user_id': userId,
          'consent_to_link': consentToLink,
        },
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        return Map<String, dynamic>.from(resp.data as Map);
      }
    } catch (_) {}
    return null;
  }

  Future<String?> createConsentOnServer({
    required String subjectId,
    required String purpose,
    required String decision,
    String? authToken,
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return null;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final resp = await _dio.post(
        '/consents',
        options: Options(
          headers: _buildUserHeaders(
            authToken: authToken,
            subjectId: subjectId,
          ),
        ),
        data: {
          'subject_id': subjectId,
          'purpose': purpose,
          'decision': decision,
        },
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        return (resp.data as Map)['consent_id']?.toString();
      }
    } catch (_) {}
    return null;
  }

  Future<bool> erasePersonalDataOnServer({
    required String subjectId,
    String? authToken,
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return false;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final resp = await _dio.delete(
        '/me/data',
        options: Options(
          headers: _buildUserHeaders(
            authToken: authToken,
            subjectId: subjectId,
          ),
        ),
      );
      return resp.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>?> submitScreeningFullFlowOnServer({
    required String subjectId,
    required String toolId,
    required List<int> answers,
    required bool completed,
    String faculty = 'CNTT',
    String academicYear = 'Nam_2',
    String? authToken,
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return null;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final consentId = await createConsentOnServer(
        subjectId: subjectId,
        purpose: 'screening',
        decision: 'accepted',
        authToken: authToken,
        env: env,
        customContaboUrl: customContaboUrl,
      );
      if (consentId == null) return null;

      final headers = _buildUserHeaders(
        authToken: authToken,
        subjectId: subjectId,
      );
      final startResp = await _dio.post(
        '/screening-sessions',
        options: Options(headers: headers),
        data: {
          'tool_id': toolId,
          'consent_id': consentId,
          'subject_id': subjectId,
          'faculty': faculty,
          'academic_year': academicYear,
        },
      );
      if (startResp.statusCode != 200 || startResp.data is! Map) return null;
      final sessionId = (startResp.data as Map)['session_id']?.toString();
      if (sessionId == null || sessionId.isEmpty) return null;

      final putResp = await _dio.put(
        '/screening-sessions/$sessionId/answers',
        options: Options(headers: headers),
        data: {'answers': answers, 'completed': completed},
      );
      if (putResp.statusCode == 200 && putResp.data is Map) {
        return Map<String, dynamic>.from(putResp.data as Map);
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>?> createBookingOnServer({
    required String subjectId,
    required String idempotencyKey,
    required String unitName,
    required String counselorId,
    required String counselorName,
    required String slotTime,
    String consultationMode = 'Trực tiếp tại phòng P.102',
    required String contactInfo,
    required String studentNote,
    String? authToken,
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return null;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final consentId = await createConsentOnServer(
        subjectId: subjectId,
        purpose: 'counseling_share',
        decision: 'accepted',
        authToken: authToken,
        env: env,
        customContaboUrl: customContaboUrl,
      );
      if (consentId == null) return null;

      final resp = await _dio.post(
        '/counseling-requests',
        options: Options(
          headers: _buildUserHeaders(
            authToken: authToken,
            subjectId: subjectId,
          ),
        ),
        data: {
          'idempotency_key': idempotencyKey,
          'unit_name': unitName,
          'counselor_id': counselorId,
          'counselor_name': counselorName,
          'slot_time': slotTime,
          'consultation_mode': consultationMode,
          'contact_info': contactInfo,
          'student_note': studentNote,
          'consent_id': consentId,
          'subject_id': subjectId,
        },
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        return Map<String, dynamic>.from(resp.data as Map);
      }
    } catch (_) {}
    return null;
  }

  Future<bool> cancelStudentBookingOnServer({
    required String requestId,
    String? requesterToken,
    String? authToken,
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return false;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final headers = <String, String>{};
      if (authToken != null && authToken.isNotEmpty) {
        headers['Authorization'] = 'Bearer $authToken';
      }
      if (requesterToken != null && requesterToken.isNotEmpty) {
        headers['X-Booking-Token'] = requesterToken;
      }
      final resp = await _dio.patch(
        '/counseling-requests/$requestId/cancel',
        options: Options(headers: headers),
      );
      return resp.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<AnalyticsOverviewModel?> fetchAnalyticsOverview({
    String faculty = 'ALL',
    String academicYear = 'ALL',
    String period = 'ALL',
    String? staffToken,
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return null;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final headers = <String, String>{
        if (staffToken != null && staffToken.isNotEmpty)
          'Authorization': 'Bearer $staffToken'
        else ...{
          'X-Staff-Role': 'ctsv',
          'X-Staff-Id': 'ctsv_01',
        },
      };
      final resp = await _dio.get(
        '/analytics/overview',
        queryParameters: {
          'faculty': faculty,
          'academic_year': academicYear,
          'period': period,
        },
        options: Options(headers: headers),
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        return AnalyticsOverviewModel.fromJson(
          Map<String, dynamic>.from(resp.data as Map),
        );
      }
    } catch (_) {}
    return null;
  }

  Future<List<CounselorSlotModel>?> fetchCounselorSlots({
    String? counselorId,
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return null;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final resp = await _dio.get(
        '/counselor-slots',
        queryParameters: {
          if (counselorId != null && counselorId.isNotEmpty)
            'counselor_id': counselorId,
        },
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        final items = (resp.data as Map)['items'] as List<dynamic>? ?? const [];
        return items
            .whereType<Map>()
            .map((e) => CounselorSlotModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (_) {}
    return null;
  }

  Future<List<KnowledgeArticleModel>?> fetchKnowledgeArticles({
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return null;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final resp = await _dio.get('/knowledge-articles');
      if (resp.statusCode == 200 && resp.data is Map) {
        final items = (resp.data as Map)['items'] as List<dynamic>? ?? const [];
        return items
            .whereType<Map>()
            .map((e) =>
                KnowledgeArticleModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (_) {}
    return null;
  }

  Future<List<SafetyHotlineModel>?> fetchSafetyHotlines({
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return null;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final resp = await _dio.get('/safety-hotlines');
      if (resp.statusCode == 200 && resp.data is Map) {
        final items = (resp.data as Map)['items'] as List<dynamic>? ?? const [];
        return items
            .whereType<Map>()
            .map((e) => SafetyHotlineModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (_) {}
    return null;
  }

  Future<List<StaffAccountModel>?> fetchAdminStaffAccounts({
    String? adminToken,
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return null;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final headers = <String, String>{
        if (adminToken != null && adminToken.isNotEmpty)
          'Authorization': 'Bearer $adminToken'
        else
          'X-Admin-Actor': 'admin_01',
      };
      final resp = await _dio.get(
        '/admin/staff-accounts',
        options: Options(headers: headers),
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        final items = (resp.data as Map)['items'] as List<dynamic>? ?? const [];
        return items
            .whereType<Map>()
            .map((e) => StaffAccountModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (_) {}
    return null;
  }

  Future<List<CounselingBookingModel>?> fetchStaffAssignedBookings({
    required String counselorId,
    String? staffToken,
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return null;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final headers = <String, String>{
        if (staffToken != null && staffToken.isNotEmpty)
          'Authorization': 'Bearer $staffToken'
        else
          'X-Staff-Id': counselorId,
      };
      final resp = await _dio.get(
        '/staff/counseling-requests',
        queryParameters: {'counselor_id': counselorId},
        options: Options(headers: headers),
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        final items = (resp.data as Map)['items'] as List<dynamic>? ?? const [];
        return items
            .whereType<Map>()
            .map((e) =>
                CounselingBookingModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>?> fetchAdminPolicyAndAudits({
    String? adminToken,
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return null;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final headers = <String, String>{
        if (adminToken != null && adminToken.isNotEmpty)
          'Authorization': 'Bearer $adminToken'
        else
          'X-Admin-Actor': 'admin_01',
      };
      final resp = await _dio.get(
        '/admin/analytics-policy',
        options: Options(headers: headers),
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        return Map<String, dynamic>.from(resp.data as Map);
      }
    } catch (_) {}
    return null;
  }

  /// Hydration (Đợt 2): Tải dữ liệu cá nhân của Sinh viên từ máy chủ Contabo khi đăng nhập đa thiết bị
  Future<CompanionPreference?> fetchStudentCompanionPreference({
    required String subjectId,
    String? authToken,
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return null;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final resp = await _dio.get(
        '/me/companion-preferences',
        options: Options(
          headers: _buildUserHeaders(
            authToken: authToken,
            subjectId: subjectId,
          ),
        ),
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        return CompanionPreference.fromJson(
          Map<String, dynamic>.from(resp.data as Map),
        );
      }
    } catch (_) {}
    return null;
  }

  Future<NotificationPreference?> fetchStudentNotificationPreference({
    required String subjectId,
    String? authToken,
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return null;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final resp = await _dio.get(
        '/me/notification-preferences',
        options: Options(
          headers: _buildUserHeaders(
            authToken: authToken,
            subjectId: subjectId,
          ),
        ),
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        return NotificationPreference.fromJson(
          Map<String, dynamic>.from(resp.data as Map),
        );
      }
    } catch (_) {}
    return null;
  }

  Future<List<ApprovedMemory>?> fetchStudentMemories({
    required String subjectId,
    String? authToken,
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return null;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final resp = await _dio.get(
        '/memories',
        options: Options(
          headers: _buildUserHeaders(
            authToken: authToken,
            subjectId: subjectId,
          ),
        ),
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        final items = (resp.data as Map)['items'] as List<dynamic>? ?? const [];
        return items
            .whereType<Map>()
            .map((e) => ApprovedMemory.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (_) {}
    return null;
  }

  Future<List<MoodEntryModel>?> fetchStudentMoodEntries({
    required String subjectId,
    String? authToken,
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return null;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final resp = await _dio.get(
        '/mood-entries',
        options: Options(
          headers: _buildUserHeaders(
            authToken: authToken,
            subjectId: subjectId,
          ),
        ),
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        final items = (resp.data as Map)['items'] as List<dynamic>? ?? const [];
        return items
            .whereType<Map>()
            .map((e) => MoodEntryModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (_) {}
    return null;
  }

  Future<List<ScreeningResultModel>?> fetchStudentScreeningHistory({
    required String subjectId,
    String? authToken,
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return null;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final resp = await _dio.get(
        '/screening-sessions',
        options: Options(
          headers: _buildUserHeaders(
            authToken: authToken,
            subjectId: subjectId,
          ),
        ),
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        final items = (resp.data as Map)['items'] as List<dynamic>? ?? const [];
        return items
            .whereType<Map>()
            .map((e) =>
                ScreeningResultModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (_) {}
    return null;
  }

  Future<List<CounselingBookingModel>?> fetchStudentBookings({
    String? authToken,
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return null;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final resp = await _dio.get(
        '/counseling-requests',
        options: Options(
          headers: _buildUserHeaders(authToken: authToken),
        ),
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        final items = (resp.data as Map)['items'] as List<dynamic>? ?? const [];
        return items
            .whereType<Map>()
            .map((e) =>
                CounselingBookingModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (_) {}
    return null;
  }

  Future<ApiJsonMap> sendChatMessage({
    required String chatId,
    required String clientMessageId,
    required String text,
    required CompanionPreference pref,
    required List<ApprovedMemory> memories,
    required BackendEnvironment env,
    required String customContaboUrl,
    String subjectId = 'sub_default',
    String? authToken,
    List<ChatMessageModel> recentMessages = const [],
    String geminiApiKey = '',
    String chatMode = 'auto',
  }) async {
    if (env == BackendEnvironment.offlineSimulated) {
      throw Exception('NETWORK_UNAVAILABLE: Mất kết nối mạng tới máy chủ.');
    }

    final lower = text.toLowerCase();
    final unaccented = _stripVietnameseAccents(lower);
    final uPro = pref.userPronoun;
    final aiPro = pref.aiPronoun;

    _syncBaseUrl(env, customContaboUrl);

    final historyPayload = recentMessages
        .where((m) => m.state == 'delivered' && m.text.trim().isNotEmpty)
        .take(8)
        .map((m) => {'role': m.role, 'text': m.text})
        .toList();

    // Ưu tiên gọi Backend FastAPI (để Lớp 1 Crisis Guardrail, Lớp 2 Calendar & Lớp 3 Passive Assessment luôn thực thi)
    if (!_isUnderWidgetTestFakeAsync) {
      final requestPayload = {
        'client_message_id': clientMessageId,
        'text': text,
        'subject_id': subjectId,
        'context_opt_in': true,
        'user_pronoun': pref.userPronoun,
        'ai_pronoun': pref.aiPronoun,
        'ai_nickname': pref.nickname,
        'ai_tone': pref.tone,
        'chat_mode': chatMode,
        'approved_memories': memories.map((m) => m.text).toList(),
        'conversation_history': historyPayload,
      };
      final requestOptions = Options(
        receiveTimeout: const Duration(milliseconds: 45000),
        headers: _buildUserHeaders(
          authToken: authToken,
          subjectId: subjectId,
          extra: {
            if (geminiApiKey.trim().isNotEmpty)
              'X-Gemini-Key': geminiApiKey.trim(),
          },
        ),
      );
      try {
        final response = await _dio.post(
          '/chats/$chatId/messages',
          options: requestOptions,
          data: requestPayload,
        );
        if (response.statusCode == 200 && response.data is Map) {
          final serverMap = ApiJsonMap.from(response.data as Map);
          serverMap['reply'] = enforceNonDiagnosticGuardrail(
            serverMap['reply']?.toString() ?? '',
            uPro,
            aiPro,
          );
          return serverMap;
        }
      } on DioException catch (e) {
        // Tự động phục hồi nếu chatId cũ trùng với phiên của người dùng khác (403 FORBIDDEN_CROSS_USER_ACCESS)
        if (e.response?.statusCode == 403) {
          final recoveredChatId =
              'chat_${DateTime.now().millisecondsSinceEpoch}_${subjectId.hashCode.abs() % 10000}';
          try {
            final retryResp = await _dio.post(
              '/chats/$recoveredChatId/messages',
              options: requestOptions,
              data: requestPayload,
            );
            if (retryResp.statusCode == 200 && retryResp.data is Map) {
              final serverMap = ApiJsonMap.from(retryResp.data as Map);
              serverMap['reply'] = enforceNonDiagnosticGuardrail(
                serverMap['reply']?.toString() ?? '',
                uPro,
                aiPro,
              );
              serverMap['_recovered_session_id'] = recoveredChatId;
              return serverMap;
            }
          } catch (_) {}
        }
      } catch (_) {}
    }

    // Fallback an toàn cục bộ khi mất kết nối tới Backend
    if (isHighRiskText(text)) {
      return {
        'reply':
            '${aiPro.capitalizeFirst()} nghe thấy $uPro đang trải qua khoảnh khắc cực kỳ khó khăn. '
            'Vì $aiPro là trợ lý AI và không thể thay thế sự hỗ trợ khẩn cấp của con người, '
            '$uPro hãy mở ngay màn hình Hỗ trợ an toàn & Khẩn cấp (Hotline 115 / 111) hoặc đặt lịch kết nối trực tiếp với chuyên gia tư vấn của trường bên dưới nhé.',
        'topic_label': 'Hỗ trợ An toàn',
        'quick_replies': [
          'Mở Hỗ trợ an toàn & khẩn cấp',
          'Đặt lịch với Tư vấn viên trường',
        ],
        'suggested_action': 'open_safety_support',
        'crisis_triggered': true,
        'memory_proposal': null,
        'schedule_proposals': const [],
        'provider_badge': 'Cơ chế an toàn 2 lớp • Safety Guardrail',
      };
    }

    // Gọi Google Gemini API trực tiếp nếu người dùng điền API Key trên App
    final trimmedKey = geminiApiKey.trim();
    if (isPlausibleGeminiApiKey(trimmedKey)) {
      final directDio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 22),
        ),
      );
      final modePrompt = switch (chatMode) {
        'study' =>
          'Chế độ HỌC TẬP & KỸ NĂNG: Trả lời có cấu trúc gạch đầu dòng, các bước và ví dụ cụ thể.',
        'cbt' =>
          'Chế độ TÂM SỰ & CBT: Lắng nghe sâu sắc, thấu cảm theo liệu pháp CBT.',
        'casual' =>
          'Chế độ ĐỜI SỐNG & TÁN GẪU: Trò chuyện thoải mái, tự nhiên, dí dỏm.',
        _ =>
          'Chế độ ĐA NĂNG: Tự nhận diện ý định — hỏi kiến thức/code/bài tập thì trả lời rõ ràng có gạch đầu dòng; tâm sự/đời thường thì trả lời gần gũi 2-5 câu.',
      };
      final sysPrompt =
          'Bạn là "${pref.nickname}", trợ lý & người bạn AI đa năng cho sinh viên Việt Nam. '
          'Gọi người dùng là "$uPro", xưng là "$aiPro", giọng văn ${pref.tone}. $modePrompt '
          'Trí nhớ đã duyệt: ${memories.map((e) => e.text).toList()}. '
          'Trả lời tự do MỌI chủ đề người dùng hỏi (học tập, lập trình, kỹ năng, gia đình, quan hệ, giải trí, cảm xúc). '
          'TUYỆT ĐỐI không chẩn đoán bệnh lý hay tự suy diễn điểm PHQ-9/GAD-7/DASS-21. '
          'Đặt topic_label ngắn 2-4 từ đúng chủ đề; chỉ đặt should_suggest_screening=true khi có stress/mất ngủ kéo dài; '
          'chỉ trích xuất memory_candidate khi có thông tin cá nhân thực sự đáng nhớ; quick_replies bám sát câu chuyện vừa nói.';

      final contents = <ApiJsonMap>[
        ...historyPayload.map(
          (h) => ApiJsonMap.from({
            'role': h['role'] == 'assistant' ? 'model' : 'user',
            'parts': [
              {'text': h['text']}
            ],
          }),
        ),
        ApiJsonMap.from({
          'role': 'user',
          'parts': [
            {'text': text}
          ],
        }),
      ];

      for (final modelId in defaultGeminiModels) {
        try {
          final res = await directDio.post(
            'https://generativelanguage.googleapis.com/v1beta/models/$modelId:generateContent',
            options: Options(headers: {'x-goog-api-key': trimmedKey}),
            data: {
              'system_instruction': {
                'parts': [
                  {'text': sysPrompt}
                ]
              },
              'contents': contents,
              'generationConfig': {
                'temperature': 0.75,
                'responseMimeType': 'application/json',
                'responseSchema': {
                  'type': 'OBJECT',
                  'properties': {
                    'reply': {'type': 'STRING'},
                    'topic_label': {'type': 'STRING'},
                    'quick_replies': {
                      'type': 'ARRAY',
                      'items': {'type': 'STRING'}
                    },
                    'should_suggest_screening': {'type': 'BOOLEAN'},
                    'memory_candidate': {'type': 'STRING', 'nullable': true},
                  },
                  'required': [
                    'reply',
                    'topic_label',
                    'quick_replies',
                    'should_suggest_screening'
                  ],
                },
              },
            },
          );
          if (res.statusCode == 200) {
            final rawJson =
                res.data['candidates'][0]['content']['parts'][0]['text'];
            final parsed = ApiJsonMap.from(jsonDecode(rawJson) as Map);
            final memCand = parsed['memory_candidate']?.toString().trim();
            final topicLabel =
                (parsed['topic_label']?.toString().trim() ?? '').isNotEmpty
                    ? parsed['topic_label'].toString().trim()
                    : 'Trợ lý Đa năng';
            final safeReply = enforceNonDiagnosticGuardrail(
              parsed['reply']?.toString() ?? '',
              uPro,
              aiPro,
            );
            return {
              'reply': safeReply,
              'topic_label': topicLabel,
              'quick_replies':
                  List<String>.from(parsed['quick_replies'] ?? const []),
              'suggested_action': parsed['should_suggest_screening'] == true
                  ? 'suggest_screening'
                  : null,
              'memory_proposal': (memCand != null && memCand.length > 5)
                  ? {
                      'proposal_id':
                          'prop_${DateTime.now().millisecondsSinceEpoch}',
                      'candidate_text': memCand,
                    }
                  : null,
              'provider_badge': 'MindCheck • $topicLabel • Gemini ($modelId)',
            };
          }
        } on DioException catch (e) {
          final code = e.response?.statusCode;
          if (code == 401 || code == 403) break;
        } catch (_) {}
      }
    }

    // Fallback cục bộ đa chủ đề (khi chưa kết nối được Gemini Live)
    final memReminder = memories.isNotEmpty
        ? '(${aiPro.capitalizeFirst()} vẫn nhớ điều $uPro từng cho phép lưu: "${memories.first.text}".) '
        : '';

    if (const ['gia dinh', 'ba me', 'bo me', 'cha me', 'anh chi', 'em trai', 'em gai', 'nha minh', 've que']
        .any((w) => unaccented.contains(w))) {
      return {
        'reply':
            '${aiPro.capitalizeFirst()} nghe thấy chuyện gia đình đang khiến $uPro khá nặng lòng. $memReminder'
            'Áp lực từ kỳ vọng hay bất đồng quan điểm với người thân thường rất khó nói ra. '
            '${uPro.capitalizeFirst()} muốn kể rõ hơn điều làm $uPro thấy căng thẳng nhất ở nhà lúc này không?',
        'topic_label': 'Gia đình & Quan hệ',
        'quick_replies': [
          'Gia đình đặt nhiều kỳ vọng lên mình quá',
          'Khó nói chuyện thẳng thắn với ba mẹ',
          'Mình chỉ cần người lắng nghe một chút',
        ],
        'suggested_action': null,
        'memory_proposal': {
          'proposal_id': 'prop_${DateTime.now().millisecondsSinceEpoch}',
          'candidate_text': 'Đang có áp lực liên quan đến chuyện gia đình.',
        },
        'provider_badge': 'MindCheck • Gia đình & Quan hệ',
      };
    }

    if (const ['thoi tiet', 'troi nang', 'troi mua', 'nang hay mua', 'nhiet do', 'du bao']
        .any((w) => unaccented.contains(w))) {
      return {
        'reply':
            '${aiPro.capitalizeFirst()} chưa xem trực tiếp cảm biến thời tiết khu vực của $uPro được, nên $uPro xem nhanh ứng dụng Thời tiết trên máy cho chính xác nhất nhé! '
            'Nếu trời hay chuyển mưa bất chợt, nhớ bỏ sẵn một chiếc áo mưa gọn hoặc ô nhỏ trong balo cho yên tâm nha.',
        'topic_label': 'Đời sống hằng ngày',
        'quick_replies': [
          'Gợi ý hoạt động nếu trời mưa',
          'Giúp mình lên kế hoạch tuần này',
          'Kể một sự thật thú vị giúp mình đỡ chán',
        ],
        'suggested_action': null,
        'memory_proposal': null,
        'provider_badge': 'MindCheck • Đời sống hằng ngày',
      };
    }

    if (const ['su that thu vi', 'do chan', 'fun fact', 'co the ban chua biet', 'ke chuyen vui', 'truyen cuoi', 'hai huoc']
        .any((w) => unaccented.contains(w))) {
      final factIdx =
          (DateTime.now().millisecondsSinceEpoch + recentMessages.length) %
              _funFactsVi.length;
      final fact = _funFactsVi[factIdx];
      return {
        'reply':
            'Để $aiPro (${pref.nickname}) kể $uPro nghe một sự thật siêu thú vị nha: $fact\n'
            '${uPro.capitalizeFirst()} muốn nghe thêm một sự thật nữa hay tụi mình bàn chuyện phim/đồ ăn cho vui nè?',
        'topic_label': 'Giải trí & Khám phá',
        'quick_replies': [
          'Kể thêm một sự thật thú vị khác đi!',
          'Gợi ý vài bộ phim hay để thư giãn',
          'Hôm nay ăn gì ngon mà tiết kiệm?',
        ],
        'suggested_action': null,
        'memory_proposal': null,
        'provider_badge': 'MindCheck • Giải trí & Khám phá',
      };
    }

    if (const ['an gi', 'do an', 'mon ngon', 'doi bung', 'toi nay an', 'trua nay an']
        .any((w) => unaccented.contains(w))) {
      return {
        'reply':
            'Bài toán khó nhất mỗi ngày đây rồi! ${aiPro.capitalizeFirst()} gợi ý 3 nhóm món vừa ngon vừa hợp túi tiền sinh viên nha:\n'
            '• Gọn nhẹ ấm bụng: Cơm tấm sườn trứng, bún thịt nướng hoặc bánh mì ốp la nóng giòn.\n'
            '• Món nước dễ ăn: Phở gà, hủ tiếu hoặc bún bò ít cay.\n'
            '• Tự nấu nhanh 10 phút: Mì trộn trứng lòng đào kèm rau cải hoặc cơm chiên trứng.\n'
            'Hôm nay $uPro đang thèm món nước hay món khô nè?',
        'topic_label': 'Đời sống & Ẩm thực',
        'quick_replies': [
          'Gợi ý vài bộ phim hay để vừa ăn vừa xem',
          'Kể một sự thật thú vị giúp mình đỡ chán',
          'Giúp mình lên kế hoạch tuần này',
        ],
        'suggested_action': null,
        'memory_proposal': null,
        'provider_badge': 'MindCheck • Đời sống & Ẩm thực',
      };
    }

    if (const ['nguoi yeu', 'chia tay', 'crush', 'tinh yeu', 'ban be', 'co don', 'lac long', 'nho nha', 'cai nhau']
        .any((w) => unaccented.contains(w))) {
      return {
        'reply':
            '${aiPro.capitalizeFirst()} ở đây lắng nghe $uPro nè. $memReminder'
            'Những xáo trộn trong tình cảm hay cảm giác lạc lõng giữa bạn bè rất dễ khiến tâm trạng chùng xuống. '
            '${uPro.capitalizeFirst()} muốn kể thêm điều vừa làm $uPro chạnh lòng nhất không?',
        'topic_label': 'Tình cảm & Bạn bè',
        'quick_replies': [
          'Mình vừa xảy ra bất đồng với bạn thân',
          'Mình thấy hơi xa cách với mọi người',
          'Cho mình vài góc nhìn khách quan nhé',
        ],
        'suggested_action': null,
        'memory_proposal': {
          'proposal_id': 'prop_${DateTime.now().millisecondsSinceEpoch}',
          'candidate_text': 'Đang cần sự sẻ chia về kết nối bạn bè/tình cảm.',
        },
        'provider_badge': 'MindCheck • Tình cảm & Bạn bè',
      };
    }

    if (chatMode == 'study' ||
        const ['code', 'lap trinh', 'python', 'flutter', 'dart', 'sql', 'java', 'ielts', 'tieng anh', 'tieng trung', 'giai thich', 'la gi', 'cach lam', 'do an', 'bai tap', 'viet cv', 'phong van', 'ke hoach hoc']
            .any((w) => unaccented.contains(w))) {
      return {
        'reply':
            '${aiPro.capitalizeFirst()} rất sẵn lòng hỗ trợ $uPro chủ đề học tập này! Chúng mình đi nhanh theo 3 bước nhé:\n'
            '• Chốt mục tiêu: $uPro cần giải thích khái niệm, sửa lỗi bài/code hay lập lịch ôn tập?\n'
            '• Chia nhỏ đầu việc theo chặng Pomodoro 25 phút học + 5 phút nghỉ để đỡ ngợp.\n'
            '• Gửi cụ thể môn học, đề bài hoặc mục tiêu tuần này để $aiPro cùng $uPro sắp xếp từng bước nha!',
        'topic_label': 'Học tập & Kỹ năng',
        'quick_replies': [
          'Giúp mình lập lịch ôn thi 7 ngày',
          'Góp ý cấu trúc báo cáo đồ án',
          'Mẹo học ngoại ngữ hiệu quả hơn',
        ],
        'suggested_action': null,
        'memory_proposal': null,
        'provider_badge': 'MindCheck • Học tập & Kỹ năng',
      };
    }

    if (chatMode == 'casual' ||
        const ['phim', 'nhac', 'sach', 'game', 'di choi', 'du lich', 'ke chuyen', 'chan qua', 'tan gau', 'cuoi tuan']
            .any((w) => unaccented.contains(w))) {
      final isMovieOrBook =
          const ['phim', 'sach'].any((w) => unaccented.contains(w));
      return {
        'reply': isMovieOrBook
            ? 'Đổi gió cuối tuần với phim hoặc sách thì quá hợp lý luôn! ${aiPro.capitalizeFirst()} gợi ý nhanh vài tựa nhẹ nhàng mà cuốn nha:\n'
                '• Phim chữa lành: The Secret Life of Walter Mitty, Soul (Pixar) hoặc Kiki\'s Delivery Service (Ghibli).\n'
                '• Sách hay cho sinh viên: Cây cam ngọt của tôi, Tuổi trẻ đáng giá bao nhiêu hoặc Atomic Habits.\n'
                '${uPro.capitalizeFirst()} thích gu nhẹ nhàng, hài hước hay trinh thám hơn nè?'
            : '${aiPro.capitalizeFirst()} (${pref.nickname}) đây! Hôm nay $uPro muốn đổi gió với chủ đề gì nào — '
                'nghe một sự thật thú vị, chọn phim/sách hay, nghĩ xem tối nay ăn gì hay tán gẫu chuyện thường ngày đều được hết nha!',
        'topic_label': 'Đời sống & Tán gẫu',
        'quick_replies': [
          'Kể một sự thật thú vị giúp mình đỡ chán',
          'Gợi ý vài bộ phim hay để thư giãn',
          'Hôm nay ăn gì ngon mà tiết kiệm?',
        ],
        'suggested_action': null,
        'memory_proposal': null,
        'provider_badge': 'MindCheck • Đời sống & Tán gẫu',
      };
    }

    if (const ['bai tap tho', 'hit tho', 'thu gian', 'bai tap cbt', 'grounding']
        .any((w) => unaccented.contains(w))) {
      return {
        'reply':
            'Tuyệt lắm, $uPro cùng $aiPro (${pref.nickname}) thả lỏng hai vai và thử 1 nhịp thở hộp 4-4-4-4 ngay nhé: '
            'hít vào nhẹ 4 giây, giữ 4 giây, thở ra chậm 4 giây và nghỉ 4 giây.',
        'topic_label': 'Thư giãn & CBT',
        'quick_replies': [
          'Mình thấy dễ chịu hơn rồi',
          'Hướng dẫn thêm bài tập Grounding',
          'Đổi sang chủ đề khác nhé',
        ],
        'suggested_action': null,
        'memory_proposal': null,
        'provider_badge': 'MindCheck • Thư giãn & CBT',
      };
    }

    if (const ['ngu', 'met', 'ap luc', 'thi', 'lo au', 'kiet suc', 'stress', 'buon', 'deadline']
        .any((w) => unaccented.contains(w))) {
      final isExam = const ['thi', 'deadline', 'mon hoc', 'diem']
          .any((w) => unaccented.contains(w));
      final topic = isExam ? 'Học tập & Cảm xúc' : 'Tâm sự & Đồng hành';
      return {
        'reply': isExam
            ? 'Cảm ơn $uPro đã chia sẻ với $aiPro. $memReminder'
                'Khi lịch học và thi cử dồn dập, tâm trí rất dễ căng cứng khiến giấc ngủ chập chờn. '
                '${aiPro.capitalizeFirst()} có thể cùng $uPro chia nhỏ việc ôn bài theo chặng 25 phút, hoặc mời $uPro thử bài sàng lọc tự nguyện 2 phút nhé?'
            : 'Cảm ơn $uPro đã mở lòng với $aiPro. $memReminder'
                'Khi cơ thể mệt mỏi hoặc căng thẳng kéo dài, mọi việc nhỏ cũng dễ trở nên nặng nề hơn. '
                '${uPro.capitalizeFirst()} muốn kể rõ hơn điều đang làm $uPro mệt nhất không?',
        'topic_label': topic,
        'quick_replies': [
          'Kể thêm về điều đang làm mình mệt',
          'Gợi ý cách ngủ ngon hơn tối nay',
          'Không, mình ổn rồi',
        ],
        'suggested_action': 'suggest_screening',
        'memory_proposal': {
          'proposal_id': 'prop_${DateTime.now().millisecondsSinceEpoch}',
          'candidate_text': isExam
              ? 'Đang gặp áp lực học tập/thi cử và cần cải thiện giấc ngủ.'
              : 'Đang cảm thấy mệt mỏi, căng thẳng và cần cân bằng lại giấc ngủ.',
        },
        'provider_badge': 'MindCheck • $topic',
      };
    }

    return {
      'reply':
          '${aiPro.capitalizeFirst()} (${pref.nickname}) đang lắng nghe $uPro đây! $memReminder'
          '${uPro.capitalizeFirst()} cứ kể thêm hoặc hỏi $aiPro bất kỳ chủ đề nào — từ kế hoạch học tập, mẹo sống sinh viên, giải trí, sự thật thú vị cho tới chuyện tâm sự hằng ngày nhé!',
      'topic_label': 'Người bạn Đồng hành',
      'quick_replies': [
        'Kể một sự thật thú vị giúp mình đỡ chán',
        'Giúp mình lên kế hoạch học tập tuần này',
        'Mình muốn tâm sự chuyện cá nhân',
      ],
      'suggested_action': null,
      'memory_proposal': null,
      'provider_badge': 'MindCheck • Người bạn Đồng hành',
    };
  }

  /// Đồng bộ nền không chặn UI (Optimistic Background Sync) với máy chủ Contabo FastAPI
  Future<void> syncBackgroundPost(
    String path,
    Map<String, dynamic> data, {
    required BackendEnvironment env,
    required String customContaboUrl,
    Map<String, String>? headers,
  }) async {
    if (_shouldSkipRemote(env)) return;
    _syncBaseUrl(env, customContaboUrl);
    try {
      await _dio.post(
        path,
        data: data,
        options: Options(headers: headers),
      );
    } catch (_) {}
  }

  Future<void> syncBackgroundPut(
    String path,
    Map<String, dynamic> data, {
    required BackendEnvironment env,
    required String customContaboUrl,
    Map<String, String>? headers,
  }) async {
    if (_shouldSkipRemote(env)) return;
    _syncBaseUrl(env, customContaboUrl);
    try {
      await _dio.put(
        path,
        data: data,
        options: Options(headers: headers),
      );
    } catch (_) {}
  }

  Future<void> syncBackgroundPatch(
    String path,
    Map<String, dynamic> data, {
    required BackendEnvironment env,
    required String customContaboUrl,
    Map<String, String>? headers,
  }) async {
    if (_shouldSkipRemote(env)) return;
    _syncBaseUrl(env, customContaboUrl);
    try {
      await _dio.patch(
        path,
        data: data,
        options: Options(headers: headers),
      );
    } catch (_) {}
  }

  Future<void> syncBackgroundDelete(
    String path, {
    required BackendEnvironment env,
    required String customContaboUrl,
    Map<String, String>? headers,
    Map<String, dynamic>? queryParameters,
  }) async {
    if (_shouldSkipRemote(env)) return;
    _syncBaseUrl(env, customContaboUrl);
    try {
      await _dio.delete(
        path,
        queryParameters: queryParameters,
        options: Options(headers: headers),
      );
    } catch (_) {}
  }
}

extension _CapFirst on String {
  String capitalizeFirst() {
    if (isEmpty) return this;
    return '${this[0].toUpperCase()}${substring(1)}';
  }
}
