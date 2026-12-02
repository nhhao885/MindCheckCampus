part of 'state_provider.dart';

class UnifiedLoginOutcome {
  final bool success;
  final ActorRole? role;
  final String message;

  const UnifiedLoginOutcome({
    required this.success,
    this.role,
    required this.message,
  });
}

extension MindCheckNotifierV3 on MindCheckNotifier {
  static const String _kEmergencyShareMode = 'mc_emergency_share_mode';
  static const String _kEmergencyContact = 'mc_emergency_contact';
  static const String _kCrisisAlerts = 'mc_crisis_alerts';

  Future<void> restoreV3State() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final rawMode = prefs.getString(_kEmergencyShareMode);
    final rawContact = prefs.getString(_kEmergencyContact);
    final savedAlerts = prefs
        .getJsonList(_kCrisisAlerts)
        .map(CrisisAlertModel.fromJson)
        .toList();
    if (rawMode == null && rawContact == null && savedAlerts.isEmpty) return;
    _setState(
      _currentState.copyWith(
        emergencyShareMode: EmergencyShareModeX.fromApi(rawMode),
        emergencyContactInfo: rawContact ?? _currentState.emergencyContactInfo,
        crisisAlerts: savedAlerts.isNotEmpty
            ? savedAlerts
            : _currentState.crisisAlerts,
      ),
    );
  }

  Future<void> _persistV3State() async {
    if (!mounted) return;
    final snap = _currentState;
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    await prefs.setString(_kEmergencyShareMode, snap.emergencyShareMode.apiValue);
    await prefs.setString(_kEmergencyContact, snap.emergencyContactInfo);
    await prefs.setJsonList(
      _kCrisisAlerts,
      snap.crisisAlerts.map((e) => e.toJson()).toList(),
    );
  }

  Future<UnifiedLoginOutcome> unifiedLogin({
    required String identifier,
    required String password,
  }) async {
    final cleanId = identifier.trim();
    final cleanPw = password.trim();
    if (cleanId.isEmpty || cleanPw.isEmpty) {
      return const UnifiedLoginOutcome(
        success: false,
        message: 'Vui lòng nhập tài khoản (Email sinh viên / Mã nhân sự) và mật khẩu.',
      );
    }

    final serverRes = await _api.unifiedLogin(
      identifier: cleanId,
      password: cleanPw,
      env: _currentState.backendEnv,
      customContaboUrl: _currentState.contaboBaseUrl,
    );
    if (!mounted) {
      return const UnifiedLoginOutcome(success: false, message: 'Phiên đã đóng.');
    }

    if (serverRes != null) {
      final accountType = serverRes['account_type']?.toString() ?? 'student';
      final token = serverRes['access_token']?.toString() ?? '';

      if (accountType == 'staff') {
        final staffId = serverRes['staff_id']?.toString() ?? cleanId;
        final rawRole = serverRes['role']?.toString() ?? 'ctsv';
        final resolvedRole = ActorRoleMeta.fromApiRole(rawRole, staffId: staffId);
        final updatedTokens = Map<String, String>.from(_currentState.staffTokens);
        updatedTokens[staffId] = token;
        _setState(
          _currentState.copyWith(
            staffTokens: updatedTokens,
            authenticatedStaffId: staffId,
            authenticatedStaffRole: resolvedRole,
            isStaffDemoSwitchEnabled: false,
          ),
        );
        recordAuditEvent(
          actor: staffId,
          action: 'UNIFIED_LOGIN (${resolvedRole.canonicalRoleKey})',
          target: 'AuthGate',
          result: 'SUCCESS',
        );
        return UnifiedLoginOutcome(
          success: true,
          role: resolvedRole,
          message: 'Đăng nhập thành công (${resolvedRole.displayNameVi}).',
        );
      }

      final onboardingDone = serverRes['onboarding_completed'] == true;
      final shareMode = EmergencyShareModeX.fromApi(
        serverRes['emergency_share_mode']?.toString(),
      );
      _setState(
        _currentState.copyWith(
          clearStaffSession: true,
          userId: serverRes['user_id']?.toString() ?? 'usr_student',
          userEmail: serverRes['email']?.toString() ?? cleanId,
          subjectId: serverRes['subject_id']?.toString() ??
              _currentState.subjectId ??
              'sub_${_uuid.v4().substring(0, 8)}',
          authToken: token,
          userFaculty: serverRes['faculty']?.toString() ?? _currentState.userFaculty,
          userAcademicYear: serverRes['academic_year']?.toString() ??
              _currentState.userAcademicYear,
          isLinkedAccount: true,
          hasAcceptedPrivacy: onboardingDone,
          emergencyShareMode: shareMode,
          emergencyContactInfo: serverRes['emergency_contact']?.toString() ?? '',
        ),
      );
      await _persistState();
      await _persistV3State();
      await hydrateStudentDataFromServer();
      return UnifiedLoginOutcome(
        success: true,
        role: ActorRole.student,
        message: onboardingDone
            ? 'Chào mừng bạn quay lại Rù Rì!'
            : 'Đăng nhập thành công. Hãy hoàn tất thiết lập quyền riêng tư để bắt đầu.',
      );
    }

    final matchedStaff = _currentState.staffDirectory
        .where((s) => s.staffId.toLowerCase() == cleanId.toLowerCase())
        .firstOrNull;
    if (matchedStaff != null) {
      if (!matchedStaff.isActive) {
        return const UnifiedLoginOutcome(
          success: false,
          message: 'Tài khoản nhân sự này đang bị tạm khóa.',
        );
      }
      if (cleanPw.length < 4) {
        return const UnifiedLoginOutcome(
          success: false,
          message: 'Mật khẩu nhân sự phải từ 4 ký tự trở lên.',
        );
      }
      final ok = await loginStaffMember(matchedStaff.staffId, cleanPw);
      if (ok) {
        final r = _currentState.authenticatedStaffRole ?? ActorRole.ctsv;
        return UnifiedLoginOutcome(
          success: true,
          role: r,
          message: 'Đăng nhập thành công (${r.displayNameVi}).',
        );
      }
      return const UnifiedLoginOutcome(
        success: false,
        message: 'Không thể xác thực tài khoản nhân sự.',
      );
    }

    if (MindCheckApiService.isValidEmail(cleanId) && cleanPw.length >= 6) {
      final isReturningLocal =
          _currentState.userEmail?.toLowerCase() == cleanId.toLowerCase();
      _setState(
        _currentState.copyWith(
          clearStaffSession: true,
          userId: _currentState.userId ?? 'usr_${_uuid.v4().substring(0, 6)}',
          userEmail: cleanId,
          subjectId: _currentState.subjectId ?? 'sub_${_uuid.v4().substring(0, 8)}',
          isLinkedAccount: true,
          hasAcceptedPrivacy:
              isReturningLocal ? _currentState.hasAcceptedPrivacy : false,
        ),
      );
      await _persistState();
      return const UnifiedLoginOutcome(
        success: true,
        role: ActorRole.student,
        message: 'Đăng nhập Sinh viên thành công (chế độ cục bộ).',
      );
    }

    return const UnifiedLoginOutcome(
      success: false,
      message:
          'Sai thông tin đăng nhập. Hãy kiểm tra lại Email/Mã nhân sự và mật khẩu (tối thiểu 6 ký tự).',
    );
  }

  Future<UnifiedLoginOutcome> signupStudentForGate({
    required String email,
    required String password,
    String fullName = '',
    String faculty = 'CNTT',
    String academicYear = 'Nam_2',
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (!MindCheckApiService.isValidEmail(cleanEmail)) {
      return const UnifiedLoginOutcome(
        success: false,
        message: 'Email sinh viên không đúng định dạng.',
      );
    }
    if (password.trim().length < 6) {
      return const UnifiedLoginOutcome(
        success: false,
        message: 'Mật khẩu phải có ít nhất 6 ký tự.',
      );
    }

    final serverData = await _api.signupStudent(
      email: cleanEmail,
      password: password.trim(),
      fullName: fullName.trim(),
      faculty: faculty,
      academicYear: academicYear,
      env: _currentState.backendEnv,
      customContaboUrl: _currentState.contaboBaseUrl,
    );
    if (!mounted) {
      return const UnifiedLoginOutcome(success: false, message: 'Phiên đã đóng.');
    }

    final uid = serverData?['user_id']?.toString() ?? 'usr_${_uuid.v4().substring(0, 6)}';
    final subj = serverData?['subject_id']?.toString() ?? 'sub_$uid';
    final tok = serverData?['access_token']?.toString();

    _setState(
      _currentState.copyWith(
        clearStaffSession: true,
        userId: uid,
        userEmail: cleanEmail,
        subjectId: subj,
        authToken: tok,
        userFaculty: faculty,
        userAcademicYear: academicYear,
        isLinkedAccount: true,
        hasAcceptedPrivacy: false,
      ),
    );
    await _persistState();
    return const UnifiedLoginOutcome(
      success: true,
      role: ActorRole.student,
      message: 'Tạo tài khoản thành công! Hãy hoàn tất bước thiết lập ban đầu.',
    );
  }

  void enterAnonymousGuestOnboarding() {
    final newGuestId = 'guest_${_uuid.v4().substring(0, 6)}';
    final newSubjectId = 'sub_guest_${_uuid.v4().substring(0, 8)}';
    final freshSessionId = 'chat_${_uuid.v4().substring(0, 8)}';
    final pref = _currentState.companionPref;
    final aiCap = pref.aiPronoun.isEmpty
        ? 'Mình'
        : '${pref.aiPronoun[0].toUpperCase()}${pref.aiPronoun.substring(1)}';
    _setState(
      _currentState.copyWith(
        clearStaffSession: true,
        clearAuth: true,
        isLinkedAccount: false,
        guestId: newGuestId,
        subjectId: newSubjectId,
        hasAcceptedPrivacy: false,
        chatSessions: [
          ChatSessionModel(
            sessionId: freshSessionId,
            title: 'Cuộc trò chuyện đồng hành #1',
            startedAt: DateTime.now(),
          ),
        ],
        activeChatSessionId: freshSessionId,
        messages: [
          ChatMessageModel(
            messageId: 'msg_welcome',
            sessionId: freshSessionId,
            role: 'assistant',
            text:
                'Chào ${pref.userPronoun}! $aiCap là ${pref.nickname} — ${pref.userPronoun} có thể hỏi $aiCap bất cứ chủ đề nào (học tập, đời sống, giải trí) hoặc chia sẻ tâm sự hằng ngày nhé!',
            quickReplies: const [
              'Kể một sự thật thú vị giúp mình đỡ chán',
              'Mình đang lo thi cuối kỳ',
              'Gợi ý sách hoặc phim hay cho cuối tuần',
            ],
            createdAt: DateTime.now(),
          ),
        ],
      ),
    );
  }

  Future<void> completeStudentOnboarding({
    required EmergencyShareMode emergencyShareMode,
    String emergencyContact = '',
  }) async {
    var subj = _currentState.subjectId ??
        _currentState.guestId ??
        'sub_${_uuid.v4().substring(0, 8)}';
    var activeGuestId = _currentState.guestId;
    var activeAuthToken = _currentState.authToken;

    if (_currentState.userId == null) {
      final serverGuest = await _api.createGuestSessionOnServer(
        env: _currentState.backendEnv,
        customContaboUrl: _currentState.contaboBaseUrl,
      );
      if (mounted && serverGuest != null) {
        activeGuestId = serverGuest['guest_id']?.toString() ?? activeGuestId;
        subj = serverGuest['subject_id']?.toString() ?? subj;
        activeAuthToken =
            (serverGuest['session_token'] ?? serverGuest['access_token'])
                    ?.toString() ??
                activeAuthToken;
      }
    }

    final now = DateTime.now();
    final privacyConsent = ConsentRecord(
      consentId: 'con_${_uuid.v4().substring(0, 6)}',
      purpose: 'privacy_policy',
      decision: 'accepted',
      timestamp: now,
    );
    final crisisConsent = ConsentRecord(
      consentId: 'con_${_uuid.v4().substring(0, 6)}',
      purpose: 'crisis_escalation',
      decision: 'accepted',
      timestamp: now,
    );

    _setState(
      _currentState.copyWith(
        guestId: activeGuestId,
        subjectId: subj,
        authToken: activeAuthToken,
        hasAcceptedPrivacy: true,
        emergencyShareMode: emergencyShareMode,
        emergencyContactInfo:
            emergencyShareMode == EmergencyShareMode.identifiedEmergency
                ? emergencyContact.trim()
                : '',
        consents: [..._currentState.consents, privacyConsent, crisisConsent],
      ),
    );
    await _persistState();
    await _persistV3State();

    await _api.createConsentOnServer(
      subjectId: subj,
      purpose: 'privacy_policy',
      decision: 'accepted',
      authToken: activeAuthToken,
      env: _currentState.backendEnv,
      customContaboUrl: _currentState.contaboBaseUrl,
    );
    await _api.updateEmergencyPreferenceOnServer(
      subjectId: subj,
      shareMode: emergencyShareMode,
      emergencyContact: emergencyContact,
      authToken: activeAuthToken,
      env: _currentState.backendEnv,
      customContaboUrl: _currentState.contaboBaseUrl,
    );
  }

  Future<void> updateEmergencyPreference({
    required EmergencyShareMode shareMode,
    String emergencyContact = '',
  }) async {
    final cleanContact = shareMode == EmergencyShareMode.identifiedEmergency
        ? emergencyContact.trim()
        : '';
    _setState(
      _currentState.copyWith(
        emergencyShareMode: shareMode,
        emergencyContactInfo: cleanContact,
      ),
    );
    await _persistV3State();
    await _api.updateEmergencyPreferenceOnServer(
      subjectId: _effectiveSubjectId,
      shareMode: shareMode,
      emergencyContact: cleanContact,
      authToken: _currentState.authToken,
      env: _currentState.backendEnv,
      customContaboUrl: _currentState.contaboBaseUrl,
    );
  }

  Future<CrisisAlertModel> triggerCrisisEscalation({
    required String source,
    required CrisisRiskLevel riskLevel,
    required String summaryReason,
  }) async {
    final shareMode = _currentState.emergencyShareMode;
    final contact = shareMode == EmergencyShareMode.identifiedEmergency
        ? (_currentState.emergencyContactInfo.isNotEmpty
            ? _currentState.emergencyContactInfo
            : _currentState.userEmail)
        : null;

    final localAlert = CrisisAlertModel(
      alertId: 'crs_${_uuid.v4().substring(0, 6)}',
      caseCode: 'CR-${_uuid.v4().substring(0, 6).toUpperCase()}',
      source: source,
      riskLevel: riskLevel,
      shareMode: shareMode,
      status: CrisisAlertStatus.open,
      faculty: _currentState.userFaculty,
      academicYear: _currentState.userAcademicYear,
      summaryReason: summaryReason,
      contactInfo: contact,
      createdAt: DateTime.now(),
    );

    _setState(
      _currentState.copyWith(
        crisisAlerts: [localAlert, ..._currentState.crisisAlerts],
      ),
    );
    await _persistV3State();

    final serverAlert = await _api.createCrisisAlertOnServer(
      subjectId: _effectiveSubjectId,
      source: source,
      riskLevel: riskLevel,
      shareMode: shareMode,
      summaryReason: summaryReason,
      faculty: _currentState.userFaculty,
      academicYear: _currentState.userAcademicYear,
      contactInfo: contact,
      authToken: _currentState.authToken,
      env: _currentState.backendEnv,
      customContaboUrl: _currentState.contaboBaseUrl,
    );

    if (mounted && serverAlert != null) {
      _setState(
        _currentState.copyWith(
          crisisAlerts: _currentState.crisisAlerts
              .map((a) => a.alertId == localAlert.alertId ? serverAlert : a)
              .toList(),
        ),
      );
      await _persistV3State();
      return serverAlert;
    }
    return localAlert;
  }

  Future<void> refreshCrisisAlerts({required String counselorId}) async {
    final items = await _api.fetchStaffCrisisAlerts(
      counselorId: counselorId,
      staffToken: _currentState.staffTokens[counselorId],
      env: _currentState.backendEnv,
      customContaboUrl: _currentState.contaboBaseUrl,
    );
    if (!mounted || items == null) return;
    final merged = <String, CrisisAlertModel>{
      for (final a in _currentState.crisisAlerts) a.alertId: a,
      for (final a in items) a.alertId: a,
    };
    final sorted = merged.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _setState(_currentState.copyWith(crisisAlerts: sorted));
    await _persistV3State();
  }

  Future<bool> updateCrisisAlertStatus({
    required String alertId,
    required String counselorId,
    required CrisisAlertStatus nextStatus,
    String? counselorNote,
  }) async {
    final target = _currentState.crisisAlerts
        .where((a) => a.alertId == alertId)
        .firstOrNull;
    if (target == null) return false;
    if (target.assignedCounselorId != null &&
        target.assignedCounselorId!.isNotEmpty &&
        target.assignedCounselorId != counselorId) {
      recordAuditEvent(
        actor: counselorId,
        action: 'UPDATE_CRISIS_ALERT_DENIED',
        target: alertId,
        result: 'DENIED_CROSS_COUNSELOR',
      );
      return false;
    }

    _setState(
      _currentState.copyWith(
        crisisAlerts: _currentState.crisisAlerts
            .map((a) => a.alertId == alertId
                ? a.copyWith(
                    status: nextStatus,
                    assignedCounselorId: counselorId,
                    counselorNote: counselorNote ?? a.counselorNote,
                    updatedAt: DateTime.now(),
                  )
                : a)
            .toList(),
      ),
    );
    recordAuditEvent(
      actor: counselorId,
      action: 'UPDATE_CRISIS_ALERT (${target.caseCode} -> ${nextStatus.apiValue})',
      target: alertId,
      result: 'SUCCESS',
    );
    await _persistV3State();

    await _api.patchStaffCrisisAlert(
      alertId: alertId,
      counselorId: counselorId,
      status: nextStatus,
      counselorNote: counselorNote,
      staffToken: _currentState.staffTokens[counselorId],
      env: _currentState.backendEnv,
      customContaboUrl: _currentState.contaboBaseUrl,
    );
    return true;
  }

  Future<void> logoutAnyActor() async {
    if (_currentState.authenticatedStaffRole != null) {
      logoutStaffMember();
      return;
    }
    final freshSessionId = 'chat_${_uuid.v4().substring(0, 6)}';
    _setState(
      _currentState.copyWith(
        clearAuth: true,
        clearStaffSession: true,
        clearServerAnalytics: true,
        isLinkedAccount: false,
        hasAcceptedPrivacy: false,
        memories: const [],
        moodEntries: const [],
        screeningHistory: const [],
        bookings: const [],
        crisisAlerts: const [],
        upcomingScheduleEvents: const [],
        calendarStatus: const CalendarStatusModel(),
        clearPassiveAssessment: true,
        clearCheckinGreeting: true,
        activeCrisisBanner: false,
        clearActiveCrisisAlert: true,
        chatSessions: [
          ChatSessionModel(
            sessionId: freshSessionId,
            title: 'Cuộc trò chuyện mới',
            startedAt: DateTime.now(),
          ),
        ],
        activeChatSessionId: freshSessionId,
        messages: [
          ChatMessageModel(
            messageId: 'msg_welcome',
            sessionId: freshSessionId,
            role: 'assistant',
            text:
                'Chào bạn! Mình là Rù Rì — bạn có thể hỏi mình bất cứ chủ đề nào (học tập, lập trình, đời sống, giải trí) hoặc chia sẻ tâm sự hằng ngày nhé!',
            quickReplies: const [
              'Giúp mình lên kế hoạch học tập tuần này',
              'Mình muốn tâm sự chuyện cá nhân',
              'Gợi ý sách hoặc phim hay cho cuối tuần',
            ],
            createdAt: DateTime.now(),
          ),
        ],
      ),
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('mc_auth_token');
    await prefs.remove('mc_user_id');
    await prefs.remove('mc_user_email');
    await prefs.remove('mc_has_accepted_privacy');
  }
}