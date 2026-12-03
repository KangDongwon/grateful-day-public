import 'dart:convert';

import 'package:characters/characters.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'journal_reaction.dart';
import 'journal_text_style_range.dart';

class JournalEntry {
  const JournalEntry({
    required this.id,
    required this.authUid,
    required this.authorNickname,
    required this.authorProfilePath,
    required this.authorCountryCode,
    required this.content,
    this.contentStyleRanges = const <JournalTextStyleRange>[],
    required this.contentLength,
    required this.writtenAt,
    this.visibleUntil,
    this.commentCount = 0,
    this.score = 0,
    this.isReported = false,
    this.isAI = false,
    this.authorAiStyle,
    this.reactionTypeCounts = const <JournalReactionType, int>{},
    this.shouldArchive = false,
    this.previousContent,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String authUid;
  final String authorNickname;
  final String? authorProfilePath;
  final String authorCountryCode;
  final String content;
  final List<JournalTextStyleRange> contentStyleRanges;
  final int contentLength;
  final DateTime writtenAt;
  final DateTime? visibleUntil;
  final int commentCount;
  final double score;
  final bool isReported;
  final bool isAI;
  final String? authorAiStyle;
  final Map<JournalReactionType, int> reactionTypeCounts;
  // 공개 기간 만료 시 보관(archive_journal_entries 로 이동) 여부.
  // false → 만료 시 삭제. true → 만료 시 아카이브 이동.
  final bool shouldArchive;
  // 수정 이전 본문. 최초 작성 시 null, 1회 수정 시 이전 content 스냅샷.
  // 수정 이력 diff 시각화 (줄 긋기 + 새 텍스트) 렌더에 사용.
  // privacy — 작성자 본인 로컬 drift 에서만 관리. Firestore · SharedPreferences
  // 에는 저장하지 않음 (drift 매퍼에서만 read/write).
  final String? previousContent;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  JournalEntry copyWith({
    String? id,
    String? authUid,
    String? authorNickname,
    String? authorProfilePath,
    String? authorCountryCode,
    String? content,
    List<JournalTextStyleRange>? contentStyleRanges,
    int? contentLength,
    DateTime? writtenAt,
    DateTime? visibleUntil,
    int? commentCount,
    double? score,
    bool? isReported,
    bool? isAI,
    String? authorAiStyle,
    Map<JournalReactionType, int>? reactionTypeCounts,
    bool? shouldArchive,
    String? previousContent,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return JournalEntry(
      id: id ?? this.id,
      authUid: authUid ?? this.authUid,
      authorNickname: authorNickname ?? this.authorNickname,
      authorProfilePath: authorProfilePath ?? this.authorProfilePath,
      authorCountryCode: authorCountryCode ?? this.authorCountryCode,
      content: content ?? this.content,
      contentStyleRanges: contentStyleRanges ?? this.contentStyleRanges,
      contentLength: contentLength ?? this.contentLength,
      writtenAt: writtenAt ?? this.writtenAt,
      visibleUntil: visibleUntil ?? this.visibleUntil,
      commentCount: commentCount ?? this.commentCount,
      score: score ?? this.score,
      isReported: isReported ?? this.isReported,
      isAI: isAI ?? this.isAI,
      authorAiStyle: authorAiStyle ?? this.authorAiStyle,
      reactionTypeCounts: reactionTypeCounts ?? this.reactionTypeCounts,
      shouldArchive: shouldArchive ?? this.shouldArchive,
      previousContent: previousContent ?? this.previousContent,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory JournalEntry.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data() ?? <String, dynamic>{};
    return JournalEntry(
      id: data['id'] as String? ?? document.id,
      authUid: data['authUid'] as String? ?? '',
      authorNickname: data['authorNickname'] as String? ?? '',
      authorProfilePath: data['authorProfilePath'] as String?,
      authorCountryCode: data['authorCountryCode'] as String? ?? '',
      content: data['content'] as String? ?? '',
      contentStyleRanges: _styleRangesFromData(data['contentStyleRanges']),
      contentLength:
          (data['contentLength'] as num?)?.toInt() ??
          (data['content'] as String? ?? '').characters.length,
      writtenAt:
          (data['writtenAt'] as Timestamp?)?.toDate() ??
          (data['createdAt'] as Timestamp?)?.toDate() ??
          DateTime.now(),
      visibleUntil: (data['visibleUntil'] as Timestamp?)?.toDate(),
      commentCount: (data['commentCount'] as num?)?.toInt() ?? 0,
      score: (data['score'] as num?)?.toDouble() ?? 0,
      isReported: data['isReported'] == true,
      isAI: data['isAI'] == true,
      authorAiStyle: data['authorAiStyle'] as String?,
      reactionTypeCounts: _reactionCountsFromData(data['reactionTypeCounts']),
      shouldArchive: data['shouldArchive'] == true,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  /// [id] / [authUid] 는 캐시 저장 키 (`local_journal_entry_<uid>_<id>`)에
  /// 박혀있어 호출부가 권위 있는 값을 가지고 있음 — JSON 에 따로 저장하지
  /// 않고 인자로 전달받는다.
  factory JournalEntry.fromLocalMap({
    required String id,
    required String authUid,
    required Map<String, dynamic> data,
  }) {
    // writtenAt 누락/파싱 실패 시 폴백하지 않고 throw — 호출부(getEntries 등)의
    // try/catch 가 잡아서 그 entry 만 skip 하도록. 폴백으로 오늘 날짜를 채우면
    // id 해시·정렬·만료 판정이 다 어긋남.
    final writtenAt = DateTime.tryParse(data['writtenAt'] as String? ?? '');
    if (writtenAt == null) {
      throw const FormatException(
        'JournalEntry.fromLocalMap: missing writtenAt',
      );
    }
    return JournalEntry(
      id: id,
      authUid: authUid,
      authorNickname: '',
      authorProfilePath: null,
      authorCountryCode: '',
      content: data['content'] as String? ?? '',
      contentStyleRanges: _styleRangesFromData(data['contentStyleRanges']),
      contentLength:
          (data['contentLength'] as num?)?.toInt() ??
          (data['content'] as String? ?? '').characters.length,
      writtenAt: writtenAt,
      visibleUntil: DateTime.tryParse(data['visibleUntil'] as String? ?? ''),
      shouldArchive: data['shouldArchive'] == true,
    );
  }

  factory JournalEntry.forCurrentUser({
    required User user,
    required String authorNickname,
    required String? authorProfilePath,
    required String authorCountryCode,
    required String content,
    List<JournalTextStyleRange> contentStyleRanges =
        const <JournalTextStyleRange>[],
    DateTime? writtenAt,
    DateTime? visibleUntil,
  }) {
    final resolvedWrittenAt = writtenAt ?? DateTime.now();
    return JournalEntry(
      id: _buildId(user.uid, resolvedWrittenAt),
      authUid: user.uid,
      authorNickname: authorNickname,
      authorProfilePath: authorProfilePath,
      authorCountryCode: authorCountryCode,
      content: content,
      contentStyleRanges: List<JournalTextStyleRange>.unmodifiable(
        contentStyleRanges
            .map((range) => range.clampToTextLength(content.length))
            .where((range) => range.isValid),
      ),
      contentLength: content.characters.length,
      writtenAt: resolvedWrittenAt,
      visibleUntil:
          visibleUntil ?? defaultVisibleUntil(writtenAt: resolvedWrittenAt),
      score: calculateScore(
        commentCount: 0,
        contentLength: content.characters.length,
      ),
    );
  }

  Map<String, dynamic> toFirestoreMap() {
    return {
      'id': id,
      'authUid': authUid,
      'authorNickname': authorNickname,
      'authorProfilePath': authorProfilePath,
      'authorCountryCode': authorCountryCode,
      'content': content,
      'contentStyleRanges': contentStyleRanges
          .map((range) => range.toMap())
          .toList(growable: false),
      'contentLength': contentLength,
      'writtenAt': Timestamp.fromDate(writtenAt),
      'visibleUntil': visibleUntil == null
          ? null
          : Timestamp.fromDate(visibleUntil!),
      'commentCount': commentCount,
      'score': score,
      'isReported': isReported,
      if (isAI) 'isAI': true,
      if (authorAiStyle != null && authorAiStyle!.isNotEmpty)
        'authorAiStyle': authorAiStyle,
      'shouldArchive': shouldArchive,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Map<String, dynamic> toFirestoreUpdateMap() {
    return {
      'content': content,
      'contentStyleRanges': contentStyleRanges
          .map((range) => range.toMap())
          .toList(growable: false),
      'authorNickname': authorNickname,
      'authorProfilePath': authorProfilePath,
      'authorCountryCode': authorCountryCode,
      'writtenAt': Timestamp.fromDate(writtenAt),
      'contentLength': contentLength,
      'visibleUntil': visibleUntil == null
          ? null
          : Timestamp.fromDate(visibleUntil!),
      'commentCount': commentCount,
      'score': score,
      'isReported': isReported,
      if (isAI) 'isAI': true,
      if (authorAiStyle != null && authorAiStyle!.isNotEmpty)
        'authorAiStyle': authorAiStyle,
      'shouldArchive': shouldArchive,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Map<String, dynamic> toLocalMap() {
    // id 는 저장 키에 박히므로 JSON 에는 안 담는다.
    return {
      'content': content,
      'contentStyleRanges': contentStyleRanges
          .map((range) => range.toMap())
          .toList(growable: false),
      'writtenAt': writtenAt.toIso8601String(),
      'visibleUntil': visibleUntil?.toIso8601String(),
      'shouldArchive': shouldArchive,
    };
  }

  static String buildId({required String uid, required DateTime writtenAt}) {
    return _buildId(uid, writtenAt);
  }

  static DateTime defaultVisibleUntil({required DateTime writtenAt}) {
    return _endOfDay(writtenAt, dayOffset: 1);
  }

  static double calculateScore({
    required int commentCount,
    required int contentLength,
  }) {
    return (commentCount * 20) + (contentLength.clamp(0, 300) * 0.1);
  }

  static DateTime _endOfDay(DateTime writtenAt, {required int dayOffset}) {
    return DateTime(
      writtenAt.year,
      writtenAt.month,
      writtenAt.day + dayOffset,
      23,
      59,
      59,
    );
  }

  static String _buildId(String uid, DateTime writtenAt) {
    final year = writtenAt.year.toString().padLeft(4, '0');
    final month = writtenAt.month.toString().padLeft(2, '0');
    final day = writtenAt.day.toString().padLeft(2, '0');
    final seed = '${uid}_$year$month$day';
    return sha256.convert(utf8.encode(seed)).toString().substring(0, 32);
  }

  static Map<JournalReactionType, int> _reactionCountsFromData(Object? raw) {
    if (raw is! Map) return const <JournalReactionType, int>{};
    final result = <JournalReactionType, int>{};
    raw.forEach((key, value) {
      final type = JournalReactionTypeX.fromValue(key?.toString());
      if (type == null) return;
      final count = value is num ? value.toInt() : 0;
      if (count > 0) result[type] = count;
    });
    return Map<JournalReactionType, int>.unmodifiable(result);
  }

  static List<JournalTextStyleRange> _styleRangesFromData(Object? raw) {
    if (raw is! List) {
      return const <JournalTextStyleRange>[];
    }

    final ranges = <JournalTextStyleRange>[];
    for (final item in raw) {
      if (item is Map<String, dynamic>) {
        final range = JournalTextStyleRange.fromMap(item);
        if (range.isValid) {
          ranges.add(range);
        }
      } else if (item is Map) {
        final range = JournalTextStyleRange.fromMap(
          Map<String, dynamic>.from(item),
        );
        if (range.isValid) {
          ranges.add(range);
        }
      }
    }
    return List<JournalTextStyleRange>.unmodifiable(ranges);
  }
}
