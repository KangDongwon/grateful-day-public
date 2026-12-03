import 'package:drift/drift.dart';

import '../app_database.dart';

part 'journal_entries_dao.g.dart';

@DriftAccessor(tables: [JournalEntries])
class JournalEntriesDao extends DatabaseAccessor<AppDatabase>
    with _$JournalEntriesDaoMixin {
  JournalEntriesDao(super.db);

  /// entry id 로 1행 조회.
  Future<JournalEntryRow?> findById(String id) =>
      (select(journalEntries)..where((t) => t.id.equals(id))).getSingleOrNull();

  /// 여러 entryId 한 번에 조회 — bulk 복원 / staleness 검사 용.
  Future<List<JournalEntryRow>> findByIds(List<String> ids) {
    if (ids.isEmpty) {
      return Future.value(const <JournalEntryRow>[]);
    }
    return (select(journalEntries)..where((t) => t.id.isIn(ids))).get();
  }

  /// entry id 변화 watch.
  Stream<JournalEntryRow?> watchById(String id) => (select(
    journalEntries,
  )..where((t) => t.id.equals(id))).watchSingleOrNull();

  /// 특정 author 의 entry 들을 writtenAt desc 로.
  Future<List<JournalEntryRow>> findByAuthor(String authUid) =>
      (select(journalEntries)
            ..where((t) => t.authUid.equals(authUid))
            ..orderBy([
              (t) => OrderingTerm(
                expression: t.writtenAt,
                mode: OrderingMode.desc,
              ),
            ]))
          .get();

  /// 특정 author 의 entry 변화 watch — writtenAt desc.
  Stream<List<JournalEntryRow>> watchByAuthor(String authUid) =>
      (select(journalEntries)
            ..where((t) => t.authUid.equals(authUid))
            ..orderBy([
              (t) => OrderingTerm(
                expression: t.writtenAt,
                mode: OrderingMode.desc,
              ),
            ]))
          .watch();

  /// 특정 author 의 가장 최근 [limit] 개 entry. 프로필 프리뷰 용도.
  Future<List<JournalEntryRow>> findRecentByAuthor(
    String authUid, {
    required int limit,
  }) =>
      (select(journalEntries)
            ..where((t) => t.authUid.equals(authUid))
            ..orderBy([
              (t) => OrderingTerm(
                expression: t.writtenAt,
                mode: OrderingMode.desc,
              ),
            ])
            ..limit(limit))
          .get();

  /// 특정 author 의 [month] (시작) ~ 다음 월 시작 사이의 entry. 달력 화면용.
  Future<List<JournalEntryRow>> findByAuthorAndMonth({
    required String authUid,
    required DateTime monthStart,
    required DateTime nextMonthStart,
  }) =>
      (select(journalEntries)
            ..where(
              (t) =>
                  t.authUid.equals(authUid) &
                  t.writtenAt.isBiggerOrEqualValue(monthStart) &
                  t.writtenAt.isSmallerThanValue(nextMonthStart),
            )
            ..orderBy([
              (t) => OrderingTerm(
                expression: t.writtenAt,
                mode: OrderingMode.desc,
              ),
            ]))
          .get();

  /// 특정 author 가 entry 를 작성한 distinct yyyy-MM 목록 (asc).
  Future<List<DateTime>> findAuthorMonths(String authUid) async {
    final query = selectOnly(journalEntries)
      ..addColumns([journalEntries.writtenAt])
      ..where(journalEntries.authUid.equals(authUid));
    final rows = await query.get();
    final months = <DateTime>{};
    for (final row in rows) {
      final dt = row.read(journalEntries.writtenAt);
      if (dt == null) continue;
      months.add(DateTime(dt.year, dt.month));
    }
    final sorted = months.toList()..sort();
    return sorted;
  }

  /// upsert — 동일 id 면 갱신.
  Future<void> upsert(JournalEntriesCompanion row) =>
      into(journalEntries).insertOnConflictUpdate(row);

  /// 여러 행 일괄 upsert (트랜잭션).
  Future<void> upsertAll(Iterable<JournalEntriesCompanion> rows) =>
      batch((b) => b.insertAllOnConflictUpdate(journalEntries, rows.toList()));

  /// 내가 이 entry 에 한 reaction JSON 1회 조회. null = 아직 안 fetch.
  Future<String?> findMyReactions(String entryId) async {
    final query = selectOnly(journalEntries)
      ..addColumns([journalEntries.myReactionTypesJson])
      ..where(journalEntries.id.equals(entryId));
    final row = await query.getSingleOrNull();
    return row?.read(journalEntries.myReactionTypesJson);
  }

  /// 특정 entry 의 myReactionTypesJson 변화 watch.
  Stream<String?> watchMyReactions(String entryId) {
    final query = selectOnly(journalEntries)
      ..addColumns([journalEntries.myReactionTypesJson])
      ..where(journalEntries.id.equals(entryId));
    return query.watchSingleOrNull().map(
      (row) => row?.read(journalEntries.myReactionTypesJson),
    );
  }

  /// myReactionTypesJson 만 partial update — entry 의 다른 필드는 안 건드림.
  Future<int> setMyReactions({
    required String entryId,
    required String? typesJson,
  }) {
    return (update(journalEntries)..where((t) => t.id.equals(entryId))).write(
      JournalEntriesCompanion(myReactionTypesJson: Value(typesJson)),
    );
  }

  /// visibleUntil / shouldArchive 만 patch — dew 로 공개기간 연장 직후 사용.
  Future<int> updateVisibility({
    required String id,
    required DateTime visibleUntil,
    required bool shouldArchive,
  }) {
    return (update(journalEntries)..where((t) => t.id.equals(id))).write(
      JournalEntriesCompanion(
        visibleUntil: Value(visibleUntil),
        shouldArchive: Value(shouldArchive),
        cachedAt: Value(DateTime.now()),
      ),
    );
  }

  /// id 로 단일 삭제.
  Future<int> deleteById(String id) =>
      (delete(journalEntries)..where((t) => t.id.equals(id))).go();

  /// 특정 author 의 모든 entry 삭제.
  Future<int> deleteByAuthor(String authUid) =>
      (delete(journalEntries)..where((t) => t.authUid.equals(authUid))).go();

  /// 만료된 (= `visibleUntil` 지난) entry 일괄 삭제. shouldArchive 인 건 보존.
  /// [protectedAuthorUids] 에 본인/관심 AI uid 등을 넘기면 그 author 들은 제외.
  Future<int> deleteExpired({
    required DateTime now,
    Iterable<String> protectedAuthorUids = const <String>[],
  }) {
    final query = delete(journalEntries)
      ..where(
        (t) =>
            t.visibleUntil.isNotNull() &
            t.visibleUntil.isSmallerThanValue(now) &
            t.shouldArchive.equals(false) &
            t.authUid.isNotIn(protectedAuthorUids),
      );
    return query.go();
  }

  /// 본인/AI 가 아닌 other 작성자의 expired entry 들을 일괄 삭제.
  Future<int> deleteExpiredOthers({
    required String selfUid,
    required DateTime now,
  }) {
    return (delete(journalEntries)..where(
          (t) =>
              t.isAi.equals(false) &
              t.authUid.equals(selfUid).not() &
              t.visibleUntil.isNotNull() &
              t.visibleUntil.isSmallerOrEqualValue(now),
        ))
        .go();
  }
}
