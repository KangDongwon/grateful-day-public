import 'package:cloud_firestore/cloud_firestore.dart';

enum UserStatus { active, blocked, deletionRequested }

enum UserRole { user, admin }

class UserPrivateProfile {
  const UserPrivateProfile({
    required this.uid,
    required this.status,
    required this.role,
    required this.providerId,
    required this.email,
    required this.isAnonymous,
    this.emailVerified = false,
    this.invitePrivilegeEnabled = true,
    this.activeSessionIds = const <String>[],
    this.currentInviterUid,
    this.firstInviteCodeCreatedAt,
    this.lastJournalWrittenAt,
    this.previousJournalWrittenAt,
    this.lastJournalDeletedAt,
    this.lastJournalRewrittenAt,
    this.lastInviteCodeCreatedAt,
    this.lastBalanceEvaluatedAt,
    this.streakBalance = 4,
    this.lockedInviteeCount = 0,
    this.journalWrittenCount = 0,
    this.replyWrittenCount = 0,
    this.inviteCount = 0,
    this.createdAt,
    this.updatedAt,
    this.deletionRequestedAt,
  });

  final String uid;
  final UserStatus status;
  final UserRole role;
  final String? providerId;
  final String? email;
  final bool isAnonymous;
  final bool emailVerified;
  final bool invitePrivilegeEnabled;
  final List<String> activeSessionIds;
  final String? currentInviterUid;
  final DateTime? firstInviteCodeCreatedAt;
  final DateTime? lastJournalWrittenAt;
  final DateTime? previousJournalWrittenAt;
  final DateTime? lastJournalDeletedAt;
  final DateTime? lastJournalRewrittenAt;
  final DateTime? lastInviteCodeCreatedAt;
  final DateTime? lastBalanceEvaluatedAt;
  final int streakBalance;
  final int lockedInviteeCount;
  final int journalWrittenCount;
  final int replyWrittenCount;
  final int inviteCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? deletionRequestedAt;

  factory UserPrivateProfile.fromDocument(
    DocumentSnapshot<Map<String, dynamic>>? document, {
    required String uid,
  }) {
    final data = document?.data() ?? <String, dynamic>{};
    return UserPrivateProfile(
      uid: data['uid'] as String? ?? uid,
      status: userStatusFromValue(data['status'] as String?),
      role: userRoleFromValue(data['role'] as String?),
      providerId: data['provider'] as String?,
      email: data['email'] as String?,
      isAnonymous: data['isAnonymous'] == true,
      emailVerified: data['emailVerified'] == true,
      invitePrivilegeEnabled: data['invitePrivilegeEnabled'] as bool? ?? true,
      activeSessionIds: ((data['activeSessionIds'] as List?) ?? const [])
          .whereType<String>()
          .toList(growable: false),
      currentInviterUid: data['currentInviterUid'] as String?,
      firstInviteCodeCreatedAt: (data['firstInviteCodeCreatedAt'] as Timestamp?)
          ?.toDate(),
      lastJournalWrittenAt: (data['lastJournalWrittenAt'] as Timestamp?)
          ?.toDate(),
      previousJournalWrittenAt: (data['previousJournalWrittenAt'] as Timestamp?)
          ?.toDate(),
      lastJournalDeletedAt: (data['lastJournalDeletedAt'] as Timestamp?)
          ?.toDate(),
      lastJournalRewrittenAt: (data['lastJournalRewrittenAt'] as Timestamp?)
          ?.toDate(),
      lastInviteCodeCreatedAt: (data['lastInviteCodeCreatedAt'] as Timestamp?)
          ?.toDate(),
      lastBalanceEvaluatedAt: (data['lastBalanceEvaluatedAt'] as Timestamp?)
          ?.toDate(),
      streakBalance: (data['streakBalance'] as num?)?.toInt() ?? 4,
      lockedInviteeCount: (data['lockedInviteeCount'] as num?)?.toInt() ?? 0,
      journalWrittenCount: (data['journalWrittenCount'] as num?)?.toInt() ?? 0,
      replyWrittenCount: (data['replyWrittenCount'] as num?)?.toInt() ?? 0,
      inviteCount: (data['inviteCount'] as num?)?.toInt() ?? 0,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      deletionRequestedAt: (data['deletionRequestedAt'] as Timestamp?)
          ?.toDate(),
    );
  }

  Map<String, dynamic> toFirestoreMap() {
    return {
      'uid': uid,
      'status': status.name,
      'role': role.name,
      'provider': providerId,
      'email': email,
      'isAnonymous': isAnonymous,
      'emailVerified': emailVerified,
      'invitePrivilegeEnabled': invitePrivilegeEnabled,
      'currentInviterUid': currentInviterUid,
      'firstInviteCodeCreatedAt': firstInviteCodeCreatedAt,
      'lastInviteCodeCreatedAt': lastInviteCodeCreatedAt,
      'lastJournalWrittenAt': lastJournalWrittenAt,
      'previousJournalWrittenAt': previousJournalWrittenAt,
      'lastJournalDeletedAt': lastJournalDeletedAt,
      'lastJournalRewrittenAt': lastJournalRewrittenAt,
      'lastBalanceEvaluatedAt': lastBalanceEvaluatedAt,
      'streakBalance': streakBalance,
      'lockedInviteeCount': lockedInviteeCount,
      'journalWrittenCount': journalWrittenCount,
      'replyWrittenCount': replyWrittenCount,
      'inviteCount': inviteCount,
      'updatedAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
      'deletionRequestedAt': deletionRequestedAt,
      if (activeSessionIds.isNotEmpty) 'activeSessionIds': activeSessionIds,
    };
  }

  static UserStatus userStatusFromValue(String? value) {
    if (value == 'block') {
      return UserStatus.blocked;
    }

    return UserStatus.values
            .where((status) => status.name == value)
            .firstOrNull ??
        UserStatus.active;
  }

  static UserRole userRoleFromValue(String? value) {
    return UserRole.values.where((role) => role.name == value).firstOrNull ??
        UserRole.user;
  }
}
