import 'package:diff_match_patch/diff_match_patch.dart';
import 'package:flutter/material.dart';

/// 감사일기 본문을 렌더하는 위젯. [previousContent] 가 null 이 아니면
/// diff_match_patch 로 이전 본문과 현재 본문의 차이를 계산해서 삭제/추가
/// 부분을 시각적으로 구분해 표시. null 이면 [content] 만 일반 텍스트로 표시.
///
/// - **EQUAL**: 일반 텍스트
/// - **DELETE**: 줄 긋기 (strikethrough) + 흐릿한 색 — 노트에서 지운 것 표현
/// - **INSERT**: 강조 색 — 새로 이어 쓴 것 표현
///
/// 스타일 range ([JournalTextStyleRange]) 는 diff 뷰에서 무시됨 —
/// 이력 뷰의 목적상 텍스트 차이만 보이는 게 우선.
class JournalEntryDiffText extends StatelessWidget {
  const JournalEntryDiffText({
    super.key,
    required this.content,
    this.previousContent,
    this.style,
    this.textAlign = TextAlign.left,
  });

  final String content;
  final String? previousContent;
  final TextStyle? style;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final baseStyle = style ?? DefaultTextStyle.of(context).style;

    final prev = previousContent;
    if (prev == null || prev == content) {
      return SelectableText(content, style: baseStyle, textAlign: textAlign);
    }

    final dmp = DiffMatchPatch();
    final diffs = dmp.diff(prev, content);
    dmp.diffCleanupSemantic(diffs);

    final deletedStyle = baseStyle.copyWith(
      decoration: TextDecoration.lineThrough,
      color:
          baseStyle.color?.withValues(alpha: 0.45) ?? const Color(0x738A7450),
    );
    final insertedStyle = baseStyle.copyWith(
      color: const Color(0xFF3D6D85),
      fontWeight: FontWeight.w600,
    );

    final spans = <TextSpan>[];
    for (final d in diffs) {
      switch (d.operation) {
        case DIFF_EQUAL:
          spans.add(TextSpan(text: d.text, style: baseStyle));
          break;
        case DIFF_DELETE:
          spans.add(TextSpan(text: d.text, style: deletedStyle));
          break;
        case DIFF_INSERT:
          spans.add(TextSpan(text: d.text, style: insertedStyle));
          break;
      }
    }

    return SelectableText.rich(TextSpan(children: spans), textAlign: textAlign);
  }
}
