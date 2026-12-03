import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';

import '../db/app_database.dart';
import '../models/user_profile.dart';
import 'auth_service.dart';
import 'firestore_paths.dart';

abstract class UserProfileService {
  Future<UserPublicProfile?> getPublicProfile(String uid);
  Future<UserPublicProfile?> getSelfPublicProfile();
  Future<void> clearPublicProfileCache(String uid);

  Stream<UserPrivateProfile?> watchSelfPrivateProfile();
  Future<UserPrivateProfile?> getCurrentPrivateProfile();
  Future<UserProfile?> getCurrentUserProfile();

  Future<bool> getCurrentPushNotificationPreference();
  Future<void> syncCurrentUserAuthFields();
  Future<void> updateCurrentNotificationPreferences({
    required bool pushNotificationsEnabled,
  });
  Future<void> updateCurrentUserProfile({
    required String nickname,
    required String countryCode,
    required String? photoPath,
    required String bio,
  });

  /// 로컬 캐시된 AI 프로필 중 [validAiUids] 에 없는 것은 정리. runtime config
  /// 의 aiInfo 키 셋을 그대로 넘기면 됨. 삭제 대상은 uid + nickname 로그.
  Future<void> pruneStaleAiInfo(Set<String> validAiUids);

  /// AI 의 journal_dates 캐시 확보.
  /// - 캐시 비어있으면 전체 연도 fetch.
  /// - 캐시 있고 [serverJournalDatesUpdatedAt] 이 로컬 max cachedAt 보다 새로우면
  ///   현재 연도 부분 갱신.
  /// [serverJournalDatesUpdatedAt] 은 `runtime.aiInfo[aiUid].journalDatesUpdatedAt`
  /// 을 caller (AI 일기 화면) 가 읽어서 넘김. null 이면 stale 판정 skip.
  Future<void> ensureAiJournalDatesCached(
    String aiUid, {
    DateTime? serverJournalDatesUpdatedAt,
  });

  /// AI 프로필 화면 진입 시 호출. 로컬 캐시의 cachedAt 이 [serverUpdatedAt]
  /// 보다 과거면 (= 서버에서 더 새로운 프로필) Firestore 에서 재 fetch + upsert.
  /// 캐시가 없으면 no-op (다음 getPublicProfile 가 알아서 채움).
  Future<bool> refreshAiProfileIfStale({
    required String aiUid,
    required DateTime serverUpdatedAt,
  });

  Future<void> dispose();
}

class FirebaseUserProfileService implements UserProfileService {
  FirebaseUserProfileService({
    required AuthService authService,
    required AppDatabase appDatabase,
    FirebaseFirestore? firestore,
  }) : _authService = authService,
       _db = appDatabase,
       _firestore = firestore ?? FirebaseFirestore.instance {
    _attachAuthListener();
  }

  final AuthService _authService;
  final AppDatabase _db;
  final FirebaseFirestore _firestore;
  StreamSubscription<dynamic>? _authSubscription;
  String? _lastKnownUid;

  // self private profile in-memory 캐시 — 로그인 직후부터 watch listener 가
  // 채워주므로 getCurrentPrivateProfile 은 zero-network 로 반환 가능.
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
  _privateSubscription;
  String? _watchedPrivateUid;
  UserPrivateProfile? _cachedPrivateProfile;
  bool _hasFirstPrivateEmission = false;
  Completer<void>? _firstPrivateEmissionCompleter;

  void _attachAuthListener() {
    final initialUid = _authService.currentUser?.uid;
    _lastKnownUid = initialUid;
    if (initialUid != null && initialUid.isNotEmpty) {
      _startSelfPrivateWatch(initialUid);
    }
    _authSubscription = _authService.authStateChanges().listen((user) async {
      if (user == null) {
        await _stopSelfPrivateWatch();
        final lastUid = _lastKnownUid;
        if (lastUid != null && lastUid.isNotEmpty) {
          try {
            await _db.profilesDao.deleteByUid(lastUid);
          } catch (error, stackTrace) {
            debugPrint('UserProfileService: self cache cleanup failed: $error');
            debugPrintStack(stackTrace: stackTrace);
          }
        }
        _lastKnownUid = null;
        return;
      }
      if (_lastKnownUid != user.uid) {
        await _stopSelfPrivateWatch();
        _startSelfPrivateWatch(user.uid);
      }
      _lastKnownUid = user.uid;
    });
  }

  void _startSelfPrivateWatch(String uid) {
    _watchedPrivateUid = uid;
    _cachedPrivateProfile = null;
    _hasFirstPrivateEmission = false;
    _firstPrivateEmissionCompleter = Completer<void>();
    _privateSubscription = FirestorePaths.userPrivate(_firestore)
        .doc(uid)
        .snapshots()
        .listen(
          (doc) {
            _cachedPrivateProfile = doc.exists
                ? UserPrivateProfile.fromDocument(doc, uid: uid)
                : null;
            if (!_hasFirstPrivateEmission) {
              _hasFirstPrivateEmission = true;
              _firstPrivateEmissionCompleter?.complete();
            }
          },
          onError: (Object error, StackTrace stackTrace) {
            debugPrint('UserProfileService: private watch error: $error');
            debugPrintStack(stackTrace: stackTrace);
            // 첫 emission 도 못 받은 상태에서 에러나면 awaiter 가 영원히 멈춤 →
            // null 결과로라도 unblock.
            if (!_hasFirstPrivateEmission) {
              _hasFirstPrivateEmission = true;
              _firstPrivateEmissionCompleter?.complete();
            }
          },
        );
  }

  Future<void> _stopSelfPrivateWatch() async {
    await _privateSubscription?.cancel();
    _privateSubscription = null;
    if (_firstPrivateEmissionCompleter != null &&
        !_firstPrivateEmissionCompleter!.isCompleted) {
      _firstPrivateEmissionCompleter!.complete();
    }
    _firstPrivateEmissionCompleter = null;
    _cachedPrivateProfile = null;
    _hasFirstPrivateEmission = false;
    _watchedPrivateUid = null;
  }

  @override
  Future<void> pruneStaleAiInfo(Set<String> validAiUids) async {
    final cachedAi = await _db.profilesDao.findAllAi();
    for (final row in cachedAi) {
      if (validAiUids.contains(row.uid)) continue;
      debugPrint(
        'UserProfileService: pruning stale AI profile uid=${row.uid} '
        'nickname=${row.nickname}',
      );
      try {
        await _db.profilesDao.deleteByUid(row.uid);
        await _db.aiJournalDatesDao.deleteByAi(row.uid);
      } catch (error, stackTrace) {
        debugPrint(
          'UserProfileService: prune failed uid=${row.uid} error=$error',
        );
        debugPrintStack(stackTrace: stackTrace);
      }
    }
  }

  @override
  Future<void> dispose() async {
    await _authSubscription?.cancel();
    _authSubscription = null;
    await _stopSelfPrivateWatch();
  }

  @override
  Future<bool> refreshAiProfileIfStale({
    required String aiUid,
    required DateTime serverUpdatedAt,
  }) async {
    final cached = await _db.profilesDao.findByUid(aiUid);
    if (cached == null) return false;
    if (!cached.isAi) return false;
    if (!cached.cachedAt.isBefore(serverUpdatedAt)) return false;
    try {
      final doc = await FirestorePaths.users(_firestore).doc(aiUid).get();
      if (!doc.exists) return false;
      final profile = UserPublicProfile.fromDocument(doc);
      if (!profile.isAI) return false;
      await _db.profilesDao.upsert(_profileToCompanion(profile));
      return true;
    } catch (error, stackTrace) {
      debugPrint('UserProfileService.refreshAiProfileIfStale: failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      return false;
    }
  }

  @override
  Future<UserPublicProfile?> getPublicProfile(String uid) async {
    // AI 프로필은 로컬 DB 영구 캐시 — hit 시 Firestore read 생략.
    final cachedRow = await _db.profilesDao.findByUid(uid);
    if (cachedRow != null && cachedRow.isAi) {
      return _rowToProfile(cachedRow);
    }
    final doc = await FirestorePaths.users(_firestore).doc(uid).get();
    if (!doc.exists) return null;
    final profile = UserPublicProfile.fromDocument(doc);
    if (profile.isAI) {
      await _db.profilesDao.upsert(_profileToCompanion(profile));
    }
    return profile;
  }

  @override
  Future<void> ensureAiJournalDatesCached(
    String aiUid, {
    DateTime? serverJournalDatesUpdatedAt,
  }) async {
    final existing = await _db.aiJournalDatesDao.findByAi(aiUid);
    debugPrint(
      'ensureAiJournalDatesCached: aiUid=$aiUid existing=${existing.length} serverJournalDatesUpdatedAt=$serverJournalDatesUpdatedAt',
    );
    try {
      if (existing.isEmpty) {
        // 캐시 비었음 — 모든 연도 doc 전체 fetch + 캐시.
        debugPrint('ensureAiJournalDatesCached: cache empty → fetch all years');
        await _fetchAndCacheAllAiJournalDates(aiUid);
        return;
      }
      // 캐시 있음 — runtime.aiInfo[uid].journalDatesUpdatedAt 이 로컬 max
      // cachedAt 보다 새로우면 server 가 우리 캐시 이후에 journal_dates 를
      // 갱신했다는 뜻 → 현재 연도만 부분 갱신. 신호 없으면 skip.
      if (serverJournalDatesUpdatedAt == null) {
        debugPrint(
          'ensureAiJournalDatesCached: server signal null → skip partial refresh',
        );
        return;
      }
      final maxCachedAt = existing
          .map((r) => r.cachedAt)
          .reduce((a, b) => a.isAfter(b) ? a : b);
      debugPrint(
        'ensureAiJournalDatesCached: maxCachedAt=$maxCachedAt vs server=$serverJournalDatesUpdatedAt',
      );
      if (!maxCachedAt.isBefore(serverJournalDatesUpdatedAt)) {
        debugPrint('ensureAiJournalDatesCached: cache fresh → skip');
        return;
      }
      debugPrint(
        'ensureAiJournalDatesCached: cache stale → fetch current year',
      );
      await _fetchAndCacheCurrentYearAiJournalDates(aiUid);
    } catch (error, stackTrace) {
      debugPrint(
        'UserProfileService.ensureAiJournalDatesCached: failed: $error',
      );
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _fetchAndCacheAllAiJournalDates(String aiUid) async {
    final snap = await FirestorePaths.users(
      _firestore,
    ).doc(aiUid).collection('journal_dates').get();
    final now = DateTime.now();
    final rows = <AiJournalDatesCompanion>[];
    for (final yearDoc in snap.docs) {
      final yearInt = int.tryParse(yearDoc.id);
      if (yearInt == null) continue;
      _collectYearRows(
        rows: rows,
        aiUid: aiUid,
        year: yearInt,
        data: yearDoc.data(),
        now: now,
      );
    }
    if (rows.isNotEmpty) {
      await _db.aiJournalDatesDao.upsertAll(rows);
    }
  }

  /// 현재 연도 doc 만 재fetch. 1 년 넘게 지난 archive 를 admin 이 수정하는
  /// 케이스는 없다고 판단 → 이전 연도 재fetch 는 생략 (트래픽 절약).
  /// 만약 이전 연도 archive 를 수정하면 그 연도 dateRows 는 stale 유지되어
  /// per-day updatedAt 비교가 미스미스 → entry 캐시도 갱신 안 되는 사각지대.
  Future<void> _fetchAndCacheCurrentYearAiJournalDates(String aiUid) async {
    final now = DateTime.now();
    final year = now.year;
    final yearId = year.toString().padLeft(4, '0');
    final snap = await FirestorePaths.users(
      _firestore,
    ).doc(aiUid).collection('journal_dates').doc(yearId).get();
    if (!snap.exists) return;
    final rows = <AiJournalDatesCompanion>[];
    _collectYearRows(
      rows: rows,
      aiUid: aiUid,
      year: year,
      data: snap.data() ?? const <String, dynamic>{},
      now: now,
    );
    // 그 연도 기존 행 제거 후 새로 채움 — 삭제된 날짜가 orphan 으로 남지 않게.
    await _db.aiJournalDatesDao.deleteByAiAndYear(aiUid, year);
    if (rows.isNotEmpty) {
      await _db.aiJournalDatesDao.upsertAll(rows);
    }
  }

  void _collectYearRows({
    required List<AiJournalDatesCompanion> rows,
    required String aiUid,
    required int year,
    required Map<String, dynamic> data,
    required DateTime now,
  }) {
    final months = data['months'];
    if (months is! Map) return;
    months.forEach((monthKey, monthValue) {
      final monthInt = int.tryParse(monthKey as String? ?? '');
      if (monthInt == null || monthValue is! Map) return;
      monthValue.forEach((dayKey, dayValue) {
        final dayInt = int.tryParse(dayKey as String? ?? '');
        if (dayInt == null || dayValue is! Map) return;
        final updatedAt = dayValue['updatedAt'];
        // 필드 누락 → epoch 폴백. now 로 두면 로컬 entry.updatedAt 보다 항상
        // 새롭게 판정되어 매 진입 시 강제 refetch 됨 (원치 않음). epoch 이면
        // 어떤 캐시 entry 도 이보다 오래되지 않아 stale 판정 안 됨.
        final entryUpdatedAt = updatedAt is Timestamp
            ? updatedAt.toDate()
            : DateTime.fromMillisecondsSinceEpoch(0);
        rows.add(
          AiJournalDatesCompanion(
            aiUid: Value(aiUid),
            year: Value(year),
            month: Value(monthInt),
            day: Value(dayInt),
            entryUpdatedAt: Value(entryUpdatedAt),
            cachedAt: Value(now),
          ),
        );
      });
    });
  }

  @override
  Future<UserPublicProfile?> getSelfPublicProfile() async {
    final user = _authService.currentUser;
    if (user == null) return null;
    final cachedRow = await _db.profilesDao.findByUid(user.uid);
    if (cachedRow != null) {
      return _rowToProfile(cachedRow);
    }
    final doc = await FirestorePaths.users(_firestore).doc(user.uid).get();
    if (!doc.exists) return null;
    final profile = UserPublicProfile.fromDocument(doc);
    await _db.profilesDao.upsert(_profileToCompanion(profile));
    return profile;
  }

  @override
  Future<void> clearPublicProfileCache(String uid) async {
    await _db.profilesDao.deleteByUid(uid);
  }

  @override
  Stream<UserPrivateProfile?> watchSelfPrivateProfile() {
    final user = _authService.currentUser;
    if (user == null) return Stream.value(null);
    return FirestorePaths.userPrivate(_firestore)
        .doc(user.uid)
        .snapshots()
        .map(
          (doc) => doc.exists
              ? UserPrivateProfile.fromDocument(doc, uid: user.uid)
              : null,
        );
  }

  @override
  Future<UserPrivateProfile?> getCurrentPrivateProfile() async {
    final user = _authService.currentUser;
    if (user == null) {
      return null;
    }
    // 안전망 — auth listener 가 시작 못한 케이스 (race) 면 직접 시작.
    if (_watchedPrivateUid != user.uid) {
      _startSelfPrivateWatch(user.uid);
    }
    if (!_hasFirstPrivateEmission) {
      await _firstPrivateEmissionCompleter?.future;
    }
    return _cachedPrivateProfile;
  }

  @override
  Future<UserProfile?> getCurrentUserProfile() async {
    final user = _authService.currentUser;
    if (user == null) {
      return null;
    }

    // public/private 모두 cache-first.
    final publicProfile = await getSelfPublicProfile();
    if (publicProfile == null) {
      return null;
    }
    final privateProfile = await getCurrentPrivateProfile();
    return UserProfile(
      publicProfile: publicProfile,
      privateProfile:
          privateProfile ??
          UserPrivateProfile.fromDocument(null, uid: user.uid),
    );
  }

  @override
  Future<bool> getCurrentPushNotificationPreference() async {
    final user = _authService.currentUser;
    if (user == null) {
      return false;
    }

    final fcmDocument = await FirestorePaths.fcms(
      _firestore,
      uid: user.uid,
    ).doc('current').get();
    final data = fcmDocument.data() ?? const <String, dynamic>{};
    return data['pushEnabled'] == true;
  }

  @override
  Future<void> syncCurrentUserAuthFields() async {
    final user = _authService.currentUser;
    if (user == null) {
      throw StateError('No authenticated user.');
    }

    final providerId = user.providerData.isNotEmpty
        ? user.providerData.first.providerId
        : null;

    await FirestorePaths.userPrivate(_firestore).doc(user.uid).set({
      'provider': providerId,
      'email': user.email,
      'emailVerified': user.emailVerified,
      'isAnonymous': user.isAnonymous,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> updateCurrentNotificationPreferences({
    required bool pushNotificationsEnabled,
  }) async {
    final user = _authService.currentUser;
    if (user == null) {
      throw StateError('No authenticated user.');
    }

    await FirestorePaths.fcms(_firestore, uid: user.uid).doc('current').set({
      'fcmId': 'current',
      'pushEnabled': pushNotificationsEnabled,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> updateCurrentUserProfile({
    required String nickname,
    required String countryCode,
    required String? photoPath,
    required String bio,
  }) async {
    final user = _authService.currentUser;
    if (user == null) {
      throw StateError('No authenticated user.');
    }

    await FirestorePaths.users(_firestore).doc(user.uid).set({
      'nickname': nickname,
      'countryCode': countryCode,
      'photoPath': photoPath,
      'bio': bio,
      'version': FieldValue.increment(1),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // Firestore 성공 후 로컬 DB 캐시도 같이 갱신. 캐시가 없으면 다음 fetch 시
    // 채워지므로 굳이 채우지 않음.
    final cachedRow = await _db.profilesDao.findByUid(user.uid);
    if (cachedRow != null) {
      final now = DateTime.now();
      await _db.profilesDao.upsert(
        ProfilesCompanion(
          uid: Value(cachedRow.uid),
          nickname: Value(nickname),
          countryCode: Value(countryCode),
          photoPath: Value(photoPath),
          bio: Value(bio),
          isAi: Value(cachedRow.isAi),
          aiStyle: Value(cachedRow.aiStyle),
          journalWrittenCount: Value(cachedRow.journalWrittenCount),
          createdAt: Value(cachedRow.createdAt),
          updatedAt: Value(now),
          cachedAt: Value(now),
        ),
      );
    }
  }

  UserPublicProfile _rowToProfile(ProfileRow row) {
    return UserPublicProfile(
      uid: row.uid,
      nickname: row.nickname,
      countryCode: row.countryCode,
      photoPath: row.photoPath,
      bio: row.bio,
      bioUs: row.bioUs,
      bioJp: row.bioJp,
      bioKr: row.bioKr,
      journalWrittenCount: row.journalWrittenCount,
      isAI: row.isAi,
      aiStyle: row.aiStyle,
      lastJournalWrittenAt: row.lastJournalWrittenAt,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }

  ProfilesCompanion _profileToCompanion(UserPublicProfile profile) {
    final now = DateTime.now();
    return ProfilesCompanion(
      uid: Value(profile.uid),
      nickname: Value(profile.nickname),
      countryCode: Value(profile.countryCode),
      photoPath: Value(profile.photoPath),
      bio: Value(profile.bio),
      bioUs: Value(profile.bioUs),
      bioJp: Value(profile.bioJp),
      bioKr: Value(profile.bioKr),
      isAi: Value(profile.isAI),
      aiStyle: Value(profile.aiStyle),
      journalWrittenCount: Value(profile.journalWrittenCount),
      lastJournalWrittenAt: Value(profile.lastJournalWrittenAt),
      createdAt: Value(profile.createdAt),
      updatedAt: Value(profile.updatedAt),
      cachedAt: Value(now),
    );
  }
}
