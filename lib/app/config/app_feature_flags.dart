abstract final class AppFeatureFlags {
  static const bool showJournalIapUi = true;
  static const int iapLongJournalThreshold = 250;
  static const int iapLocalSaveMaxLength = 310;
  // 일기 작성 제출 최소 글자 수 (gate).
  static const int journalMinLength = 10;
  // 일기 작성 안내 카운터의 표시 목표 (soft, 입력 자체는 제한 안 함).
  static const int journalDisplayMaxLength = 300;
  // 공개 일기 sharing 피드의 1 page 페치 entry 수 (bounce / page swipe 단위).
  static const int publicJournalFeedPageSize = 5;
  // 본인 작성 일기 누적 개수가 이 값 이상이면 쓰기 탭이 노트 뷰
  // (WriteNotebookScreen) 로 전환. 미만이면 기존 WriteScreen 유지.
  static const int writeNotebookMinEntries = 7;
}
