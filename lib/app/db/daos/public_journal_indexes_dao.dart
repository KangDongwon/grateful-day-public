import 'package:drift/drift.dart';

import '../app_database.dart';

part 'public_journal_indexes_dao.g.dart';

@DriftAccessor(tables: [PublicJournalIndexes])
class PublicJournalIndexesDao extends DatabaseAccessor<AppDatabase>
    with _$PublicJournalIndexesDaoMixin {
  PublicJournalIndexesDao(super.db);

  /// 전체 인덱스 항목 watch — position asc 순으로 emit. UI 가 reactive 하게 소비.
  Stream<List<PublicJournalIndexRow>> watchAll() => (select(
    publicJournalIndexes,
  )..orderBy([(t) => OrderingTerm(expression: t.position)])).watch();

  Future<List<PublicJournalIndexRow>> all() => (select(
    publicJournalIndexes,
  )..orderBy([(t) => OrderingTerm(expression: t.position)])).get();

  /// 여러 entryId 한 번에 조회 — staleness 검사 / 위치 lookup 의 벌크 변형.
  Future<List<PublicJournalIndexRow>> findByEntryIds(List<String> entryIds) {
    if (entryIds.isEmpty) {
      return Future.value(const <PublicJournalIndexRow>[]);
    }
    return (select(
      publicJournalIndexes,
    )..where((t) => t.entryId.isIn(entryIds))).get();
  }

  /// 가장 최근 cachedAt — replaceAll 이 모든 row 에 동일 값을 쓰므로 실질적으로
  /// 캐시 fetch 시각. 캐시 비어있으면 null.
  Future<DateTime?> latestCachedAt() async {
    final maxExpr = publicJournalIndexes.cachedAt.max();
    final row = await (selectOnly(
      publicJournalIndexes,
    )..addColumns([maxExpr])).getSingle();
    return row.read(maxExpr);
  }

  /// 전체 교체 — Firestore snapshot 한 번 받아 통째로 갈아끼울 때.
  Future<void> replaceAll(List<PublicJournalIndexesCompanion> rows) async {
    await transaction(() async {
      await delete(publicJournalIndexes).go();
      if (rows.isNotEmpty) {
        await batch((b) => b.insertAll(publicJournalIndexes, rows));
      }
    });
  }

  /// entryId 로 단일 row 조회 — staleness 비교용.
  Future<PublicJournalIndexRow?> findByEntryId(String entryId) => (select(
    publicJournalIndexes,
  )..where((t) => t.entryId.equals(entryId))).getSingleOrNull();

  /// 한 행 upsert — 본인이 일기 작성/수정 직후 로컬 인덱스 즉시 반영용.
  Future<void> upsert(PublicJournalIndexesCompanion row) =>
      into(publicJournalIndexes).insertOnConflictUpdate(row);

  /// 한 행 삭제 — 본인이 일기 삭제 직후 로컬 인덱스에서 즉시 제거.
  Future<int> deleteById(String entryId) => (delete(
    publicJournalIndexes,
  )..where((t) => t.entryId.equals(entryId))).go();
}
