part of '../gratitude_sharing_screen.dart';

enum _SharingPageItemType { entry, guide }

class _SharingPageItem {
  const _SharingPageItem({
    required this.type,
    required this.entryId,
    required this.authorUid,
    required this.writtenAt,
    required this.authorNickname,
    required this.authorProfilePath,
    required this.authorCountryCode,
    required this.authorCountryLabel,
    required this.isAI,
    required this.authorAiStyle,
    required this.content,
    required this.contentStyleRanges,
    required this.reactionTypeCounts,
    this.entry,
    this.guideTitle,
    this.guideMessage,
    this.guideBody,
  });

  factory _SharingPageItem.fromEntry(JournalEntry entry) {
    return _SharingPageItem(
      type: _SharingPageItemType.entry,
      entryId: entry.id,
      authorUid: entry.authUid,
      writtenAt: entry.writtenAt,
      authorNickname: entry.authorNickname,
      authorProfilePath: entry.authorProfilePath,
      authorCountryCode: entry.authorCountryCode,
      authorCountryLabel: null,
      isAI: entry.isAI,
      authorAiStyle: entry.authorAiStyle,
      content: entry.content,
      contentStyleRanges: entry.contentStyleRanges,
      reactionTypeCounts: entry.reactionTypeCounts,
      entry: entry,
    );
  }

  factory _SharingPageItem.fromGuide({
    required String title,
    required String message,
    required String body,
  }) {
    return _SharingPageItem(
      type: _SharingPageItemType.guide,
      entryId: '__guide__$title',
      authorUid: '',
      writtenAt: DateTime.fromMillisecondsSinceEpoch(0),
      authorNickname: '',
      authorProfilePath: null,
      authorCountryCode: null,
      authorCountryLabel: null,
      isAI: false,
      authorAiStyle: null,
      content: '',
      contentStyleRanges: const <JournalTextStyleRange>[],
      reactionTypeCounts: const <JournalReactionType, int>{},
      guideTitle: title,
      guideMessage: message,
      guideBody: body,
    );
  }

  final _SharingPageItemType type;
  final String entryId;
  final String authorUid;
  final DateTime writtenAt;
  final String authorNickname;
  final String? authorProfilePath;
  final String? authorCountryCode;
  final String? authorCountryLabel;
  final bool isAI;
  final String? authorAiStyle;
  final String content;
  final List<JournalTextStyleRange> contentStyleRanges;
  final Map<JournalReactionType, int> reactionTypeCounts;
  final JournalEntry? entry;
  final String? guideTitle;
  final String? guideMessage;
  final String? guideBody;

  bool get isGuide => type == _SharingPageItemType.guide;
}
