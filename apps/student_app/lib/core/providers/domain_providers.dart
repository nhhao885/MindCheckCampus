import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_models/models.dart';
import '../../app/state_provider.dart';

class AuthSessionSlice {
  final String? userId;
  final String? userEmail;
  final String? guestId;
  final bool hasAcceptedPrivacy;
  final String? authenticatedStaffId;
  final ActorRole? authenticatedStaffRole;
  final BackendEnvironment backendEnv;
  final String contaboBaseUrl;
  final String companionNickname;

  const AuthSessionSlice({
    required this.userId,
    required this.userEmail,
    required this.guestId,
    required this.hasAcceptedPrivacy,
    required this.authenticatedStaffId,
    required this.authenticatedStaffRole,
    required this.backendEnv,
    required this.contaboBaseUrl,
    required this.companionNickname,
  });

  bool get isStaffAuthenticated => authenticatedStaffRole != null;
  bool get isStudentAuthenticated =>
      !isStaffAuthenticated &&
      (userId != null || guestId != null || hasAcceptedPrivacy);
  ActorRole get activeRole => authenticatedStaffRole ?? ActorRole.student;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AuthSessionSlice &&
          userId == other.userId &&
          userEmail == other.userEmail &&
          guestId == other.guestId &&
          hasAcceptedPrivacy == other.hasAcceptedPrivacy &&
          authenticatedStaffId == other.authenticatedStaffId &&
          authenticatedStaffRole == other.authenticatedStaffRole &&
          backendEnv == other.backendEnv &&
          contaboBaseUrl == other.contaboBaseUrl &&
          companionNickname == other.companionNickname;

  @override
  int get hashCode => Object.hash(
        userId,
        userEmail,
        guestId,
        hasAcceptedPrivacy,
        authenticatedStaffId,
        authenticatedStaffRole,
        backendEnv,
        contaboBaseUrl,
        companionNickname,
      );
}

class StudentCompanionSlice {
  final CompanionPreference companionPref;
  final List<ChatSessionModel> chatSessions;
  final String activeChatSessionId;
  final List<ChatMessageModel> messages;
  final bool isAiTyping;
  final bool suppressScreeningSuggestion;
  final EmergencyShareMode emergencyShareMode;

  const StudentCompanionSlice({
    required this.companionPref,
    required this.chatSessions,
    required this.activeChatSessionId,
    required this.messages,
    required this.isAiTyping,
    required this.suppressScreeningSuggestion,
    required this.emergencyShareMode,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StudentCompanionSlice &&
          companionPref.nickname == other.companionPref.nickname &&
          companionPref.userPronoun == other.companionPref.userPronoun &&
          companionPref.aiPronoun == other.companionPref.aiPronoun &&
          companionPref.tone == other.companionPref.tone &&
          activeChatSessionId == other.activeChatSessionId &&
          isAiTyping == other.isAiTyping &&
          suppressScreeningSuggestion == other.suppressScreeningSuggestion &&
          emergencyShareMode == other.emergencyShareMode &&
          listEquals(chatSessions, other.chatSessions) &&
          listEquals(messages, other.messages);

  @override
  int get hashCode => Object.hash(
        companionPref.nickname,
        activeChatSessionId,
        isAiTyping,
        suppressScreeningSuggestion,
        emergencyShareMode,
        chatSessions.length,
        messages.length,
      );
}

final authSessionProvider = Provider<AuthSessionSlice>((ref) {
  return ref.watch(
    mindCheckProvider.select(
      (s) => AuthSessionSlice(
        userId: s.userId,
        userEmail: s.userEmail,
        guestId: s.guestId,
        hasAcceptedPrivacy: s.hasAcceptedPrivacy,
        authenticatedStaffId: s.authenticatedStaffId,
        authenticatedStaffRole: s.authenticatedStaffRole,
        backendEnv: s.backendEnv,
        contaboBaseUrl: s.contaboBaseUrl,
        companionNickname: s.companionPref.nickname,
      ),
    ),
  );
});

final studentCompanionProvider = Provider<StudentCompanionSlice>((ref) {
  return ref.watch(
    mindCheckProvider.select(
      (s) => StudentCompanionSlice(
        companionPref: s.companionPref,
        chatSessions: s.chatSessions,
        activeChatSessionId: s.activeChatSessionId,
        messages: s.messages,
        isAiTyping: s.isAiTyping,
        suppressScreeningSuggestion: s.suppressScreeningSuggestion,
        emergencyShareMode: s.emergencyShareMode,
      ),
    ),
  );
});

final portalCrisisQueueProvider = Provider<List<CrisisAlertModel>>((ref) {
  return ref.watch(mindCheckProvider.select((s) => s.crisisAlerts));
});

final portalAnalyticsProvider = Provider<AnalyticsOverviewModel?>((ref) {
  return ref.watch(mindCheckProvider.select((s) => s.serverAnalytics));
});

final portalAuditLogsProvider = Provider<List<AuditEventModel>>((ref) {
  return ref.watch(mindCheckProvider.select((s) => s.auditLogs));
});