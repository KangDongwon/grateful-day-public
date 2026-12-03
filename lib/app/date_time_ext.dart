extension DateTimeIsSameDay on DateTime {
  /// 로컬 timezone 기준 같은 달력 일자인지 — year/month/day 비교만.
  bool isSameLocalDay(DateTime other) =>
      year == other.year && month == other.month && day == other.day;
}
