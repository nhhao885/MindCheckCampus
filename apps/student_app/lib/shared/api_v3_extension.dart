part of 'api_service.dart';

typedef ApiJsonMap = Map<String, dynamic>;

extension MindCheckApiV3 on MindCheckApiService {
  Future<ApiJsonMap?> unifiedLogin({
    required String identifier,
    required String password,
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return null;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final resp = await _dio.post(
        '/auth/unified-login',
        data: {'identifier': identifier.trim(), 'password': password},
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        return ApiJsonMap.from(resp.data as Map);
      }
    } catch (_) {}
    return null;
  }

  Future<ApiJsonMap?> updateEmergencyPreferenceOnServer({
    required String subjectId,
    required EmergencyShareMode shareMode,
    String emergencyContact = '',
    String? authToken,
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return null;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final resp = await _dio.put(
        '/me/emergency-preferences',
        options: Options(
          headers: _buildUserHeaders(authToken: authToken, subjectId: subjectId),
        ),
        data: {
          'subject_id': subjectId,
          'share_mode': shareMode.apiValue,
          'emergency_contact': emergencyContact.trim(),
        },
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        return ApiJsonMap.from(resp.data as Map);
      }
    } catch (_) {}
    return null;
  }

  Future<CrisisAlertModel?> createCrisisAlertOnServer({
    required String subjectId,
    required String source,
    required CrisisRiskLevel riskLevel,
    required EmergencyShareMode shareMode,
    required String summaryReason,
    required String faculty,
    required String academicYear,
    String? contactInfo,
    String? authToken,
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return null;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final resp = await _dio.post(
        '/crisis-alerts',
        options: Options(
          headers: _buildUserHeaders(authToken: authToken, subjectId: subjectId),
        ),
        data: {
          'subject_id': subjectId,
          'source': source,
          'risk_level': riskLevel.apiValue,
          'share_mode': shareMode.apiValue,
          'summary_reason': summaryReason.trim(),
          'faculty': faculty,
          'academic_year': academicYear,
          if (shareMode == EmergencyShareMode.identifiedEmergency &&
              contactInfo != null &&
              contactInfo.trim().isNotEmpty)
            'contact_info': contactInfo.trim(),
        },
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        return CrisisAlertModel.fromJson(ApiJsonMap.from(resp.data as Map));
      }
    } catch (_) {}
    return null;
  }

  Future<List<CrisisAlertModel>?> fetchStaffCrisisAlerts({
    required String counselorId,
    String? statusFilter,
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
        '/staff/crisis-alerts',
        queryParameters: {
          'counselor_id': counselorId,
          if (statusFilter != null && statusFilter.isNotEmpty)
            'status': statusFilter,
        },
        options: Options(headers: headers),
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        final items = (resp.data as Map)['items'] as List<dynamic>? ?? const [];
        return items
            .whereType()
            .map((e) => CrisisAlertModel.fromJson(ApiJsonMap.from(e)))
            .toList();
      }
    } catch (_) {}
    return null;
  }

  Future<CrisisAlertModel?> patchStaffCrisisAlert({
    required String alertId,
    required String counselorId,
    required CrisisAlertStatus status,
    String? counselorNote,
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
      final resp = await _dio.patch(
        '/staff/crisis-alerts/$alertId',
        queryParameters: {'counselor_id': counselorId},
        options: Options(headers: headers),
        data: {
          'status': status.apiValue,
          if (counselorNote != null) 'counselor_note': counselorNote.trim(),
        },
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        return CrisisAlertModel.fromJson(ApiJsonMap.from(resp.data as Map));
      }
    } catch (_) {}
    return null;
  }

  Future<List<ChatSessionModel>?> fetchStudentChatSessions({
    required String subjectId,
    String? authToken,
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return null;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final resp = await _dio.get(
        '/chats',
        options: Options(
          headers: _buildUserHeaders(authToken: authToken, subjectId: subjectId),
        ),
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        final items = (resp.data as Map)['items'] as List<dynamic>? ?? const [];
        return items
            .whereType()
            .map((e) => ChatSessionModel.fromJson(ApiJsonMap.from(e)))
            .toList();
      }
    } catch (_) {}
    return null;
  }

  Future<List<ChatMessageModel>?> fetchStudentChatMessages({
    required String chatId,
    required String subjectId,
    String? authToken,
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return null;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final resp = await _dio.get(
        '/chats/$chatId/messages',
        options: Options(
          headers: _buildUserHeaders(authToken: authToken, subjectId: subjectId),
        ),
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        final items = (resp.data as Map)['items'] as List<dynamic>? ?? const [];
        final result = <ChatMessageModel>[];
        for (final raw in items.whereType()) {
          final m = ApiJsonMap.from(raw);
          final created = DateTime.tryParse(m['created_at']?.toString() ?? '') ??
              DateTime.now();
          final msgId = m['message_id']?.toString() ?? '';
          final userText = m['user_text']?.toString() ?? '';
          final aiReply = m['assistant_reply']?.toString() ?? '';
          final qrRaw = m['quick_replies'] as List<dynamic>? ?? const [];
          if (userText.isNotEmpty) {
            result.add(
              ChatMessageModel(
                messageId: '${msgId}_u',
                sessionId: chatId,
                role: 'user',
                text: userText,
                state: 'delivered',
                createdAt: created,
              ),
            );
          }
          if (aiReply.isNotEmpty) {
            final rawSp = m['schedule_proposals'] as List<dynamic>? ?? const [];
            final rawSn = m['soft_nudge'];
            result.add(
              ChatMessageModel(
                messageId: '${msgId}_a',
                sessionId: chatId,
                role: 'assistant',
                text: aiReply,
                state: 'delivered',
                quickReplies: qrRaw.map((e) => e.toString()).toList(),
                suggestedAction: m['suggested_action']?.toString(),
                scheduleProposals: rawSp
                    .whereType<Map>()
                    .map((e) => ScheduleProposalModel.fromJson(ApiJsonMap.from(e)))
                    .toList(),
                crisisTriggered: m['crisis_triggered'] == true,
                softNudge: rawSn is Map
                    ? SoftNudgeModel.fromJson(ApiJsonMap.from(rawSn))
                    : null,
                latencyMs: (m['latency_ms'] as num?)?.toDouble(),
                llmProviderUsed: m['llm_provider_used']?.toString(),
                providerBadge: m['provider_badge']?.toString() ?? 'MindCheck • Đồng hành',
                createdAt: created.add(const Duration(seconds: 2)),
              ),
            );
          }
        }
        return result;
      }
    } catch (_) {}
    return null;
  }
}