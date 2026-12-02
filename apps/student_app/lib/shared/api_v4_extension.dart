part of 'api_service.dart';

extension MindCheckApiV4 on MindCheckApiService {
  Future<PassiveMoodAssessmentModel?> fetchLatestPassiveAssessment({
    required String subjectId,
    String? authToken,
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return null;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final resp = await _dio.get(
        '/student/passive-assessment/latest',
        options: Options(
          headers: _buildUserHeaders(authToken: authToken, subjectId: subjectId),
        ),
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        return PassiveMoodAssessmentModel.fromJson(
          ApiJsonMap.from(resp.data as Map),
        );
      }
    } catch (_) {}
    return null;
  }

  Future<ScheduleCheckinGreetingModel?> fetchScheduleCheckinGreeting({
    required String subjectId,
    String? authToken,
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return null;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final resp = await _dio.get(
        '/student/checkin-greeting',
        options: Options(
          headers: _buildUserHeaders(authToken: authToken, subjectId: subjectId),
        ),
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        return ScheduleCheckinGreetingModel.fromJson(
          ApiJsonMap.from(resp.data as Map),
        );
      }
    } catch (_) {}
    return null;
  }

  Future<CalendarStatusModel?> fetchCalendarStatus({
    required String subjectId,
    String? authToken,
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return null;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final resp = await _dio.get(
        '/calendar/status',
        options: Options(
          headers: _buildUserHeaders(authToken: authToken, subjectId: subjectId),
        ),
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        return CalendarStatusModel.fromJson(ApiJsonMap.from(resp.data as Map));
      }
    } catch (_) {}
    return null;
  }

  Future<ApiJsonMap?> fetchCalendarAuthUrl({
    required String subjectId,
    String? authToken,
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return null;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final resp = await _dio.get(
        '/calendar/auth-url',
        options: Options(
          headers: _buildUserHeaders(authToken: authToken, subjectId: subjectId),
        ),
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        return ApiJsonMap.from(resp.data as Map);
      }
    } catch (_) {}
    return null;
  }

  Future<bool> disconnectCalendarOnServer({
    required String subjectId,
    String? authToken,
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return false;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final resp = await _dio.delete(
        '/calendar/disconnect',
        options: Options(
          headers: _buildUserHeaders(authToken: authToken, subjectId: subjectId),
        ),
      );
      return resp.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<List<StudentScheduleEventModel>?> fetchUpcomingScheduleEvents({
    required String subjectId,
    String? authToken,
    int days = 14,
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return null;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final resp = await _dio.get(
        '/calendar/events/upcoming',
        queryParameters: {'days': days},
        options: Options(
          headers: _buildUserHeaders(authToken: authToken, subjectId: subjectId),
        ),
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        final items = (resp.data as Map)['items'] as List<dynamic>? ?? const [];
        return items
            .whereType<Map>()
            .map((e) => StudentScheduleEventModel.fromJson(ApiJsonMap.from(e)))
            .toList();
      }
    } catch (_) {}
    return null;
  }

  Future<StudentScheduleEventModel?> createCalendarEventOnServer({
    required String subjectId,
    required ScheduleProposalModel proposal,
    String? consentId,
    String? authToken,
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return null;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final resp = await _dio.post(
        '/calendar/events',
        options: Options(
          headers: _buildUserHeaders(authToken: authToken, subjectId: subjectId),
        ),
        data: {
          'proposal_id': proposal.proposalId,
          'title': proposal.title,
          'category': proposal.category,
          'start_time': proposal.startTime,
          'end_time': proposal.endTime,
          'reminder_minutes': proposal.reminderMinutes,
          'notes': proposal.notes,
          if (consentId != null && consentId.isNotEmpty)
            'consent_id': consentId,
        },
      );
      if (resp.statusCode == 200 && resp.data is Map) {
        return StudentScheduleEventModel.fromJson(
          ApiJsonMap.from(resp.data as Map),
        );
      }
    } catch (_) {}
    return null;
  }

  Future<bool> deleteCalendarEventOnServer({
    required String eventId,
    required String subjectId,
    String? authToken,
    required BackendEnvironment env,
    required String customContaboUrl,
  }) async {
    if (_shouldSkipRemote(env)) return false;
    _syncBaseUrl(env, customContaboUrl);
    try {
      final resp = await _dio.delete(
        '/calendar/events/$eventId',
        options: Options(
          headers: _buildUserHeaders(authToken: authToken, subjectId: subjectId),
        ),
      );
      return resp.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
