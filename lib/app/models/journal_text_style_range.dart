class JournalTextStyleRange {
  const JournalTextStyleRange({
    required this.start,
    required this.end,
    this.styleKey = JournalTextStyleKey.white,
  });

  final int start;
  final int end;
  final String styleKey;

  bool get isValid => start >= 0 && end > start;

  Map<String, dynamic> toMap() {
    return {'start': start, 'end': end, 'styleKey': styleKey};
  }

  JournalTextStyleRange clampToTextLength(int textLength) {
    final clampedStart = start.clamp(0, textLength);
    final clampedEnd = end.clamp(0, textLength);
    return JournalTextStyleRange(
      start: clampedStart,
      end: clampedEnd,
      styleKey: styleKey,
    );
  }

  factory JournalTextStyleRange.fromMap(Map<String, dynamic> data) {
    return JournalTextStyleRange(
      start: (data['start'] as num?)?.toInt() ?? 0,
      end: (data['end'] as num?)?.toInt() ?? 0,
      styleKey: data['styleKey'] as String? ?? JournalTextStyleKey.white,
    );
  }
}

abstract final class JournalTextStyleKey {
  static const String white = 'white';
}
