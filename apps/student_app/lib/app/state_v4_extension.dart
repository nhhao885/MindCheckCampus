part of 'state_provider.dart';

extension MindCheckNotifierV4 on MindCheckNotifier {
  static const String _kPassiveAssessment = 'mc_passive_assessment_v4';
  static const String _kUpcomingEvents = 'mc_upcoming_events_v4';
  static const String _kCalendarStatus = 'mc_calendar_status_v4';

  Future<void> restoreV4State() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final rawPa = prefs.getJsonMap(_kPassiveAssessment);
    final rawStatus = prefs.getJsonMap(_kCalendarStatus);
    final rawEvents = prefs
        .getJsonList(_kUpcomingEvents)
        .map(StudentScheduleEventModel.fromJson)
        .toList();
    if (rawPa == null && rawStatus == null && rawEvents.isEmpty) return;
    _setState(
      _currentState.copyWith(
        passiveAssessment: rawPa != null
            ? PassiveMoodAssessmentModel.fromJson(rawPa)
            : _currentState.passiveAssessment,
        calendarStatus: rawStatus != null
            ? CalendarStatusModel.fromJson(rawStatus)
            : _currentState.calendarStatus,
        upcomingScheduleEvents: rawEvents.isNotEmpty
            ? rawEvents
            : _currentState.upcomingScheduleEvents,
      ),
    );
  }

  Future<void> _persistV4State() async {
    if (!mounted) return;
    final snap = _currentState;
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    if (snap.passiveAssessment != null) {
      await prefs.setJsonMap(
        _kPassiveAssessment,
        snap.passiveAssessment!.toJson(),
      );
    }
    await prefs.setJsonMap(_kCalendarStatus, snap.calendarStatus.toJson());
    await prefs.setJsonList(
      _kUpcomingEvents,
      snap.upcomingScheduleEvents.map((e) => e.toJson()).toList(),
    );
  }

  Future<void> hydrateV4StudentFeatures() async {
    await Future.wait([
      refreshPassiveAssessment(),
      refreshCalendarAndEvents(),
      refreshCheckinGreeting(),
    ]);
  }

  Future<void> refreshPassiveAssessment() async {
    if (!mounted) return;
    final res = await _api.fetchLatestPassiveAssessment(
      subjectId: _effectiveSubjectId,
      authToken: _currentState.authToken,
      env: _currentState.backendEnv,
      customContaboUrl: _currentState.contaboBaseUrl,
    );
    if (!mounted || res == null) return;
    _setState(_currentState.copyWith(passiveAssessment: res));
    await _persistV4State();
  }

  Future<void> refreshCheckinGreeting() async {
    if (!mounted) return;
    final res = await _api.fetchScheduleCheckinGreeting(
      subjectId: _effectiveSubjectId,
      authToken: _currentState.authToken,
      env: _currentState.backendEnv,
      customContaboUrl: _currentState.contaboBaseUrl,
    );
    if (!mounted || res == null) return;
    _setState(_currentState.copyWith(checkinGreeting: res));
  }

  Future<void> refreshCalendarAndEvents() async {
    if (!mounted) return;
    final status = await _api.fetchCalendarStatus(
      subjectId: _effectiveSubjectId,
      authToken: _currentState.authToken,
      env: _currentState.backendEnv,
      customContaboUrl: _currentState.contaboBaseUrl,
    );
    if (!mounted) return;
    final events = await _api.fetchUpcomingScheduleEvents(
      subjectId: _effectiveSubjectId,
      authToken: _currentState.authToken,
      env: _currentState.backendEnv,
      customContaboUrl: _currentState.contaboBaseUrl,
    );
    if (!mounted) return;
    _setState(
      _currentState.copyWith(
        calendarStatus: status ?? _currentState.calendarStatus,
        upcomingScheduleEvents: events ?? _currentState.upcomingScheduleEvents,
      ),
    );
    await _persistV4State();
  }

  Future<bool> toggleCalendarSyncConsent(bool enabled) async {
    final subj = _effectiveSubjectId;
    if (!enabled) {
      await _api.disconnectCalendarOnServer(
        subjectId: subj,
        authToken: _currentState.authToken,
        env: _currentState.backendEnv,
        customContaboUrl: _currentState.contaboBaseUrl,
      );
      if (!mounted) return false;
      final revokedRecord = ConsentRecord(
        consentId: 'con_${_uuid.v4().substring(0, 6)}',
        purpose: 'google_calendar_sync',
        decision: 'revoked',
        timestamp: DateTime.now(),
      );
      _setState(
        _currentState.copyWith(
          consents: [..._currentState.consents, revokedRecord],
          calendarStatus: _currentState.calendarStatus.copyWith(
            consentGranted: false,
            syncStatus: 'disconnected',
          ),
        ),
      );
      await _persistState();
      await _persistV4State();
      return true;
    }

    final serverCid = await _api.createConsentOnServer(
      subjectId: subj,
      purpose: 'google_calendar_sync',
      decision: 'accepted',
      authToken: _currentState.authToken,
      env: _currentState.backendEnv,
      customContaboUrl: _currentState.contaboBaseUrl,
    );
    if (!mounted) return false;
    final cid = serverCid ?? 'con_${_uuid.v4().substring(0, 6)}';
    final acceptedRecord = ConsentRecord(
      consentId: cid,
      purpose: 'google_calendar_sync',
      decision: 'accepted',
      timestamp: DateTime.now(),
    );
    _setState(
      _currentState.copyWith(
        consents: [..._currentState.consents, acceptedRecord],
        calendarStatus: _currentState.calendarStatus.copyWith(
          consentGranted: true,
          consentId: cid,
          syncStatus: _currentState.calendarStatus.calendarMode == 'sandbox'
              ? 'sandbox_active'
              : 'ready_to_connect',
        ),
      ),
    );
    await _persistState();
    await refreshCalendarAndEvents();
    return true;
  }

  Future<String?> requestGoogleCalendarConnectUrl() async {
    if (!_currentState.calendarStatus.consentGranted) {
      await toggleCalendarSyncConsent(true);
    }
    final res = await _api.fetchCalendarAuthUrl(
      subjectId: _effectiveSubjectId,
      authToken: _currentState.authToken,
      env: _currentState.backendEnv,
      customContaboUrl: _currentState.contaboBaseUrl,
    );
    if (!mounted || res == null) return null;
    await refreshCalendarAndEvents();
    return res['auth_url']?.toString();
  }

  Future<StudentScheduleEventModel?> confirmScheduleProposal({
    required String messageId,
    required ScheduleProposalModel editedProposal,
  }) async {
    String? consentId = _currentState.calendarStatus.consentId;
    if (!_currentState.calendarStatus.consentGranted || consentId == null) {
      consentId = await _api.createConsentOnServer(
        subjectId: _effectiveSubjectId,
        purpose: 'google_calendar_sync',
        decision: 'accepted',
        authToken: _currentState.authToken,
        env: _currentState.backendEnv,
        customContaboUrl: _currentState.contaboBaseUrl,
      );
      if (mounted && consentId != null) {
        _setState(
          _currentState.copyWith(
            consents: [
              ..._currentState.consents,
              ConsentRecord(
                consentId: consentId,
                purpose: 'google_calendar_sync',
                decision: 'accepted',
                timestamp: DateTime.now(),
              ),
            ],
            calendarStatus: _currentState.calendarStatus.copyWith(
              consentGranted: true,
              consentId: consentId,
            ),
          ),
        );
      }
    }

    final savedEvent = await _api.createCalendarEventOnServer(
      subjectId: _effectiveSubjectId,
      proposal: editedProposal,
      consentId: consentId,
      authToken: _currentState.authToken,
      env: _currentState.backendEnv,
      customContaboUrl: _currentState.contaboBaseUrl,
    );
    if (!mounted) return null;

    final effectiveEvent = savedEvent ??
        StudentScheduleEventModel(
          eventId: 'sch_local_${_uuid.v4().substring(0, 6)}',
          proposalId: editedProposal.proposalId,
          title: editedProposal.title,
          category: editedProposal.category,
          startTime: editedProposal.startTime,
          endTime: editedProposal.endTime,
          reminderMinutes: editedProposal.reminderMinutes,
          notes: editedProposal.notes,
          syncMode: 'sandbox',
          googleCalendarDeeplink:
              'https://calendar.google.com/calendar/render?action=TEMPLATE&text=${Uri.encodeComponent(editedProposal.title)}&ctz=Asia/Ho_Chi_Minh',
        );

    final updatedMessages = _currentState.messages.map((m) {
      if (m.messageId != messageId) return m;
      return m.copyWith(
        scheduleProposals: m.scheduleProposals
            .map(
              (p) => p.proposalId == editedProposal.proposalId
                  ? editedProposal.copyWith(
                      status: 'synced',
                      syncedDeeplink: effectiveEvent.googleCalendarDeeplink,
                    )
                  : p,
            )
            .toList(),
      );
    }).toList();

    final nextUpcoming = [
      effectiveEvent,
      ..._currentState.upcomingScheduleEvents
          .where((e) => e.eventId != effectiveEvent.eventId),
    ]..sort((a, b) => a.startTime.compareTo(b.startTime));

    _setState(
      _currentState.copyWith(
        messages: updatedMessages,
        upcomingScheduleEvents: nextUpcoming,
        calendarStatus: _currentState.calendarStatus.copyWith(
          consentGranted: true,
          upcomingEventsCount: nextUpcoming.length,
        ),
      ),
    );
    await _persistState();
    await _persistV4State();
    refreshCheckinGreeting();
    return effectiveEvent;
  }

  void dismissScheduleProposal({
    required String messageId,
    required String proposalId,
  }) {
    final updatedMessages = _currentState.messages.map((m) {
      if (m.messageId != messageId) return m;
      return m.copyWith(
        scheduleProposals: m.scheduleProposals
            .map(
              (p) => p.proposalId == proposalId
                  ? p.copyWith(status: 'dismissed')
                  : p,
            )
            .toList(),
      );
    }).toList();
    _setState(_currentState.copyWith(messages: updatedMessages));
    _persistState();
  }

  Future<void> deleteUpcomingScheduleEvent(String eventId) async {
    final nextList = _currentState.upcomingScheduleEvents
        .where((e) => e.eventId != eventId)
        .toList();
    _setState(
      _currentState.copyWith(
        upcomingScheduleEvents: nextList,
        calendarStatus: _currentState.calendarStatus.copyWith(
          upcomingEventsCount: nextList.length,
        ),
      ),
    );
    await _persistV4State();
    await _api.deleteCalendarEventOnServer(
      eventId: eventId,
      subjectId: _effectiveSubjectId,
      authToken: _currentState.authToken,
      env: _currentState.backendEnv,
      customContaboUrl: _currentState.contaboBaseUrl,
    );
    refreshCheckinGreeting();
  }

  void dismissActiveCrisisBanner() {
    _setState(_currentState.copyWith(activeCrisisBanner: false));
  }
}
