import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'user_private_profile.dart';
import 'user_public_profile.dart';

export 'user_private_profile.dart'
    show UserRole, UserStatus, UserPrivateProfile;
export 'user_public_profile.dart' show UserPublicProfile;

class UserProfile {
  UserProfile({
    UserPublicProfile? publicProfile,
    UserPrivateProfile? privateProfile,
    String? uid,
    UserStatus status = UserStatus.active,
    UserRole role = UserRole.user,
    String? providerId,
    String nickname = '',
    String countryCode = '',
    String? email,
    String? photoPath,
    String? bio,
    bool isAnonymous = false,
    bool emailVerified = false,
    bool invitePrivilegeEnabled = true,
    List<String> activeSessionIds = const <String>[],
    String? currentInviterUid,
    DateTime? firstInviteCodeCreatedAt,
    DateTime? lastJournalWrittenAt,
    DateTime? previousJournalWrittenAt,
    DateTime? lastJournalDeletedAt,
    DateTime? lastJournalRewrittenAt,
    DateTime? lastInviteCodeCreatedAt,
    DateTime? lastBalanceEvaluatedAt,
    int streakBalance = 4,
    int journalWrittenCount = 0,
    int replyWrittenCount = 0,
    int inviteCount = 0,
    int lockedInviteeCount = 0,
    bool isAI = false,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletionRequestedAt,
  }) : publicProfile =
           publicProfile ??
           UserPublicProfile(
             uid: uid ?? privateProfile?.uid ?? '',
             nickname: nickname,
             countryCode: countryCode,
             photoPath: photoPath,
             bio: bio,
             // AI 계정만 public 에 카운트 보관. 일반 계정은 private 으로.
             journalWrittenCount: isAI ? journalWrittenCount : 0,
             isAI: isAI,
             createdAt: createdAt,
             updatedAt: updatedAt,
           ),
       privateProfile =
           privateProfile ??
           UserPrivateProfile(
             uid: uid ?? publicProfile?.uid ?? '',
             status: status,
             role: role,
             providerId: providerId,
             email: email,
             isAnonymous: isAnonymous,
             emailVerified: emailVerified,
             invitePrivilegeEnabled: invitePrivilegeEnabled,
             activeSessionIds: activeSessionIds,
             currentInviterUid: currentInviterUid,
             firstInviteCodeCreatedAt: firstInviteCodeCreatedAt,
             lastJournalWrittenAt: lastJournalWrittenAt,
             previousJournalWrittenAt: previousJournalWrittenAt,
             lastJournalDeletedAt: lastJournalDeletedAt,
             lastJournalRewrittenAt: lastJournalRewrittenAt,
             lastInviteCodeCreatedAt: lastInviteCodeCreatedAt,
             lastBalanceEvaluatedAt: lastBalanceEvaluatedAt,
             streakBalance: streakBalance,
             lockedInviteeCount: lockedInviteeCount,
             journalWrittenCount: isAI ? 0 : journalWrittenCount,
             replyWrittenCount: replyWrittenCount,
             inviteCount: inviteCount,
             createdAt: createdAt,
             updatedAt: updatedAt,
             deletionRequestedAt: deletionRequestedAt,
           );

  final UserPublicProfile publicProfile;
  final UserPrivateProfile privateProfile;

  String get uid => publicProfile.uid;
  UserStatus get status => privateProfile.status;
  UserRole get role => privateProfile.role;
  String? get providerId => privateProfile.providerId;
  String get nickname => publicProfile.nickname;
  String get countryCode => publicProfile.countryCode;
  String? get email => privateProfile.email;
  String? get photoPath => publicProfile.photoPath;
  String? get bio => publicProfile.bio;
  bool get isAnonymous => privateProfile.isAnonymous;
  bool get emailVerified => privateProfile.emailVerified;
  bool get invitePrivilegeEnabled => privateProfile.invitePrivilegeEnabled;
  List<String> get activeSessionIds => privateProfile.activeSessionIds;
  String? get currentInviterUid => privateProfile.currentInviterUid;
  DateTime? get firstInviteCodeCreatedAt =>
      privateProfile.firstInviteCodeCreatedAt;
  DateTime? get lastJournalWrittenAt => privateProfile.lastJournalWrittenAt;
  DateTime? get previousJournalWrittenAt =>
      privateProfile.previousJournalWrittenAt;
  DateTime? get lastJournalDeletedAt => privateProfile.lastJournalDeletedAt;
  DateTime? get lastJournalRewrittenAt => privateProfile.lastJournalRewrittenAt;
  DateTime? get lastInviteCodeCreatedAt =>
      privateProfile.lastInviteCodeCreatedAt;
  DateTime? get lastBalanceEvaluatedAt => privateProfile.lastBalanceEvaluatedAt;
  int get streakBalance => privateProfile.streakBalance;
  // AI 계정 카운트는 public, 일반 계정은 private 에 보관.
  int get journalWrittenCount => isAI
      ? publicProfile.journalWrittenCount
      : privateProfile.journalWrittenCount;
  int get replyWrittenCount => privateProfile.replyWrittenCount;
  int get inviteCount => privateProfile.inviteCount;
  int get lockedInviteeCount => privateProfile.lockedInviteeCount;
  bool get isAI => publicProfile.isAI;
  String? get aiStyle => publicProfile.aiStyle;
  DateTime? get createdAt =>
      privateProfile.createdAt ?? publicProfile.createdAt;
  DateTime? get updatedAt =>
      privateProfile.updatedAt ?? publicProfile.updatedAt;
  DateTime? get deletionRequestedAt => privateProfile.deletionRequestedAt;

  factory UserProfile.fromDocuments({
    required DocumentSnapshot<Map<String, dynamic>> publicDocument,
    DocumentSnapshot<Map<String, dynamic>>? privateDocument,
  }) {
    return UserProfile(
      publicProfile: UserPublicProfile.fromDocument(publicDocument),
      privateProfile: UserPrivateProfile.fromDocument(
        privateDocument,
        uid: publicDocument.id,
      ),
    );
  }

  factory UserProfile.forCurrentUser({
    required User user,
    required String nickname,
    required String countryCode,
    required String? photoPath,
    String? bio,
    bool emailVerified = false,
    List<String> activeSessionIds = const <String>[],
    UserStatus status = UserStatus.active,
    UserRole role = UserRole.user,
    bool invitePrivilegeEnabled = true,
    String? currentInviterUid,
    DateTime? firstInviteCodeCreatedAt,
    DateTime? lastInviteCodeCreatedAt,
    DateTime? lastBalanceEvaluatedAt,
    int streakBalance = 4,
    int journalWrittenCount = 0,
    int replyWrittenCount = 0,
    int inviteCount = 0,
    int lockedInviteeCount = 0,
    bool isAI = false,
    DateTime? deletionRequestedAt,
  }) {
    return UserProfile(
      uid: user.uid,
      status: status,
      role: role,
      providerId: user.providerData.isNotEmpty
          ? user.providerData.first.providerId
          : null,
      nickname: nickname,
      countryCode: countryCode,
      email: user.email,
      photoPath: photoPath,
      bio: bio,
      isAnonymous: user.isAnonymous,
      emailVerified: emailVerified,
      invitePrivilegeEnabled: invitePrivilegeEnabled,
      activeSessionIds: activeSessionIds,
      currentInviterUid: currentInviterUid,
      firstInviteCodeCreatedAt: firstInviteCodeCreatedAt,
      lastInviteCodeCreatedAt: lastInviteCodeCreatedAt,
      lastBalanceEvaluatedAt: lastBalanceEvaluatedAt,
      streakBalance: streakBalance,
      journalWrittenCount: journalWrittenCount,
      replyWrittenCount: replyWrittenCount,
      inviteCount: inviteCount,
      lockedInviteeCount: lockedInviteeCount,
      isAI: isAI,
      deletionRequestedAt: deletionRequestedAt,
    );
  }

  Map<String, dynamic> toPublicFirestoreMap() {
    return publicProfile.toFirestoreMap();
  }

  Map<String, dynamic> toPrivateFirestoreMap() {
    return privateProfile.toFirestoreMap();
  }
}
