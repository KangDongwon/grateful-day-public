import 'dart:convert';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../db/app_database.dart';
import '../db/journal_entry_mapper.dart';
import '../models/journal_comment.dart';
import '../models/journal_entry.dart';
import 'auth_service.dart';

abstract class SelfJournalLocalCacheService {
  Future<void> saveEntry(
    JournalEntry entry, {
    bool trackAsRemoteSynced = false,
  });
  Future<Map<String, Set<int>>> getWrittenCalendar();
  Future<void> saveComments(String entryId, List<JournalComment> comments);
  Future<void> deleteEntry(String entryId, {bool untrackRemoteSynced = true});

  /// 특정 entryId 의 캐시 항목 1개 조회. 없으면 null.
  Future<JournalEntry?> getEntry(String entryId);

  /// 기기 캐시에만 있는 일지의 visibleUntil / shouldArchive 를 patch. dew 로
  /// 공개기간 연장 직후 서버 결과와 맞추는 용도.
  Future<void> updateEntryVisibility({
    required String entryId,
    required DateTime visibleUntil,
    required bool shouldArchive,
  });
  Future<List<JournalComment>> getComments(String entryId);
  Future<void> clearRemoteSyncedEntries();
  Future<void> clearCurrentUserCache();
  Future<List<JournalEntry>> getEntries();

  /// 월 인덱스(calendar 키)를 최신 월부터 거슬러 가며 entry 를 누적, 최소
  /// [minCount] 개가 모일 때까지(또는 더 거슬러갈 월이 없을 때까지) 로드.
  Future<List<JournalEntry>> getEntriesAccumulatingForCount(int minCount);

  /// 전체보기 화면용 — 작성된 월 목록(yyyy-MM) 을 asc 정렬해서 반환.
  Future<List<DateTime>> getMonthsWithEntries();

  /// 전체보기 화면용 — [month] 기준 인접한 non-empty 월까지 최대 [maxMonths] 개의
  /// 월에 속한 entry 만 로드. 빈 월은 자동 건너뜀, 경계에선 2개월로 축소.
  Future<List<JournalEntry>> getEntriesForMonthWindow({
    required DateTime month,
    int maxMonths,
  });
  Stream<List<JournalComment>> watchComments(String entryId);
  Stream<List<JournalEntry>> watchEntriesAccumulatingForCount(int minCount);
  Stream<List<JournalEntry>> watchEntriesForMonthWindow({
    required DateTime month,
    int maxMonths,
  });
}

/// 본인 일지 로컬 캐시. entry 본체는 drift (JournalEntries 테이블) 에 저장,
/// comment 는 SharedPreferences 에 저장 (양이 적고 entry 와 분리된 lifecycle).
class DriftSelfJournalLocalCacheService
    implements SelfJournalLocalCacheService {
  DriftSelfJournalLocalCacheService({
    required AuthService authService,
    required AppDatabase appDatabase,
  }) : _authService = authService,
       _db = appDatabase;

  final AuthService _authService;
  final AppDatabase _db;

  @override
  Future<void> saveEntry(
    JournalEntry entry, {
    bool trackAsRemoteSynced = false,
  }) async {
    if (_currentUid == null) {
      return;
    }
    // trackAsRemoteSynced 는 현재 caller 없음 — drift 기반에선 별도 추적 안 함.
    await _db.journalEntriesDao.upsert(journalCompanionFromEntry(entry));
  }

  @override
  Future<Map<String, Set<int>>> getWrittenCalendar() async {
    final uid = _currentUid;
    if (uid == null) {
      return const <String, Set<int>>{};
    }
    final rows = await _db.journalEntriesDao.findByAuthor(uid);
    final result = <String, Set<int>>{};
    for (final row in rows) {
      final key = _calendarDocId(row.writtenAt);
      result.putIfAbsent(key, () => <int>{}).add(row.writtenAt.day);
    }
    return result;
  }

  @override
  Future<void> saveComments(
    String entryId,
    List<JournalComment> comments,
  ) async {
    final uid = _currentUid;
    if (uid == null) {
      return;
    }
    final preferences = await SharedPreferences.getInstance();
    final previousIds =
        preferences.getStringList(_localCommentIdsKey(uid, entryId))?.toSet() ??
        <String>{};
    final nextIds = comments.map((comment) => comment.id).toSet();

    await preferences.setStringList(
      _localCommentIdsKey(uid, entryId),
      comments.map((comment) => comment.id).toList(growable: false),
    );

    for (final comment in comments) {
      await preferences.setString(
        _localCommentKey(uid, entryId, comment.id),
        jsonEncode(comment.toLocalMap()),
      );
    }

    for (final staleId in previousIds.difference(nextIds)) {
      await preferences.remove(_localCommentKey(uid, entryId, staleId));
    }

    _emitComments(entryId);
  }

  @override
  Future<void> deleteEntry(
    String entryId, {
    bool untrackRemoteSynced = true,
  }) async {
    final uid = _currentUid;
    if (uid == null) {
      return;
    }
    await _db.journalEntriesDao.deleteById(entryId);

    // comment 는 pref 기반 — entry 삭제 시 동반 정리.
    final preferences = await SharedPreferences.getInstance();
    final commentIds =
        preferences
            .getStringList(_localCommentIdsKey(uid, entryId))
            ?.toList() ??
        <String>[];
    for (final commentId in commentIds) {
      await preferences.remove(_localCommentKey(uid, entryId, commentId));
    }
    await preferences.remove(_localCommentIdsKey(uid, entryId));

    _emitComments(entryId);
  }

  @override
  Future<void> updateEntryVisibility({
    required String entryId,
    required DateTime visibleUntil,
    required bool shouldArchive,
  }) async {
    final uid = _currentUid;
    if (uid == null) return;
    await _db.journalEntriesDao.updateVisibility(
      id: entryId,
      visibleUntil: visibleUntil,
      shouldArchive: shouldArchive,
    );
  }

  @override
  Future<List<JournalComment>> getComments(String entryId) async {
    final uid = _currentUid;
    if (uid == null) {
      return <JournalComment>[];
    }
    final preferences = await SharedPreferences.getInstance();
    final commentIds =
        preferences
            .getStringList(_localCommentIdsKey(uid, entryId))
            ?.toList() ??
        <String>[];

    final comments = <JournalComment>[];
    for (final commentId in commentIds) {
      final raw = preferences.getString(
        _localCommentKey(uid, entryId, commentId),
      );
      if (raw == null || raw.isEmpty) {
        continue;
      }

      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          comments.add(JournalComment.fromLocalMap(decoded));
        } else if (decoded is Map) {
          comments.add(
            JournalComment.fromLocalMap(Map<String, dynamic>.from(decoded)),
          );
        }
      } catch (_) {
        // Skip malformed local comments and keep the list usable.
      }
    }

    comments.sort((left, right) {
      final leftTime = left.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final rightTime =
          right.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return leftTime.compareTo(rightTime);
    });
    return comments;
  }

  @override
  Future<void> clearRemoteSyncedEntries() async {
    // 현재 caller 없음 — drift 기반에선 별도 추적 안 함. no-op.
  }

  @override
  Future<void> clearCurrentUserCache() async {
    final uid = _currentUid;
    if (uid == null) {
      return;
    }
    await _db.journalEntriesDao.deleteByAuthor(uid);

    // comment 는 pref 기반 — 함께 정리.
    final preferences = await SharedPreferences.getInstance();
    final allKeys = preferences.getKeys();
    final commentKeyPrefix = 'local_journal_comment_${uid}_';
    final commentIdsKeyPrefix = 'local_journal_comment_ids_${uid}_';
    for (final key in allKeys) {
      if (key.startsWith(commentKeyPrefix) ||
          key.startsWith(commentIdsKeyPrefix)) {
        await preferences.remove(key);
      }
    }
  }

  @override
  Future<JournalEntry?> getEntry(String entryId) async {
    final uid = _currentUid;
    if (uid == null) return null;
    final row = await _db.journalEntriesDao.findById(entryId);
    if (row == null) return null;
    // 다른 author 의 entry id 가 들어오면 null (방어).
    if (row.authUid != uid) return null;
    return journalEntryFromRow(row);
  }

  @override
  Future<List<JournalEntry>> getEntries() async {
    final uid = _currentUid;
    if (uid == null) return <JournalEntry>[];
    final rows = await _db.journalEntriesDao.findByAuthor(uid);
    return rows.map(journalEntryFromRow).toList();
  }

  @override
  Future<List<JournalEntry>> getEntriesAccumulatingForCount(
    int minCount,
  ) async {
    final uid = _currentUid;
    if (uid == null) return <JournalEntry>[];
    final monthsAsc = await _db.journalEntriesDao.findAuthorMonths(uid);
    final monthsDesc = monthsAsc.reversed.toList();
    final entries = <JournalEntry>[];
    for (final month in monthsDesc) {
      if (entries.length >= minCount) break;
      final next = DateTime(month.year, month.month + 1);
      final rows = await _db.journalEntriesDao.findByAuthorAndMonth(
        authUid: uid,
        monthStart: month,
        nextMonthStart: next,
      );
      entries.addAll(rows.map(journalEntryFromRow));
    }
    entries.sort((left, right) => right.writtenAt.compareTo(left.writtenAt));
    return entries;
  }

  @override
  Stream<List<JournalEntry>> watchEntriesAccumulatingForCount(
    int minCount,
  ) async* {
    final uid = _currentUid;
    if (uid == null) {
      yield <JournalEntry>[];
      return;
    }
    // DAO watchByAuthor 가 writtenAt desc 로 모든 entry 를 emit — 월 boundary
    // 유지하며 minCount 이상까지 누적.
    await for (final rows in _db.journalEntriesDao.watchByAuthor(uid)) {
      final entries = rows.map(journalEntryFromRow).toList();
      final result = <JournalEntry>[];
      String? thresholdMonthKey;
      for (final entry in entries) {
        final key = _calendarDocId(entry.writtenAt);
        if (thresholdMonthKey != null && key != thresholdMonthKey) {
          break;
        }
        result.add(entry);
        if (result.length >= minCount && thresholdMonthKey == null) {
          thresholdMonthKey = key;
        }
      }
      yield result;
    }
  }

  @override
  Future<List<DateTime>> getMonthsWithEntries() async {
    final uid = _currentUid;
    if (uid == null) return <DateTime>[];
    return _db.journalEntriesDao.findAuthorMonths(uid);
  }

  @override
  Future<List<JournalEntry>> getEntriesForMonthWindow({
    required DateTime month,
    int maxMonths = 3,
  }) async {
    final uid = _currentUid;
    if (uid == null) return <JournalEntry>[];
    final monthsAsc = await _db.journalEntriesDao.findAuthorMonths(uid);
    final selected = _selectWindowMonths(
      months: monthsAsc,
      target: month,
      maxMonths: maxMonths,
    );
    final entries = <JournalEntry>[];
    for (final m in selected) {
      final next = DateTime(m.year, m.month + 1);
      final rows = await _db.journalEntriesDao.findByAuthorAndMonth(
        authUid: uid,
        monthStart: m,
        nextMonthStart: next,
      );
      entries.addAll(rows.map(journalEntryFromRow));
    }
    return entries;
  }

  @override
  Stream<List<JournalEntry>> watchEntriesForMonthWindow({
    required DateTime month,
    int maxMonths = 3,
  }) async* {
    final uid = _currentUid;
    if (uid == null) {
      yield <JournalEntry>[];
      return;
    }
    // entry 변화 시 마다 window 재계산.
    await for (final rows in _db.journalEntriesDao.watchByAuthor(uid)) {
      final allMonths = _distinctMonthsAsc(rows.map((r) => r.writtenAt));
      final selected = _selectWindowMonths(
        months: allMonths,
        target: month,
        maxMonths: maxMonths,
      );
      final selectedKeys = selected.map((m) => _calendarDocId(m)).toSet();
      final filtered = rows
          .where((r) => selectedKeys.contains(_calendarDocId(r.writtenAt)))
          .map(journalEntryFromRow)
          .toList();
      yield filtered;
    }
  }

  @override
  Stream<List<JournalComment>> watchComments(String entryId) async* {
    yield await getComments(entryId);
    yield* _commentEntryIdsController.stream
        .where((id) => id == entryId)
        .asyncMap((_) => getComments(entryId));
  }

  String? get _currentUid => _authService.currentUser?.uid;

  final StreamController<String> _commentEntryIdsController =
      StreamController<String>.broadcast();

  String _localCommentIdsKey(String uid, String entryId) {
    return 'local_journal_comment_ids_${uid}_$entryId';
  }

  String _localCommentKey(String uid, String entryId, String commentId) {
    return 'local_journal_comment_${uid}_${entryId}_$commentId';
  }

  void _emitComments(String entryId) {
    if (_commentEntryIdsController.isClosed) return;
    _commentEntryIdsController.add(entryId);
  }

  String _calendarDocId(DateTime dateTime) {
    final year = dateTime.year.toString().padLeft(4, '0');
    final month = dateTime.month.toString().padLeft(2, '0');
    return '$year$month';
  }

  List<DateTime> _distinctMonthsAsc(Iterable<DateTime> dates) {
    final set = <DateTime>{};
    for (final d in dates) {
      set.add(DateTime(d.year, d.month));
    }
    final list = set.toList()..sort();
    return list;
  }

  /// months (asc) 중 [target] 기준 인접 non-empty 월 최대 [maxMonths] 개 선택.
  List<DateTime> _selectWindowMonths({
    required List<DateTime> months,
    required DateTime target,
    required int maxMonths,
  }) {
    if (months.isEmpty) return <DateTime>[];
    final normalized = DateTime(target.year, target.month);
    var targetIdx = months.indexWhere(
      (m) => m.year == normalized.year && m.month == normalized.month,
    );
    if (targetIdx < 0) {
      // 대상 월이 비어있으면 가장 가까운 non-empty 월을 effective target.
      int nearest = 0;
      int minDiff = -1;
      for (var i = 0; i < months.length; i++) {
        final diff =
            (months[i].millisecondsSinceEpoch -
                    normalized.millisecondsSinceEpoch)
                .abs();
        if (minDiff < 0 || diff < minDiff) {
          minDiff = diff;
          nearest = i;
        }
      }
      targetIdx = nearest;
    }
    final selected = <DateTime>[];
    if (maxMonths >= 3 && targetIdx - 1 >= 0) {
      selected.add(months[targetIdx - 1]);
    }
    selected.add(months[targetIdx]);
    if (maxMonths >= 2 && targetIdx + 1 < months.length) {
      selected.add(months[targetIdx + 1]);
    }
    selected.sort();
    return selected;
  }
}
