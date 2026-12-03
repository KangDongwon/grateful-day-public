import 'package:drift/drift.dart';

import '../app_database.dart';

part 'profiles_dao.g.dart';

@DriftAccessor(tables: [Profiles])
class ProfilesDao extends DatabaseAccessor<AppDatabase>
    with _$ProfilesDaoMixin {
  ProfilesDao(super.db);

  /// uid 로 1행 조회.
  Future<ProfileRow?> findByUid(String uid) =>
      (select(profiles)..where((t) => t.uid.equals(uid))).getSingleOrNull();

  /// uid 변화 시 stream.
  Stream<ProfileRow?> watchByUid(String uid) =>
      (select(profiles)..where((t) => t.uid.equals(uid))).watchSingleOrNull();

  /// upsert — 동일 uid 가 있으면 갱신.
  Future<void> upsert(ProfilesCompanion row) =>
      into(profiles).insertOnConflictUpdate(row);

  /// 여러 행 일괄 upsert (트랜잭션).
  Future<void> upsertAll(Iterable<ProfilesCompanion> rows) =>
      batch((b) => b.insertAllOnConflictUpdate(profiles, rows.toList()));

  /// uid 단일 삭제.
  Future<int> deleteByUid(String uid) =>
      (delete(profiles)..where((t) => t.uid.equals(uid))).go();

  /// 본인/AI 제외 (= 타인) 중 [threshold] 이전에 캐시된 것 정리.
  Future<int> deleteStaleOthers({
    required Iterable<String> protectedUids,
    required DateTime threshold,
  }) {
    final query = delete(profiles)
      ..where(
        (t) =>
            t.isAi.equals(false) &
            t.cachedAt.isSmallerThanValue(threshold) &
            t.uid.isNotIn(protectedUids),
      );
    return query.go();
  }

  /// 로컬에 캐시된 모든 AI 프로필 (isAi=true).
  Future<List<ProfileRow>> findAllAi() =>
      (select(profiles)..where((t) => t.isAi.equals(true))).get();
}
