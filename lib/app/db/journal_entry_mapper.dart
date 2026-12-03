import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';

import '../models/journal_entry.dart';
import '../models/journal_text_style_range.dart';
import 'app_database.dart';

/// drift `JournalEntryRow` → 도메인 `JournalEntry` 변환.
JournalEntry journalEntryFromRow(JournalEntryRow row) {
  return JournalEntry(
    id: row.id,
    authUid: row.authUid,
    authorNickname: row.authorNickname,
    authorProfilePath: row.authorProfilePath,
    authorCountryCode: row.authorCountryCode,
    content: row.content,
    contentStyleRanges: _decodeStyleRanges(row.contentStyleRangesJson),
    contentLength: row.contentLength,
    writtenAt: row.writtenAt,
    visibleUntil: row.visibleUntil,
    commentCount: row.commentCount,
    score: row.score,
    isReported: row.isReported,
    isAI: row.isAi,
    authorAiStyle: row.authorAiStyle,
    shouldArchive: row.shouldArchive,
    previousContent: row.previousContent,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );
}

/// 도메인 `JournalEntry` → drift `JournalEntriesCompanion` 변환. `cachedAt` 은
/// upsert 시점의 wall-clock (`DateTime.now()`) 사용.
JournalEntriesCompanion journalCompanionFromEntry(JournalEntry entry) {
  final now = DateTime.now();
  return JournalEntriesCompanion(
    id: Value(entry.id),
    authUid: Value(entry.authUid),
    authorNickname: Value(entry.authorNickname),
    authorProfilePath: Value(entry.authorProfilePath),
    authorCountryCode: Value(entry.authorCountryCode),
    content: Value(entry.content),
    contentStyleRangesJson: Value(_encodeStyleRanges(entry.contentStyleRanges)),
    contentLength: Value(entry.contentLength),
    writtenAt: Value(entry.writtenAt),
    visibleUntil: Value(entry.visibleUntil),
    commentCount: Value(entry.commentCount),
    score: Value(entry.score),
    isReported: Value(entry.isReported),
    isAi: Value(entry.isAI),
    authorAiStyle: Value(entry.authorAiStyle),
    shouldArchive: Value(entry.shouldArchive),
    // previousContent 는 작성자 본인 로컬 drift 에서만 관리 (privacy).
    // 서버 · 타인 캐시는 이 필드를 갖지 않으므로, Firestore 재fetch 결과가
    // upsert 로 들어와도 기존 값이 덮이지 않도록 null 이면 absent 처리.
    previousContent: entry.previousContent == null
        ? const Value.absent()
        : Value(entry.previousContent),
    createdAt: Value(entry.createdAt),
    updatedAt: Value(entry.updatedAt),
    cachedAt: Value(now),
  );
}

String? _encodeStyleRanges(List<JournalTextStyleRange> ranges) {
  if (ranges.isEmpty) return null;
  return jsonEncode(ranges.map((r) => r.toMap()).toList(growable: false));
}

List<JournalTextStyleRange> _decodeStyleRanges(String? json) {
  if (json == null || json.isEmpty) return const <JournalTextStyleRange>[];
  try {
    final decoded = jsonDecode(json);
    if (decoded is! List) return const <JournalTextStyleRange>[];
    return decoded
        .whereType<Map>()
        .map((m) => JournalTextStyleRange.fromMap(Map<String, dynamic>.from(m)))
        .toList(growable: false);
  } catch (error) {
    debugPrint('journalEntryFromRow: style range parse failed: $error');
    return const <JournalTextStyleRange>[];
  }
}
