import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/invite_code.dart';
import '../models/invite_history_item.dart';
import '../models/user_profile.dart';
import 'auth_service.dart';
import 'cf_callable.dart';
import 'firestore_paths.dart';

class InviteCodeValidationException implements Exception {
  const InviteCodeValidationException(this.code);

  final String code;

  @override
  String toString() => 'InviteCodeValidationException(code: $code)';
}

class InviteDashboardData {
  const InviteDashboardData({
    required this.canGenerate,
    required this.totalInvitedCount,
    required this.lockedInviteeCount,
    this.currentCode,
    this.nextAvailableAt,
    this.blockedReason,
  });

  final bool canGenerate;
  final int totalInvitedCount;
  final int lockedInviteeCount;
  final InviteCode? currentCode;
  final DateTime? nextAvailableAt;
  final String? blockedReason;
}

abstract class InviteCodeService {
  Future<String> prepareSignupInviteCode({required String code});
  Future<void> completeSignup({
    required User user,
    required UserProfile profile,
    required String inviteCode,
  });
  Future<void> reactivateCurrentUser({required String code});
  Future<void> restoreInvitePrivilege({required String code});
  Future<InviteCode> validateInviteCode({
    required String code,
    required bool forReactivation,
  });
  Future<InviteCode> generateInviteCode();
  Future<InviteDashboardData> loadInviteDashboard({UserProfile? profile});
  Future<List<InviteHistoryItem>> fetchInviteHistory();
}

class FirebaseInviteCodeService implements InviteCodeService {
  FirebaseInviteCodeService({
    required AuthService authService,
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
  }) : _authService = authService,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _functions =
           functions ??
           FirebaseFunctions.instanceFor(region: 'asia-northeast3');

  final AuthService _authService;
  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;

  @override
  Future<String> prepareSignupInviteCode({required String code}) async {
    final validatedCode = await validateInviteCode(
      code: code,
      forReactivation: false,
    );
    return validatedCode.code;
  }

  @override
  Future<void> completeSignup({
    required User user,
    required UserProfile profile,
    required String inviteCode,
  }) async {
    await _callInviteCallable<void>(
      'completeSignupWithInviteCode',
      data: {
        'inviteCode': inviteCode,
        'nickname': profile.nickname,
        'countryCode': profile.countryCode,
        'photoPath': profile.photoPath,
      },
      parser: (_) {},
    );
  }

  @override
  Future<void> reactivateCurrentUser({required String code}) async {
    await _callInviteCallable<void>(
      'reactivateWithInviteCode',
      data: {'code': code},
      parser: (_) {},
    );
  }

  @override
  Future<void> restoreInvitePrivilege({required String code}) async {
    await _callInviteCallable<void>(
      'restoreInvitePrivilegeWithInviteCode',
      data: {'code': code},
      parser: (_) {},
    );
  }

  @override
  Future<InviteCode> validateInviteCode({
    required String code,
    required bool forReactivation,
  }) async {
    return _callInviteCallable<InviteCode>(
      'validateInviteCode',
      data: {'code': code, 'forReactivation': forReactivation},
      parser: (data) =>
          InviteCode.fromMap(data, documentId: data['inviteCodeId'] as String?),
    );
  }

  @override
  Future<InviteCode> generateInviteCode() async {
    return _callInviteCallable<InviteCode>(
      'generateInviteCode',
      data: {},
      parser: (data) =>
          InviteCode.fromMap(data, documentId: data['inviteCodeId'] as String?),
    );
  }

  @override
  Future<InviteDashboardData> loadInviteDashboard({
    UserProfile? profile,
  }) async {
    final user = _authService.currentUser;
    if (user == null) {
      return const InviteDashboardData(
        canGenerate: false,
        totalInvitedCount: 0,
        lockedInviteeCount: 0,
      );
    }

    final now = DateTime.now();
    final currentCode = await _fetchTodayCode(uid: user.uid, now: now);
    final blockedReason = _inviteBlockedReason(
      profile: profile,
      currentCode: currentCode,
    );

    return InviteDashboardData(
      canGenerate: blockedReason == null,
      totalInvitedCount: profile?.inviteCount ?? 0,
      lockedInviteeCount: profile?.lockedInviteeCount ?? 0,
      currentCode: currentCode,
      nextAvailableAt: currentCode == null
          ? null
          : DateTime(now.year, now.month, now.day + 1),
      blockedReason: blockedReason,
    );
  }

  @override
  Future<List<InviteHistoryItem>> fetchInviteHistory() async {
    final user = _authService.currentUser;
    if (user == null) {
      return const <InviteHistoryItem>[];
    }

    final snapshot = await FirestorePaths.inviteHistories(_firestore)
        .where('sourceUid', isEqualTo: user.uid)
        .where(
          'type',
          whereIn: const <String>[
            'signup_invited',
            'reactivation_invited',
            'privilege_restored',
          ],
        )
        .orderBy('createdAt', descending: true)
        .get();
    final items = <InviteHistoryItem>[];
    for (final doc in snapshot.docs) {
      final item = InviteHistoryItem.fromFirestore(doc);
      if (item.targetUid.isEmpty) {
        items.add(item);
        continue;
      }

      final targetSnapshot = await FirestorePaths.users(
        _firestore,
      ).doc(item.targetUid).get();
      if (!targetSnapshot.exists) {
        items.add(item);
        continue;
      }
      final targetPrivateSnapshot = await FirestorePaths.userPrivate(
        _firestore,
      ).doc(item.targetUid).get();
      final targetProfile = UserProfile.fromDocuments(
        publicDocument: targetSnapshot,
        privateDocument: targetPrivateSnapshot,
      );
      items.add(
        InviteHistoryItem(
          historyId: item.id,
          type: item.type,
          inviteCode: item.inviteCode,
          sourceUid: item.sourceUid,
          targetUid: item.targetUid,
          createdAt: item.createdAt,
          targetStatus: targetProfile.status.name,
        ),
      );
    }
    return items;
  }

  Future<InviteCode?> _fetchTodayCode({
    required String uid,
    required DateTime now,
  }) async {
    final startOfDay = DateTime(now.year, now.month, now.day);
    final snapshot = await FirestorePaths.inviteCodes(
      _firestore,
    ).doc(uid).get();
    if (snapshot.exists) {
      final inviteCode = InviteCode.fromFirestore(snapshot);
      if (!inviteCode.createdAt.isBefore(startOfDay)) {
        return inviteCode;
      }
    }
    return null;
  }

  String? _inviteBlockedReason({
    required UserProfile? profile,
    required InviteCode? currentCode,
  }) {
    if (profile == null) return 'missing_profile';
    if (!profile.emailVerified) return 'email_unverified';
    if (profile.status != UserStatus.active) return 'blocked';
    if (!profile.invitePrivilegeEnabled) return 'locked_invitees';
    if (currentCode != null) return 'daily_limit';
    return null;
  }

  Future<T> _callInviteCallable<T>(
    String name, {
    required Map<String, dynamic> data,
    required T Function(Map<String, dynamic> data) parser,
  }) async {
    try {
      final callable = _functions.callableWithDebugFlag(name);
      final response = await callable.call<Map<String, dynamic>>(data);
      final payload = Map<String, dynamic>.from(response.data);
      return parser(payload);
    } on FirebaseFunctionsException catch (error) {
      throw _mapFunctionsException(error);
    }
  }

  Exception _mapFunctionsException(FirebaseFunctionsException error) {
    // 서버가 정의한 도메인 에러 코드만 그대로 통과시키고, 그 외 (SDK 전송
    // 계층 오류·앱체크 거부·알 수 없는 코드) 는 모두 network 로 분류.
    // 새 전송 계층 코드가 등장해도 '유효하지 않은 초대코드' 로 오해석되지
    // 않도록 화이트리스트 방향을 뒤집었다.
    const serverDomainCodes = <String>{
      'not_found',
      'inactive',
      'used',
      'expired',
      'creator_email_unverified',
      'creator_inactive',
      'locked_invitees',
      'missing_profile',
      'already_used_inviter',
      'daily_limit',
      'blocked',
    };

    final details = error.details;
    String? rawCode;
    if (details is Map) {
      final value = details['code'];
      if (value is String) rawCode = value;
    }

    final mappedCode = rawCode != null && serverDomainCodes.contains(rawCode)
        ? rawCode
        : 'network';
    debugPrint(
      'InviteCodeService._mapFunctionsException: '
      'code=${error.code} details.code=$rawCode message=${error.message} '
      '→ mapped=$mappedCode',
    );
    return InviteCodeValidationException(mappedCode);
  }
}
