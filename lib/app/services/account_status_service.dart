import 'package:cloud_firestore/cloud_firestore.dart';

import '../date_time_ext.dart';
import '../models/account_health_summary.dart';
import '../models/journal_entry.dart';
import '../models/user_profile.dart';
import 'auth_service.dart';
import 'firestore_paths.dart';
import 'user_profile_service.dart';

abstract class AccountStatusService {
  Future<UserProfile?> evaluateCurrentUserStatus({DateTime? now});
  Future<AccountHealthSummary?> loadCurrentAccountHealth();
}

class FirestoreAccountStatusService implements AccountStatusService {
  static const int _minimumGratitude = 0;
  static const int _dailyGratitudeDelta = 1;

  FirestoreAccountStatusService({
    required AuthService authService,
    required UserProfileService userProfileService,
    FirebaseFirestore? firestore,
  }) : _authService = authService,
       _userProfileService = userProfileService,
       _firestore = firestore ?? FirebaseFirestore.instance;

  final AuthService _authService;
  final UserProfileService _userProfileService;
  final FirebaseFirestore _firestore;

  /// users (cache-first) + user_private (direct read) 결합 UserProfile.
  /// 본인 uid 의 캐시가 없으면 null.
  Future<UserProfile?> _buildProfile() async {
    final user = _authService.currentUser;
    if (user == null) return null;
    final publicProfile = await _userProfileService.getSelfPublicProfile();
    if (publicProfile == null) return null;
    final privateSnap = await FirestorePaths.userPrivate(
      _firestore,
    ).doc(user.uid).get();
    return UserProfile(
      publicProfile: publicProfile,
      privateProfile: UserPrivateProfile.fromDocument(
        privateSnap,
        uid: user.uid,
      ),
    );
  }

  @override
  Future<UserProfile?> evaluateCurrentUserStatus({DateTime? now}) async {
    var profile = await _buildProfile();
    if (profile == null) return null;
    final evaluationNow = now ?? DateTime.now();

    if (profile.status != UserStatus.active) {
      return await _buildProfile() ?? profile;
    }

    profile = await _ensureDailyBalance(profile: profile, now: evaluationNow);
    return await _buildProfile() ?? profile;
  }

  @override
  Future<AccountHealthSummary?> loadCurrentAccountHealth() async {
    final profile = await evaluateCurrentUserStatus();
    if (profile == null) {
      return null;
    }

    final recent7DaysWritten = await _loadRecent7DayWriting(profile: profile);
    return AccountHealthSummary(
      statusLabel: profile.status.name,
      streakBalance: profile.streakBalance,
      recent7DaysWritten: recent7DaysWritten,
    );
  }

  Future<UserProfile> _ensureDailyBalance({
    required UserProfile profile,
    required DateTime now,
  }) async {
    final balanceStartBase = profile.createdAt;
    if (balanceStartBase == null) {
      return profile;
    }

    final balanceStartDate = _startOfDay(
      balanceStartBase,
    ).add(const Duration(days: 1));
    final yesterday = _startOfDay(now).subtract(const Duration(days: 1));
    if (yesterday.isBefore(balanceStartDate)) {
      return profile;
    }

    var streakBalance = profile.streakBalance;
    var cursorDate = profile.lastBalanceEvaluatedAt == null
        ? balanceStartDate
        : _startOfDay(
            profile.lastBalanceEvaluatedAt!,
          ).add(const Duration(days: 1));

    if (cursorDate.isAfter(yesterday)) {
      return profile;
    }

    final lastWrittenDay = profile.lastJournalWrittenAt == null
        ? null
        : _startOfDay(profile.lastJournalWrittenAt!);

    while (!cursorDate.isAfter(yesterday)) {
      final didWriteOnCursor =
          lastWrittenDay != null && lastWrittenDay.isSameLocalDay(cursorDate);
      if (!didWriteOnCursor) {
        streakBalance -= _dailyGratitudeDelta;
      }
      if (streakBalance < _minimumGratitude) {
        return _lockProfile(
          profile: profile,
          reason: 'daily_gratitude_below_minimum',
        );
      }
      cursorDate = cursorDate.add(const Duration(days: 1));
    }

    await FirestorePaths.userPrivate(_firestore).doc(profile.uid).set({
      'streakBalance': streakBalance,
      'lastBalanceEvaluatedAt': Timestamp.fromDate(yesterday),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    return await _buildProfile() ?? profile;
  }

  Future<UserProfile> _lockProfile({
    required UserProfile profile,
    required String reason,
  }) async {
    final now = DateTime.now();
    await FirestorePaths.userPrivate(_firestore).doc(profile.uid).set({
      'status': UserStatus.blocked.name,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final accountEventRef = FirestorePaths.accountEvents(_firestore).doc();
    await accountEventRef.set({
      'type': 'account_locked',
      'uid': profile.uid,
      'reason': reason,
      'createdAt': Timestamp.fromDate(now),
      'relatedUid': null,
      'relatedInviteCode': null,
    });


    return await _buildProfile() ?? profile;
  }

  Future<List<bool>> _loadRecent7DayWriting({
    required UserProfile profile,
  }) async {
    final now = DateTime.now();
    final writtenDays = <String>{};
    for (var index = 0; index < 7; index += 1) {
      final day = _startOfDay(now).subtract(Duration(days: 6 - index));
      final entryId = JournalEntry.buildId(uid: profile.uid, writtenAt: day);
      final snapshot = await FirestorePaths.publicJournalEntries(
        _firestore,
      ).doc(entryId).get();
      if (!snapshot.exists) {
        continue;
      }
      final entry = JournalEntry.fromFirestore(snapshot);
      writtenDays.add(_dayKey(entry.writtenAt));
    }

    return List<bool>.generate(7, (index) {
      final day = _startOfDay(now).subtract(Duration(days: 6 - index));
      return writtenDays.contains(_dayKey(day));
    }, growable: false);
  }

  DateTime _startOfDay(DateTime value) {
    return DateTime(value.year, value.month, value.day);
  }

  String _dayKey(DateTime value) {
    return '${value.year}-${value.month}-${value.day}';
  }
}
