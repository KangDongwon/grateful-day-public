import '../db/app_database.dart';
import '../db/journal_entry_mapper.dart';
import '../models/journal_entry.dart';

/// AI 공개 일지 로컬 영구 캐시. 본인 일지 캐시와 구조 유사하나 mutation 흐름
/// 없음 (서버 fetch 결과 write-through). AI uid 별로 namespacing.
abstract class AiJournalLocalCacheService {
  /// 서버에서 받은 AI entry 를 캐시에 write-through. `entry.authUid` = AI uid.
  Future<void> saveEntry(JournalEntry entry);
  Future<void> saveEntries(Iterable<JournalEntry> entries);

  /// 특정 (aiUid, entryId) 의 entry 1개 조회.
  Future<JournalEntry?> getEntry({
    required String aiUid,
    required String entryId,
  });

  /// 특정 AI 의 모든 캐시된 entry 를 writtenAt desc 로 반환.
  Future<List<JournalEntry>> getEntries(String aiUid);

  /// 특정 AI 가 entry 를 작성한 월 목록 (asc).
  Future<List<DateTime>> getMonthsWithEntries(String aiUid);

  /// 특정 AI 의 [month] 기준 인접 non-empty 월 최대 [maxMonths] 개 범위 entry.
  Future<List<JournalEntry>> getEntriesForMonthWindow({
    required String aiUid,
    required DateTime month,
    int maxMonths = 3,
  });

  /// 특정 AI 의 모든 캐시 제거 (테스트/디버그용).
  Future<void> clearEntries(String aiUid);
}

/// drift `JournalEntries` 테이블 (self 일지와 공유) 기반 영구 캐시.
/// AI entry 는 `isAi=true` + `authUid=aiUid` 로 식별.
class DriftAiJournalLocalCacheService implements AiJournalLocalCacheService {
  DriftAiJournalLocalCacheService({required AppDatabase appDatabase})
    : _db = appDatabase;

  final AppDatabase _db;

  @override
  Future<void> saveEntry(JournalEntry entry) async {
    if (entry.authUid.isEmpty) return;
    await _db.journalEntriesDao.upsert(journalCompanionFromEntry(entry));
  }

  @override
  Future<void> saveEntries(Iterable<JournalEntry> entries) async {
    final companions = entries
        .where((e) => e.authUid.isNotEmpty)
        .map(journalCompanionFromEntry)
        .toList(growable: false);
    if (companions.isEmpty) return;
    await _db.journalEntriesDao.upsertAll(companions);
  }

  @override
  Future<JournalEntry?> getEntry({
    required String aiUid,
    required String entryId,
  }) async {
    final row = await _db.journalEntriesDao.findById(entryId);
    if (row == null) return null;
    // 다른 author 의 entry id 가 들어오면 null (방어).
    if (row.authUid != aiUid) return null;
    return journalEntryFromRow(row);
  }

  @override
  Future<List<JournalEntry>> getEntries(String aiUid) async {
    final rows = await _db.journalEntriesDao.findByAuthor(aiUid);
    return rows.map(journalEntryFromRow).toList();
  }

  @override
  Future<List<DateTime>> getMonthsWithEntries(String aiUid) {
    return _db.journalEntriesDao.findAuthorMonths(aiUid);
  }

  @override
  Future<List<JournalEntry>> getEntriesForMonthWindow({
    required String aiUid,
    required DateTime month,
    int maxMonths = 3,
  }) async {
    final monthsAsc = await _db.journalEntriesDao.findAuthorMonths(aiUid);
    final selected = _selectWindowMonths(
      months: monthsAsc,
      target: month,
      maxMonths: maxMonths,
    );
    final entries = <JournalEntry>[];
    for (final m in selected) {
      final next = DateTime(m.year, m.month + 1);
      final rows = await _db.journalEntriesDao.findByAuthorAndMonth(
        authUid: aiUid,
        monthStart: m,
        nextMonthStart: next,
      );
      entries.addAll(rows.map(journalEntryFromRow));
    }
    return entries;
  }

  @override
  Future<void> clearEntries(String aiUid) async {
    await _db.journalEntriesDao.deleteByAuthor(aiUid);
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
