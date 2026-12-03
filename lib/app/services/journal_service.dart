import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';

import '../db/app_database.dart';
import '../db/drift_safe.dart';
import '../db/journal_entry_mapper.dart';
import '../models/journal_entry.dart';
import '../models/journal_text_style_range.dart';
import 'auth_service.dart';
import 'last_viewed_public_entry_service.dart';
import 'cf_callable.dart';
import 'firestore_paths.dart';
import 'ai_journal_local_cache_service.dart';
import 'self_journal_local_cache_service.dart';
import 'user_profile_service.dart';

class JournalEntrySaveException implements Exception {
  const JournalEntrySaveException({this.cause});

  final Object? cause;

  @override
  String toString() {
    return 'JournalEntrySaveException(cause: $cause)';
  }
}

/// 오늘 이미 감사일지를 남긴 상태에서 다시 submit 시도했을 때.
/// 클라 UI (`_hasTodayEntry`) 가 실패해 재요청이 들어와도 서버 write 전에
/// 트랜잭션 안에서 catch 되게 하는 방어망.
class JournalAlreadySubmittedTodayException implements Exception {
  const JournalAlreadySubmittedTodayException();

  @override
  String toString() => 'JournalAlreadySubmittedTodayException';
}

class JournalEntriesPage {
  const JournalEntriesPage({
    required this.entries,
    required this.hasMore,
    this.lastDocument,
  });

  final List<JournalEntry> entries;
  final bool hasMore;
  final DocumentSnapshot<Map<String, dynamic>>? lastDocument;
}

abstract class JournalService {
  Future<JournalEntry> submitTodayEntry({
    required String content,
    List<JournalTextStyleRange> contentStyleRanges =
        const <JournalTextStyleRange>[],
  });
  Future<JournalEntry> updateTodayEntry({
    required String content,
    List<JournalTextStyleRange> contentStyleRanges =
        const <JournalTextStyleRange>[],
  });
  Future<JournalEntriesPage> fetchVisibleEntriesPage({
    DocumentSnapshot<Map<String, dynamic>>? startAfterDocument,
    String? authorUid,
    int limit = 20,
  });
  Stream<JournalEntry?> watchTodayEntry();
  Stream<JournalEntry?> watchExpiringTodayEntry({
    required int minContentLength,
  });
  Future<void> deleteTodayEntry();
  Future<void> syncEntryToLocalCache({required String entryId});

  /// 이슬로 공개기간 연장 성공 후 로컬 `public_journal_indexes` 즉시 반영.
  /// - 이미 인덱스에 있는 경우 (연장) → position 유지 · visibleUntil ·
  ///   contentLength 만 갱신.
  /// - 인덱스에 없는 경우 (republish) → 본인 write 처럼 lastViewed 다음 위치
  ///   에 삽입 + 자동 "읽음" 처리.
  Future<void> applyLocalIndexAfterDewExtend({
    required String entryId,
    required int contentLength,
    required DateTime visibleUntil,
  });

  /// AI 의 entry 를 archive (users/{aiUid}/archive_journal_entries) → public
  /// 순으로 Firestore 에서 찾아 AI 로컬 캐시에 저장. 찾으면 entry 반환, 없으면 null.
  Future<JournalEntry?> fetchAndCacheAiEntry({
    required String aiUid,
    required String entryId,
  });

  /// 공개 entry 1개를 캐시 우선으로 조회. drift 에 있으면 그대로, 없으면
  /// `public_journal_entries/{entryId}` 1 회 fetch 후 캐시에 저장하고 반환.
  /// 존재 안 하면 null.
  Future<JournalEntry?> fetchPublicEntryCachedFirst({required String entryId});

  /// 공개 entry 여러 개를 캐시 우선으로 일괄 조회. drift `WHERE id IN (...)` +
  /// Firestore `whereIn` 으로 1 + chunk N 회 round-trip. 입력 ID 순서를 그대로
  /// 유지해 반환. 존재 안 하는 entry 는 null + 인덱스에서 자체 정리.
  Future<List<JournalEntry?>> fetchPublicEntriesCachedFirst({
    required List<String> entryIds,
  });

  /// Update the cached author snapshot (`authorNickname`,
  /// `authorCountryCode`, `authorProfilePath`) on every currently-visible
  /// public entry owned by the signed-in user. Called after the user edits
  /// their profile so the public feed reflects the new values without
  /// waiting for entries to expire and be re-written.
  Future<void> syncCurrentUserAuthorSnapshotOnVisibleEntries({
    required String nickname,
    required String countryCode,
    required String? photoPath,
  });
}

class FirebaseJournalService implements JournalService {
  FirebaseJournalService({
    required AuthService authService,
    required SelfJournalLocalCacheService journalLocalCacheService,
    required AiJournalLocalCacheService aiJournalLocalCacheService,
    required AppDatabase appDatabase,
    required LastViewedPublicEntryService lastViewedPublicEntryService,
    // ignore: avoid_unused_constructor_parameters
    UserProfileService? userProfileService,
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
  }) : _authService = authService,
       _journalLocalCacheService = journalLocalCacheService,
       _aiJournalLocalCacheService = aiJournalLocalCacheService,
       _db = appDatabase,
       _lastViewed = lastViewedPublicEntryService,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _functions =
           functions ??
           FirebaseFunctions.instanceFor(region: 'asia-northeast3');

  final AuthService _authService;
  final SelfJournalLocalCacheService _journalLocalCacheService;
  final AiJournalLocalCacheService _aiJournalLocalCacheService;
  final AppDatabase _db;
  final LastViewedPublicEntryService _lastViewed;
  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;

  @override
  Future<JournalEntriesPage> fetchVisibleEntriesPage({
    DocumentSnapshot<Map<String, dynamic>>? startAfterDocument,
    String? authorUid,
    int limit = 20,
  }) async {
    const batchSize = 20;
    final now = DateTime.now();
    final trimmedAuthorUid = authorUid?.trim();
    debugPrint(
      'JournalService.fetchVisibleEntriesPage: start limit=$limit authorUid=$trimmedAuthorUid startAfter=${startAfterDocument?.id}',
    );
    final collected = <JournalEntry>[];
    DocumentSnapshot<Map<String, dynamic>>? cursor = startAfterDocument;
    bool hasMore = true;

    while (collected.length < limit && hasMore) {
      Query<Map<String, dynamic>> query = _firestore.collection(
        FirestorePaths.publicJournalEntriesCollection,
      );
      if (trimmedAuthorUid != null && trimmedAuthorUid.isNotEmpty) {
        query = query.where('authUid', isEqualTo: trimmedAuthorUid);
      } else {
        // `where('visibleUntil' >)` 부등식 필터를 쓸 때는 동일 필드로 명시
        // orderBy 가 있어야 startAfterDocument 페이지네이션이 동작한다.
        query = query
            .where('visibleUntil', isGreaterThan: Timestamp.fromDate(now))
            .orderBy('visibleUntil', descending: true);
      }
      query = query.limit(batchSize);

      if (cursor != null) {
        query = query.startAfterDocument(cursor);
      }

      QuerySnapshot<Map<String, dynamic>> snapshot;
      try {
        snapshot = await query.get();
      } catch (error, stackTrace) {
        debugPrint(
          'JournalService.fetchVisibleEntriesPage: query failed cursor=${cursor?.id} limit=$batchSize authorUid=$trimmedAuthorUid error=$error',
        );
        debugPrintStack(stackTrace: stackTrace);
        rethrow;
      }
      if (snapshot.docs.isEmpty) {
        hasMore = false;
        break;
      }

      int? breakIndex;
      for (var i = 0; i < snapshot.docs.length; i++) {
        final document = snapshot.docs[i];
        final entry = JournalEntry.fromFirestore(document);
        if (entry.visibleUntil?.isAfter(now) == true) {
          collected.add(entry);
          if (collected.length == limit) {
            breakIndex = i;
            break;
          }
        }
      }

      if (breakIndex != null) {
        // caller limit 도달로 중단 — cursor는 마지막 수집한 doc, 같은 batch에
        // 남은 doc이 있거나 batch가 가득 찼으면 더 있을 수 있음.
        cursor = snapshot.docs[breakIndex];
        hasMore =
            breakIndex < snapshot.docs.length - 1 ||
            snapshot.docs.length == batchSize;
      } else {
        cursor = snapshot.docs.last;
        hasMore = snapshot.docs.length == batchSize;
      }
    }

    debugPrint(
      'JournalService.fetchVisibleEntriesPage: success entries=${collected.length} hasMore=$hasMore authorUid=$trimmedAuthorUid lastDocument=${cursor?.id}',
    );

    // AI entry 는 영구 캐시 (write-through).
    final aiEntries = collected.where((e) => e.isAI).toList(growable: false);
    if (aiEntries.isNotEmpty) {
      try {
        await _aiJournalLocalCacheService.saveEntries(aiEntries);
      } catch (error, stackTrace) {
        debugPrint(
          'JournalService.fetchVisibleEntriesPage: AI cache write failed error=$error',
        );
        debugPrintStack(stackTrace: stackTrace);
      }
    }

    return JournalEntriesPage(
      entries: collected,
      hasMore: hasMore,
      lastDocument: cursor,
    );
  }

  @override
  Future<JournalEntry> submitTodayEntry({
    required String content,
    List<JournalTextStyleRange> contentStyleRanges =
        const <JournalTextStyleRange>[],
  }) async {
    final user = _authService.currentUser;
    if (user == null) {
      throw StateError('No authenticated user.');
    }

    final trimmedContent = content.trim();
    if (trimmedContent.isEmpty) {
      throw ArgumentError('Journal content must not be empty.');
    }

    final writtenAt = DateTime.now();
    final writtenDay = DateTime(writtenAt.year, writtenAt.month, writtenAt.day);
    final userRef = FirestorePaths.users(_firestore).doc(user.uid);
    final userPrivateRef = FirestorePaths.userPrivate(_firestore).doc(user.uid);
    // author snapshot (nickname · photo · country) 는 트랜잭션 밖에서 읽어도
    // 무방 — race 로 살짝 stale 해도 문제 없음. 원자성 필요한 건 entry
    // 존재 여부 + user_private 쓰기.
    final userSnapshot = await userRef.get();
    final userData = userSnapshot.data() ?? <String, dynamic>{};
    final entry = JournalEntry.forCurrentUser(
      user: user,
      authorNickname: userData['nickname'] as String? ?? '',
      authorProfilePath: userData['photoPath'] as String?,
      authorCountryCode: userData['countryCode'] as String? ?? '',
      content: trimmedContent,
      contentStyleRanges: contentStyleRanges,
      writtenAt: writtenAt,
    );
    debugPrint(
      'JournalService.submitTodayEntry: start uid=${user.uid} entryId=${entry.id} contentLength=${entry.contentLength}',
    );

    try {
      final entryRef = FirestorePaths.publicJournalEntries(
        _firestore,
      ).doc(entry.id);

      // 트랜잭션 안에서 entry 존재 여부 확인 → 이미 있으면 재submit 거부.
      // 클라 UI (`_hasTodayEntry`) 가 실패해도 서버측 원자적 방어.
      await _firestore.runTransaction((tx) async {
        final entrySnap = await tx.get(entryRef);
        if (entrySnap.exists) {
          throw const JournalAlreadySubmittedTodayException();
        }
        final privateSnap = await tx.get(userPrivateRef);
        final previousLastWrittenAt =
            (privateSnap.data()?['lastJournalWrittenAt'] as Timestamp?)
                ?.toDate();
        tx.set(entryRef, entry.toFirestoreMap(), SetOptions(merge: true));
        tx.set(userPrivateRef, {
          'journalWrittenCount': FieldValue.increment(1),
          'previousJournalWrittenAt': previousLastWrittenAt == null
              ? FieldValue.delete()
              : Timestamp.fromDate(previousLastWrittenAt),
          'lastJournalWrittenAt': Timestamp.fromDate(entry.writtenAt),
          'lastBalanceEvaluatedAt': Timestamp.fromDate(writtenDay),
          'streakBalance': FieldValue.increment(1),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      });
      debugPrint(
        'JournalService.submitTodayEntry: firestore commit success entryId=${entry.id}',
      );
      await DriftSafe.run(
        'submitTodayEntry.localCache(${entry.id})',
        () => _journalLocalCacheService.saveEntry(entry),
      );
      // 인덱스 캐시에 mid-position 삽입 — lastViewedEntryId 바로 다음 위치에
      // 오도록 fractional position 계산. 그리고 새 entry 를 자동 "읽음"
      // 처리 (lastViewedEntryId = new.id). 다음 refresh 때 _mergeOrdered 가
      // 이 순서를 유지.
      //
      // cachedAt 은 "서버 인덱스와 마지막으로 동기화된 시점" 의미로 사용됨
      // (ensureCached 의 1시간 TTL 판정 기준). 본인 write 로 인해 이 값이
      // now 로 튀면 다른 유저/admin 변경분 감지가 1시간 지연됨 → 기존
      // MAX(cachedAt) 을 유지해 TTL timer 리셋 방지.
      await DriftSafe.run(
        'submitTodayEntry.publicIndex(${entry.id})',
        () async {
          final targetPos = await _computeSelfWriteIndexPosition(entry.id);
          final syncedAt =
              await _db.publicJournalIndexesDao.latestCachedAt() ??
              DateTime.fromMillisecondsSinceEpoch(0);
          await _db.publicJournalIndexesDao.upsert(
            PublicJournalIndexesCompanion(
              entryId: Value(entry.id),
              contentLength: Value(entry.contentLength),
              visibleUntil: Value(entry.visibleUntil),
              cachedAt: Value(syncedAt),
              position: Value(targetPos),
            ),
          );
          await _lastViewed.save(entry.id);
        },
      );
      return entry;
    } catch (error) {
      debugPrint(
        'JournalService.submitTodayEntry: failed entryId=${entry.id} error=$error',
      );
      // 이미 오늘 씀 에러는 그대로 전파 — 호출부가 UI 상 안내 가능.
      if (error is JournalAlreadySubmittedTodayException) rethrow;
      throw JournalEntrySaveException(cause: error);
    }
  }

  @override
  Future<void> applyLocalIndexAfterDewExtend({
    required String entryId,
    required int contentLength,
    required DateTime visibleUntil,
  }) async {
    await DriftSafe.run('extendDew.publicIndex($entryId)', () async {
      // cachedAt 은 서버 인덱스와 마지막 sync 시점 의미 — 본인 mutation 으로
      // 튀지 않도록 기존 MAX(cachedAt) 유지 (ensureCached 의 TTL 판정 기준).
      final syncedAt =
          await _db.publicJournalIndexesDao.latestCachedAt() ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final existing = await _db.publicJournalIndexesDao.findByEntryId(entryId);
      if (existing != null) {
        // 연장 케이스 — 이미 인덱스에 있음. position 은 그대로 두고 visibleUntil
        // / contentLength / cachedAt 만 갱신.
        await _db.publicJournalIndexesDao.upsert(
          PublicJournalIndexesCompanion(
            entryId: Value(entryId),
            contentLength: Value(contentLength),
            visibleUntil: Value(visibleUntil),
            cachedAt: Value(syncedAt),
          ),
        );
        return;
      }
      // republish 케이스 — 새로 삽입. 본인 write 와 동일한 mid-position 규칙:
      // lastViewedEntryId 다음 위치. 그리고 방금 게시한 본인 일지를 자동
      // "읽음" 처리해 다음 refresh 때 _mergeOrdered 가 이 순서를 유지.
      final position = await _computeSelfWriteIndexPosition(entryId);
      await _db.publicJournalIndexesDao.upsert(
        PublicJournalIndexesCompanion(
          entryId: Value(entryId),
          contentLength: Value(contentLength),
          visibleUntil: Value(visibleUntil),
          cachedAt: Value(syncedAt),
          position: Value(position),
        ),
      );
      await _lastViewed.save(entryId);
    });
  }

  /// 본인이 방금 작성한 [newEntryId] 를 인덱스 어느 position 에 넣을지 결정.
  /// - lastViewedEntryId 가 인덱스에 있으면 → 그 다음 위치 (viewed + next) / 2.
  /// - lastViewedEntryId 가 없거나 인덱스에 없으면 → 인덱스 최소값 - 1 (맨 앞).
  /// - 인덱스가 비었으면 → 0.0.
  Future<double> _computeSelfWriteIndexPosition(String newEntryId) async {
    final rows = await _db.publicJournalIndexesDao.all();
    if (rows.isEmpty) return 0.0;
    final lastViewedEntryId = await _lastViewed.load();
    if (lastViewedEntryId == null) {
      // 아무것도 안 봤음 → 맨 앞.
      return rows.first.position - 1;
    }
    final viewedIdx = rows.indexWhere((r) => r.entryId == lastViewedEntryId);
    if (viewedIdx < 0) {
      // 저장된 lastViewed 가 현재 인덱스에 없음 → 맨 앞.
      return rows.first.position - 1;
    }
    final viewedPos = rows[viewedIdx].position;
    if (viewedIdx + 1 >= rows.length) {
      // lastViewed 가 마지막 → 그 뒤에 append.
      return viewedPos + 1;
    }
    final nextPos = rows[viewedIdx + 1].position;
    return (viewedPos + nextPos) / 2;
  }

  @override
  Future<JournalEntry> updateTodayEntry({
    required String content,
    List<JournalTextStyleRange> contentStyleRanges =
        const <JournalTextStyleRange>[],
  }) async {
    final trimmedContent = content.trim();
    if (trimmedContent.isEmpty) {
      throw ArgumentError('Journal content must not be empty.');
    }

    debugPrint(
      'JournalService.updateTodayEntry: calling updateOwnTodayJournalEntry contentLength=${trimmedContent.characters.length}',
    );

    // 수정 이력 diff 시각화 — 작성자 본인 로컬 drift 에서만 관리.
    // CF 호출 전에 현재 로컬 content 를 캡처해뒀다가, 성공 후 previousContent
    // 로 세팅. 서버 · 타인 캐시에는 저장되지 않음 (privacy).
    final user = _authService.currentUser;
    if (user == null) {
      throw StateError('No authenticated user.');
    }
    final today = DateTime.now();
    final entryId = JournalEntry.buildId(uid: user.uid, writtenAt: today);
    String? capturedPreviousContent;
    try {
      final existingRow = await _db.journalEntriesDao.findById(entryId);
      capturedPreviousContent = existingRow?.content;
    } catch (error) {
      debugPrint(
        'JournalService.updateTodayEntry: previous content capture failed error=$error',
      );
    }

    int? indexUpdatedAtMs;
    try {
      final result = await _functions
          .callableWithDebugFlag('updateOwnTodayJournalEntry')
          .call({
            'content': trimmedContent,
            'contentStyleRanges': contentStyleRanges
                .map((r) => r.toMap())
                .toList(growable: false),
          });
      final data = result.data;
      if (data is Map) {
        indexUpdatedAtMs = (data['indexUpdatedAtMs'] as num?)?.toInt();
      }
    } on FirebaseFunctionsException catch (error) {
      debugPrint(
        'JournalService.updateTodayEntry: CF failed code=${error.code} message=${error.message}',
      );
      throw JournalEntrySaveException(cause: error);
    } catch (error) {
      debugPrint('JournalService.updateTodayEntry: CF failed error=$error');
      throw JournalEntrySaveException(cause: error);
    }

    // CF 가 entry + index 까지 commit 했으니, 현재 캐노니컬 entry 를 한 번 더
    // 받아와 로컬 캐시 갱신 후 반환.
    final entryRef = FirestorePaths.publicJournalEntries(
      _firestore,
    ).doc(entryId);
    final snapshot = await entryRef.get();
    if (!snapshot.exists) {
      throw JournalEntrySaveException(
        cause: StateError('Updated entry not found after CF commit.'),
      );
    }
    // previousContent 는 서버에 없음 — 위에서 캡처한 이전 로컬 content 를
    // entry 에 얹어서 drift 에 저장 (작성자 본인 로컬에서만 diff 시각화).
    final entry = JournalEntry.fromFirestore(
      snapshot,
    ).copyWith(previousContent: capturedPreviousContent);
    await DriftSafe.run(
      'updateTodayEntry.localCache(${entry.id})',
      () => _journalLocalCacheService.saveEntry(entry),
    );
    // CF 가 patch 한 server timestamp 로 drift 인덱스 contentLength/updatedAt
    // 동기화 — sharing 화면이 인덱스 watch 의 changed 분기로 reactive 갱신.
    // cachedAt 은 서버 인덱스와 마지막 sync 시점 의미로 사용됨 (ensureCached 의
    // TTL 판정 기준). 본인 update 로 인해 튀지 않도록 기존 MAX(cachedAt) 유지.
    if (indexUpdatedAtMs != null) {
      final serverUpdatedAt = DateTime.fromMillisecondsSinceEpoch(
        indexUpdatedAtMs,
      );
      await DriftSafe.run(
        'updateTodayEntry.publicIndex(${entry.id})',
        () async {
          final syncedAt =
              await _db.publicJournalIndexesDao.latestCachedAt() ??
              DateTime.fromMillisecondsSinceEpoch(0);
          await _db.publicJournalIndexesDao.upsert(
            PublicJournalIndexesCompanion(
              entryId: Value(entry.id),
              contentLength: Value(entry.contentLength),
              updatedAt: Value(serverUpdatedAt),
              cachedAt: Value(syncedAt),
            ),
          );
        },
      );
    }
    return entry;
  }

  @override
  Stream<JournalEntry?> watchTodayEntry() {
    final user = _authService.currentUser;
    if (user == null) {
      debugPrint('JournalService.watchTodayEntry: no authenticated user');
      return Stream<JournalEntry?>.value(null);
    }

    final today = DateTime.now();
    final entryId = JournalEntry.buildId(uid: user.uid, writtenAt: today);
    debugPrint(
      'JournalService.watchTodayEntry: subscribing uid=${user.uid} entryId=$entryId',
    );
    return _firestore
        .collection(FirestorePaths.publicJournalEntriesCollection)
        .doc(entryId)
        .snapshots()
        .asyncMap((document) async {
          if (!document.exists) {
            debugPrint(
              'JournalService.watchTodayEntry: entry missing entryId=$entryId',
            );
            return null;
          }
          final entry = JournalEntry.fromFirestore(document);
          debugPrint(
            'JournalService.watchTodayEntry: snapshot received entryId=${entry.id}',
          );
          try {
            debugPrint(
              'JournalService.watchTodayEntry: retrying local cache sync entryId=${entry.id}',
            );
            await _journalLocalCacheService.saveEntry(entry);
            debugPrint(
              'JournalService.watchTodayEntry: local cache sync success entryId=${entry.id}',
            );
          } catch (error, stackTrace) {
            debugPrint(
              'JournalService.watchTodayEntry: local cache sync failed for ${entry.id}: $error',
            );
            debugPrintStack(stackTrace: stackTrace);
          }
          return entry;
        })
        .handleError((error, stackTrace) {
          debugPrint(
            'JournalService.watchTodayEntry: stream error entryId=$entryId error=$error',
          );
          debugPrintStack(stackTrace: stackTrace);
        });
  }

  @override
  Stream<JournalEntry?> watchExpiringTodayEntry({
    required int minContentLength,
  }) {
    final user = _authService.currentUser;
    if (user == null) {
      return Stream<JournalEntry?>.value(null);
    }

    return _firestore
        .collection(FirestorePaths.publicJournalEntriesCollection)
        .where('authUid', isEqualTo: user.uid)
        .snapshots()
        .map((snapshot) {
          final now = DateTime.now();
          final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);
          final matches = snapshot.docs
              .map(JournalEntry.fromFirestore)
              .where(
                (entry) =>
                    entry.contentLength >= minContentLength &&
                    entry.visibleUntil?.isAfter(now) == true &&
                    entry.visibleUntil?.isAfter(todayEnd) != true,
              )
              .toList(growable: false);
          return matches.isEmpty ? null : matches.first;
        })
        .handleError((error, stackTrace) {
          debugPrint('JournalService.watchExpiringTodayEntry: error=$error');
          debugPrintStack(stackTrace: stackTrace);
        });
  }

  @override
  Future<void> deleteTodayEntry() async {
    final user = _authService.currentUser;
    if (user == null) {
      throw StateError('No authenticated user.');
    }
    final today = DateTime.now();
    final entryId = JournalEntry.buildId(uid: user.uid, writtenAt: today);
    debugPrint(
      'JournalService.deleteTodayEntry: calling deleteOwnTodayJournalEntry uid=${user.uid} entryId=$entryId',
    );

    try {
      await _functions
          .callableWithDebugFlag('deleteOwnTodayJournalEntry')
          .call();
    } on FirebaseFunctionsException catch (error) {
      debugPrint(
        'JournalService.deleteTodayEntry: CF failed code=${error.code} message=${error.message}',
      );
      rethrow;
    } catch (error) {
      debugPrint('JournalService.deleteTodayEntry: CF failed error=$error');
      rethrow;
    }

    await DriftSafe.run(
      'deleteTodayEntry.localCache($entryId)',
      () => _journalLocalCacheService.deleteEntry(entryId),
    );
    await DriftSafe.run(
      'deleteTodayEntry.publicIndex($entryId)',
      () => _db.publicJournalIndexesDao.deleteById(entryId),
    );
  }

  @override
  Future<void> syncEntryToLocalCache({required String entryId}) async {
    // public 우선 → 없으면 본인 user_private 아카이브 fallback. 두 곳 모두
    // 없으면 동기화할 게 없음.
    DocumentSnapshot<Map<String, dynamic>> snapshot = await _firestore
        .collection(FirestorePaths.publicJournalEntriesCollection)
        .doc(entryId)
        .get();
    if (!snapshot.exists) {
      final user = _authService.currentUser;
      if (user == null) return;
      // 일반 계정 archive (user_private 하위) → 없으면 AI 계정 archive (users 하위).
      snapshot = await FirestorePaths.archiveJournalEntries(
        _firestore,
        uid: user.uid,
        isAi: false,
      ).doc(entryId).get();
      if (!snapshot.exists) {
        snapshot = await FirestorePaths.archiveJournalEntries(
          _firestore,
          uid: user.uid,
          isAi: true,
        ).doc(entryId).get();
      }
      if (!snapshot.exists) return;
    }
    final entry = JournalEntry.fromFirestore(snapshot);
    try {
      await _journalLocalCacheService.saveEntry(entry);
    } catch (error, stackTrace) {
      debugPrint(
        'JournalService: syncEntryToLocalCache failed for $entryId: $error',
      );
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  @override
  Future<JournalEntry?> fetchAndCacheAiEntry({
    required String aiUid,
    required String entryId,
  }) async {
    DocumentSnapshot<Map<String, dynamic>> snapshot =
        await FirestorePaths.archiveJournalEntries(
          _firestore,
          uid: aiUid,
          isAi: true,
        ).doc(entryId).get();
    if (!snapshot.exists) {
      snapshot = await _firestore
          .collection(FirestorePaths.publicJournalEntriesCollection)
          .doc(entryId)
          .get();
    }
    if (!snapshot.exists) return null;
    final entry = JournalEntry.fromFirestore(snapshot);
    try {
      await _aiJournalLocalCacheService.saveEntry(entry);
    } catch (error, stackTrace) {
      debugPrint(
        'JournalService.fetchAndCacheAiEntry: cache write failed for $entryId: $error',
      );
      debugPrintStack(stackTrace: stackTrace);
    }
    return entry;
  }

  @override
  Future<JournalEntry?> fetchPublicEntryCachedFirst({
    required String entryId,
  }) async {
    try {
      final row = await _db.journalEntriesDao.findById(entryId);
      if (row != null) {
        // 인덱스의 updatedAt 이 더 신선하면 캐시 stale → Firestore 재 fetch.
        final indexRow = await _db.publicJournalIndexesDao.findByEntryId(
          entryId,
        );
        final indexUpdatedAt = indexRow?.updatedAt;
        final stale =
            indexUpdatedAt != null && indexUpdatedAt.isAfter(row.cachedAt);
        if (!stale) return journalEntryFromRow(row);
      }
    } catch (error, stackTrace) {
      debugPrint(
        'JournalService.fetchPublicEntryCachedFirst: cache read failed for $entryId: $error',
      );
      debugPrintStack(stackTrace: stackTrace);
    }
    final snapshot = await _firestore
        .collection(FirestorePaths.publicJournalEntriesCollection)
        .doc(entryId)
        .get();
    if (!snapshot.exists) {
      // 인덱스에는 있는데 본문이 없음 → 만료/삭제 된 stale 항목. 로컬 인덱스에서 제거.
      try {
        await _db.publicJournalIndexesDao.deleteById(entryId);
      } catch (error, stackTrace) {
        debugPrint(
          'JournalService.fetchPublicEntryCachedFirst: stale index cleanup failed for $entryId: $error',
        );
        debugPrintStack(stackTrace: stackTrace);
      }
      return null;
    }
    final entry = JournalEntry.fromFirestore(snapshot);
    try {
      await _db.journalEntriesDao.upsert(journalCompanionFromEntry(entry));
    } catch (error, stackTrace) {
      debugPrint(
        'JournalService.fetchPublicEntryCachedFirst: cache write failed for $entryId: $error',
      );
      debugPrintStack(stackTrace: stackTrace);
    }
    return entry;
  }

  @override
  Future<List<JournalEntry?>> fetchPublicEntriesCachedFirst({
    required List<String> entryIds,
  }) async {
    if (entryIds.isEmpty) return const <JournalEntry?>[];

    final result = <String, JournalEntry?>{};
    final needsFetch = <String>[];

    // 1. drift 캐시 + 인덱스 staleness 정보 한 번에.
    try {
      final cachedRows = await _db.journalEntriesDao.findByIds(entryIds);
      final indexRows = await _db.publicJournalIndexesDao.findByEntryIds(
        entryIds,
      );
      final cachedById = <String, JournalEntryRow>{
        for (final r in cachedRows) r.id: r,
      };
      final indexById = <String, PublicJournalIndexRow>{
        for (final r in indexRows) r.entryId: r,
      };
      for (final id in entryIds) {
        final row = cachedById[id];
        if (row == null) {
          needsFetch.add(id);
          continue;
        }
        final indexUpdatedAt = indexById[id]?.updatedAt;
        final stale =
            indexUpdatedAt != null && indexUpdatedAt.isAfter(row.cachedAt);
        if (stale) {
          needsFetch.add(id);
        } else {
          result[id] = journalEntryFromRow(row);
        }
      }
    } catch (error, stackTrace) {
      debugPrint(
        'JournalService.fetchPublicEntriesCachedFirst: bulk cache read failed: $error',
      );
      debugPrintStack(stackTrace: stackTrace);
      // cache 읽기 실패 → 전부 Firestore 로.
      needsFetch
        ..clear()
        ..addAll(entryIds);
    }

    // 2. Firestore whereIn — chunk 30 (Firestore limit) 으로 병렬.
    if (needsFetch.isNotEmpty) {
      const chunkSize = 30;
      final fetched = <JournalEntry>[];
      final missing = <String>[];
      final chunks = <List<String>>[];
      for (var i = 0; i < needsFetch.length; i += chunkSize) {
        chunks.add(
          needsFetch.sublist(i, (i + chunkSize).clamp(0, needsFetch.length)),
        );
      }
      try {
        final snapshots = await Future.wait(
          chunks.map(
            (chunk) => _firestore
                .collection(FirestorePaths.publicJournalEntriesCollection)
                .where(FieldPath.documentId, whereIn: chunk)
                .get(),
          ),
        );
        final receivedIds = <String>{};
        for (final snap in snapshots) {
          for (final doc in snap.docs) {
            final entry = JournalEntry.fromFirestore(doc);
            fetched.add(entry);
            result[doc.id] = entry;
            receivedIds.add(doc.id);
          }
        }
        for (final id in needsFetch) {
          if (!receivedIds.contains(id)) {
            result[id] = null;
            missing.add(id);
          }
        }
      } catch (error, stackTrace) {
        debugPrint(
          'JournalService.fetchPublicEntriesCachedFirst: Firestore bulk fetch failed: $error',
        );
        debugPrintStack(stackTrace: stackTrace);
        // 못 받은 id 들은 null 로.
        for (final id in needsFetch) {
          result.putIfAbsent(id, () => null);
        }
      }

      // 3. drift 캐시에 일괄 upsert.
      if (fetched.isNotEmpty) {
        try {
          await _db.journalEntriesDao.upsertAll(
            fetched.map(journalCompanionFromEntry),
          );
        } catch (error, stackTrace) {
          debugPrint(
            'JournalService.fetchPublicEntriesCachedFirst: bulk cache write failed: $error',
          );
          debugPrintStack(stackTrace: stackTrace);
        }
      }
      // 4. doc 없음 id 들 — 인덱스에서도 정리 (단건 fetchPublicEntryCachedFirst 와 같은 정책).
      for (final id in missing) {
        try {
          await _db.publicJournalIndexesDao.deleteById(id);
        } catch (error, stackTrace) {
          debugPrint(
            'JournalService.fetchPublicEntriesCachedFirst: stale index cleanup failed for $id: $error',
          );
          debugPrintStack(stackTrace: stackTrace);
        }
      }
    }

    // 5. 입력 순서 유지하며 반환.
    return entryIds.map((id) => result[id]).toList(growable: false);
  }

  @override
  Future<void> syncCurrentUserAuthorSnapshotOnVisibleEntries({
    required String nickname,
    required String countryCode,
    required String? photoPath,
  }) async {
    final user = _authService.currentUser;
    if (user == null) {
      return;
    }
    final now = Timestamp.fromDate(DateTime.now());
    final query = _firestore
        .collection(FirestorePaths.publicJournalEntriesCollection)
        .where('authUid', isEqualTo: user.uid)
        .where('visibleUntil', isGreaterThan: now);
    final snapshot = await query.get();
    if (snapshot.docs.isEmpty) {
      debugPrint(
        'JournalService.syncCurrentUserAuthorSnapshotOnVisibleEntries: '
        'no visible entries for uid=${user.uid}',
      );
      return;
    }

    final batch = _firestore.batch();
    for (final doc in snapshot.docs) {
      batch.update(doc.reference, {
        'authorNickname': nickname,
        'authorCountryCode': countryCode,
        'authorProfilePath': photoPath,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    try {
      await batch.commit();
      debugPrint(
        'JournalService.syncCurrentUserAuthorSnapshotOnVisibleEntries: '
        'updated ${snapshot.docs.length} entries for uid=${user.uid}',
      );
    } catch (error, stackTrace) {
      debugPrint(
        'JournalService.syncCurrentUserAuthorSnapshotOnVisibleEntries: '
        'batch failed uid=${user.uid} error=$error',
      );
      debugPrintStack(stackTrace: stackTrace);
    }
  }
}
