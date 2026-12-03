import 'package:flutter/material.dart';

import '../models/journal_text_style_range.dart';

class JournalStyledText extends StatelessWidget {
  const JournalStyledText({
    super.key,
    required this.text,
    this.styleRanges = const <JournalTextStyleRange>[],
    this.style,
    this.maxLines,
    this.overflow,
    this.textAlign,
  });

  final String text;
  final List<JournalTextStyleRange> styleRanges;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final effectiveStyle = style ?? DefaultTextStyle.of(context).style;
    return Text.rich(
      buildJournalTextSpan(
        text: text,
        baseStyle: effectiveStyle,
        styleRanges: styleRanges,
      ),
      maxLines: maxLines,
      overflow: overflow,
      textAlign: textAlign,
    );
  }
}

TextSpan buildJournalTextSpan({
  required String text,
  required TextStyle baseStyle,
  List<JournalTextStyleRange> styleRanges = const <JournalTextStyleRange>[],
}) {
  if (text.isEmpty || styleRanges.isEmpty) {
    return TextSpan(text: text, style: baseStyle);
  }

  final whiteMask = List<bool>.filled(text.length, false);
  for (final range in styleRanges) {
    if (range.styleKey != JournalTextStyleKey.white) {
      continue;
    }
    final normalized = range.clampToTextLength(text.length);
    if (!normalized.isValid) {
      continue;
    }
    for (var index = normalized.start; index < normalized.end; index += 1) {
      whiteMask[index] = true;
    }
  }

  final children = <InlineSpan>[];
  var segmentStart = 0;
  while (segmentStart < text.length) {
    final isWhite = whiteMask[segmentStart];
    var segmentEnd = segmentStart + 1;
    while (segmentEnd < text.length && whiteMask[segmentEnd] == isWhite) {
      segmentEnd += 1;
    }
    children.add(
      TextSpan(
        text: text.substring(segmentStart, segmentEnd),
        style: baseStyle.copyWith(
          color: isWhite ? Colors.white : baseStyle.color,
        ),
      ),
    );
    segmentStart = segmentEnd;
  }

  return TextSpan(style: baseStyle, children: children);
}
