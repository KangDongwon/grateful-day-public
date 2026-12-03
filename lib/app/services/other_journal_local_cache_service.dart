import '../db/app_database.dart';
import '../db/journal_entry_mapper.dart';
import '../models/journal_entry.dart';

/// 다른 사용자(일반 유저) 공개 일지 로컬 캐시. self/AI 와 달리 영구 보관이
/// 아니라 주기적 정리 대상 — TTL/eviction 정책은 caller (cleanup runner) 가
/// `JournalEntriesDao.deleteExpired` 등으로 별도 적용.
abstract class OtherJournalLocalCacheService {
  /// 서버에서 받은 일반 사용자 entry 를 캐시. `entry.authUid` = 작성자 uid.
  Future<void> saveEntry(JournalEntry entry);
  Future<void> saveEntries(Iterable<JournalEntry> entries);

  /// 특정 (authorUid, entryId) entry 조회.
  Future<JournalEntry?> getEntry({
    required String authorUid,
    required String entryId,
  });

  /// 특정 사용자의 캐시된 entry 목록 (writtenAt desc).
  Future<List<JournalEntry>> getEntries(String authorUid);

  /// 특정 사용자의 캐시 제거.
  Future<void> clearEntries(String authorUid);

  /// 본인/AI 가 아닌 other 작성자의 visibleUntil 이 지난 entry 들을 일괄 삭제.
  Future<int> deleteExpiredOthers({required String selfUid});
}

/// drift `JournalEntries` 테이블 (self/AI 와 공유) 기반. others 는
/// `isAi=false` + `authUid != selfUid` 로 식별.
class DriftOtherJournalLocalCacheService
    implements OtherJournalLocalCacheService {
  DriftOtherJournalLocalCacheService({required AppDatabase appDatabase})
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
    required String authorUid,
    required String entryId,
  }) async {
    final row = await _db.journalEntriesDao.findById(entryId);
    if (row == null) return null;
    if (row.authUid != authorUid) return null;
    return journalEntryFromRow(row);
  }

  @override
  Future<List<JournalEntry>> getEntries(String authorUid) async {
    final rows = await _db.journalEntriesDao.findByAuthor(authorUid);
    return rows.map(journalEntryFromRow).toList();
  }

  @override
  Future<void> clearEntries(String authorUid) async {
    await _db.journalEntriesDao.deleteByAuthor(authorUid);
  }

  @override
  Future<int> deleteExpiredOthers({required String selfUid}) async {
    return _db.journalEntriesDao.deleteExpiredOthers(
      selfUid: selfUid,
      now: DateTime.now(),
    );
  }
}
