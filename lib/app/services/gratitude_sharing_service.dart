import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';

import '../db/app_database.dart';
import '../models/journal_reaction.dart';
import '../models/user_profile.dart';
import 'auth_service.dart';
import 'firestore_paths.dart';

abstract class GratitudeSharingService {
  Future<void> ensurePresenceSession({required UserProfile profile});
  Future<void> clearPresenceSession();
  Stream<int> watchPresenceCount();
  Future<List<PresenceSessionInfo>> fetchRecentSessions({int limit = 10});
  Stream<Set<JournalReactionType>> watchMyReactions({required String entryId});
  Future<void> toggleReaction({
    required String entryId,
    required JournalReactionType type,
  });
}

class PresenceSessionInfo {
  const PresenceSessionInfo({
    required this.uid,
    required this.nickname,
    required this.startedAt,
  });

  final String uid;
  final String nickname;
  final int startedAt;
}

class FirebaseGratitudeSharingService implements GratitudeSharingService {
  FirebaseGratitudeSharingService({
    required AuthService authService,
    required AppDatabase appDatabase,
    FirebaseFirestore? firestore,
    FirebaseDatabase? database,
  }) : _authService = authService,
       _db = appDatabase,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _database =
           database ??
           FirebaseDatabase.instanceFor(
             app: Firebase.app(),
             databaseURL:
                 'https://gratefulday-a7554-default-rtdb.firebaseio.com',
           );

  final AuthService _authService;
  final AppDatabase _db;
  final FirebaseFirestore _firestore;
  final FirebaseDatabase _database;

  // debug 빌드는 zDebug_grateful_room 하위로 격리 — prod 유저 presence 와 섞이지 않도록.
  static const _roomNode = kDebugMode
      ? 'zDebug_grateful_room'
      : 'grateful_room';

  DatabaseReference get _sessionsRef =>
      _database.ref('presence/$_roomNode/sessions');
  DatabaseReference get _presenceCountRef =>
      _database.ref('presence/$_roomNode/count');

  String? _sessionId;
  String? _sessionUid;

  @override
  Future<void> ensurePresenceSession({required UserProfile profile}) async {
    if (_sessionId != null && _sessionUid == profile.uid) {
      return;
    }

    final sessionId =
        _sessionsRef.push().key ??
        '${profile.uid}_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(999999)}';
    final sessionRef = _sessionsRef.child(sessionId);
    final payload = <String, Object?>{
      'uid': profile.uid,
      'nickname': profile.nickname,
      'startedAt': ServerValue.timestamp,
    };

    debugPrint(
      'GratitudeSharingService.ensurePresenceSession: uid=${profile.uid} sessionId=$sessionId',
    );

    // debug 빌드에선 hot restart 로 반복 호출 시 count 의 onDisconnect.set(increment)
    // 가 서버에서 -1 로 평가되지 않고 no-op 이라 매번 +1 만 남음 (유령 카운트).
    // 세션 자체는 각 sessionRef.onDisconnect().remove() 로 self-heal 되므로
    // sessions 자식 개수는 정확. 새 세션 write 전에 count 를 그 값으로 강제
    // 동기화하면 이후 +1 이 정확히 매칭됨. debug room 은 격리되어 있어 안전.
    if (kDebugMode) {
      // final snap = await _sessionsRef.get();
      // final actual = snap.value is Map ? (snap.value as Map).length : 0;
      // await _presenceCountRef.set(actual);
    }
    await sessionRef.onDisconnect().remove();
    await sessionRef.set(payload);
    // 동접 count 증가 + onDisconnect 시 자동 감소 등록 (앱/네트워크 끊김 대비).
    await _presenceCountRef.onDisconnect().set(ServerValue.increment(-1));
    await _presenceCountRef.set(ServerValue.increment(1));
    _sessionId = sessionId;
    _sessionUid = profile.uid;
  }

  @override
  Future<void> clearPresenceSession() async {
    final sessionId = _sessionId;
    if (sessionId == null || sessionId.isEmpty) {
      _sessionUid = null;
      return;
    }

    final sessionRef = _sessionsRef.child(sessionId);
    try {
      await sessionRef.remove();
      // 명시적 종료 — onDisconnect 취소 후 count 직접 감소 (중복 방지).
      await _presenceCountRef.onDisconnect().cancel();
      await _presenceCountRef.set(ServerValue.increment(-1));
    } catch (error, stackTrace) {
      debugPrint(
        'GratitudeSharingService.clearPresenceSession: failed sessionId=$sessionId error=$error',
      );
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    } finally {
      _sessionId = null;
      _sessionUid = null;
    }
  }

  @override
  Stream<int> watchPresenceCount() {
    return _presenceCountRef.onValue
        .map((event) {
          final raw = event.snapshot.value;
          if (raw is int) return raw;
          if (raw is num) return raw.toInt();
          return 0;
        })
        .handleError((error, stackTrace) {
          debugPrint('GratitudeSharingService.watchPresenceCount: $error');
          debugPrintStack(stackTrace: stackTrace);
        });
  }

  @override
  Future<List<PresenceSessionInfo>> fetchRecentSessions({
    int limit = 10,
  }) async {
    final snapshot = await _sessionsRef
        .orderByChild('startedAt')
        .limitToLast(limit)
        .get();
    final raw = snapshot.value;
    if (raw is! Map) return const <PresenceSessionInfo>[];
    final infos = <PresenceSessionInfo>[];
    for (final entry in raw.values) {
      if (entry is! Map) continue;
      final uid = entry['uid'];
      final nickname = entry['nickname'];
      final startedAt = entry['startedAt'];
      if (uid is! String) continue;
      infos.add(
        PresenceSessionInfo(
          uid: uid,
          nickname: nickname is String ? nickname : '',
          startedAt: startedAt is int
              ? startedAt
              : (startedAt is num ? startedAt.toInt() : 0),
        ),
      );
    }
    infos.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return infos;
  }

  @override
  Stream<Set<JournalReactionType>> watchMyReactions({required String entryId}) {
    final user = _authService.currentUser;
    if (user == null) {
      return Stream<Set<JournalReactionType>>.value(
        const <JournalReactionType>{},
      );
    }
    // drift watch. cache miss (null) 만나면 백그라운드 Firestore 1회 read 해서
    // 캐시 채움 — 그러면 drift watch 가 다시 emit 됨.
    return _db.journalEntriesDao
        .watchMyReactions(entryId)
        .asyncMap((json) async {
          if (json == null) {
            await _fetchMyReactionsFromFirestore(
              entryId: entryId,
              uid: user.uid,
            );
            // fetch 후 다음 watch emit 까지 빈 set 으로 응답 — UI 는 곧 갱신됨.
            return const <JournalReactionType>{};
          }
          return _decodeReactionTypes(json);
        })
        .handleError((Object error, StackTrace stackTrace) {
          debugPrint('GratitudeSharingService.watchMyReactions: $error');
          debugPrintStack(stackTrace: stackTrace);
        });
  }

  @override
  Future<void> toggleReaction({
    required String entryId,
    required JournalReactionType type,
  }) async {
    final user = _authService.currentUser;
    if (user == null) {
      throw StateError('No authenticated user.');
    }

    // 이전 캐시 값 보관 — 실패 시 롤백용. null 이면 '아직 fetch 안 함' 상태로 복귀.
    final previousJson = await _db.journalEntriesDao.findMyReactions(entryId);
    final currentTypes = previousJson == null
        ? const <JournalReactionType>{}
        : _decodeReactionTypes(previousJson);
    final nextTypes = Set<JournalReactionType>.from(currentTypes);
    if (nextTypes.contains(type)) {
      nextTypes.remove(type);
    } else {
      nextTypes.add(type);
    }
    final nextJson = _encodeReactionTypes(nextTypes);

    // (1) 로컬 캐시 먼저 — drift watch 가 즉시 emit → UI 즉시 갱신.
    await _db.journalEntriesDao.setMyReactions(
      entryId: entryId,
      typesJson: nextJson,
    );

    // (2) Firestore write. await 하지만 UI 는 (1) 시점에 이미 반영됨.
    try {
      final reactionRef = FirestorePaths.reactions(
        _firestore,
      ).doc(FirestorePaths.reactionDocId(entryId: entryId, uid: user.uid));
      if (nextTypes.isEmpty) {
        await reactionRef.delete();
      } else {
        await reactionRef.set({
          'entryId': entryId,
          'uid': user.uid,
          'types': nextTypes.map((item) => item.value).toList(growable: false),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } catch (error) {
      // (3) Firestore 실패 → drift 를 이전 값으로 되돌림 → watch 가 다시 emit
      // → UI 도 원복. 에러는 caller 에 propagate.
      await _db.journalEntriesDao.setMyReactions(
        entryId: entryId,
        typesJson: previousJson,
      );
      rethrow;
    }
  }

  /// cache miss 시 Firestore 1회 read → drift 에 write.
  Future<void> _fetchMyReactionsFromFirestore({
    required String entryId,
    required String uid,
  }) async {
    try {
      final snapshot = await FirestorePaths.reactions(
        _firestore,
      ).doc(FirestorePaths.reactionDocId(entryId: entryId, uid: uid)).get();
      final types = snapshot.exists
          ? _reactionSetFromSnapshot(snapshot.data())
          : const <JournalReactionType>{};
      await _db.journalEntriesDao.setMyReactions(
        entryId: entryId,
        typesJson: _encodeReactionTypes(types),
      );
    } catch (error, stackTrace) {
      debugPrint(
        'GratitudeSharingService._fetchMyReactionsFromFirestore: $error',
      );
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  String _encodeReactionTypes(Set<JournalReactionType> types) {
    return jsonEncode(types.map((item) => item.value).toList(growable: false));
  }

  Set<JournalReactionType> _decodeReactionTypes(String json) {
    try {
      final decoded = jsonDecode(json);
      if (decoded is! List) return const <JournalReactionType>{};
      final result = <JournalReactionType>{};
      for (final raw in decoded) {
        final type = JournalReactionTypeX.fromValue(raw as String?);
        if (type != null) result.add(type);
      }
      return result;
    } catch (error) {
      debugPrint(
        'GratitudeSharingService._decodeReactionTypes: parse failed: $error',
      );
      return const <JournalReactionType>{};
    }
  }

  Set<JournalReactionType> _reactionSetFromSnapshot(
    Map<String, dynamic>? data,
  ) {
    final rawTypes = data?['types'];
    if (rawTypes is List) {
      final values = <JournalReactionType>{};
      for (final raw in rawTypes) {
        final type = JournalReactionTypeX.fromValue(raw as String?);
        if (type != null) {
          values.add(type);
        }
      }
      return values;
    }

    final singleType = JournalReactionTypeX.fromValue(data?['type'] as String?);
    if (singleType != null) {
      return <JournalReactionType>{singleType};
    }
    return <JournalReactionType>{};
  }
}
