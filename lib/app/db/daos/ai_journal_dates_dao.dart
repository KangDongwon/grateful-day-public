import 'package:drift/drift.dart';

import '../app_database.dart';

part 'ai_journal_dates_dao.g.dart';

@DriftAccessor(tables: [AiJournalDates])
class AiJournalDatesDao extends DatabaseAccessor<AppDatabase>
    with _$AiJournalDatesDaoMixin {
  AiJournalDatesDao(super.db);

  /// 특정 AI 의 전체 작성일.
  Future<List<AiJournalDateRow>> findByAi(String aiUid) =>
      (select(aiJournalDates)
            ..where((t) => t.aiUid.equals(aiUid))
            ..orderBy([
              (t) => OrderingTerm(expression: t.year, mode: OrderingMode.desc),
              (t) => OrderingTerm(expression: t.month, mode: OrderingMode.desc),
              (t) => OrderingTerm(expression: t.day, mode: OrderingMode.desc),
            ]))
          .get();

  /// 특정 AI 의 특정 연도 작성일.
  Future<List<AiJournalDateRow>> findByAiAndYear(String aiUid, int year) =>
      (select(aiJournalDates)
            ..where((t) => t.aiUid.equals(aiUid) & t.year.equals(year))
            ..orderBy([
              (t) => OrderingTerm(expression: t.month, mode: OrderingMode.desc),
              (t) => OrderingTerm(expression: t.day, mode: OrderingMode.desc),
            ]))
          .get();

  /// 특정 AI 의 특정 월 작성일.
  Future<List<AiJournalDateRow>> findByAiAndMonth({
    required String aiUid,
    required int year,
    required int month,
  }) =>
      (select(aiJournalDates)
            ..where(
              (t) =>
                  t.aiUid.equals(aiUid) &
                  t.year.equals(year) &
                  t.month.equals(month),
            )
            ..orderBy([
              (t) => OrderingTerm(expression: t.day, mode: OrderingMode.desc),
            ]))
          .get();

  /// 한 행 upsert.
  Future<void> upsert(AiJournalDatesCompanion row) =>
      into(aiJournalDates).insertOnConflictUpdate(row);

  /// 다중 upsert (트랜잭션 batch).
  Future<void> upsertAll(Iterable<AiJournalDatesCompanion> rows) =>
      batch((b) => b.insertAllOnConflictUpdate(aiJournalDates, rows.toList()));

  /// 특정 AI 전체 삭제 — AI 가 runtime aiInfo 에서 사라졌을 때 prune 용.
  Future<int> deleteByAi(String aiUid) =>
      (delete(aiJournalDates)..where((t) => t.aiUid.equals(aiUid))).go();

  /// 특정 AI 의 특정 연도 행만 삭제 — Firestore 와 sync 시 sweep replace 패턴.
  Future<int> deleteByAiAndYear(String aiUid, int year) => (delete(
    aiJournalDates,
  )..where((t) => t.aiUid.equals(aiUid) & t.year.equals(year))).go();
}
