import 'package:flutter/material.dart';

import '../models/journal_text_style_range.dart';

class SelectiveTextColorController extends TextEditingController {
  SelectiveTextColorController({super.text}) {
    _whiteMask = List<bool>.filled(text.length, false);
    _lastText = text;
  }

  List<bool> _whiteMask = <bool>[];
  String _lastText = '';
  bool _isApplyingProgrammaticChange = false;

  bool get hasSelection =>
      selection.isValid &&
      !selection.isCollapsed &&
      selection.end <= text.length;

  bool get isSelectionFullyWhite {
    if (!hasSelection) {
      return false;
    }
    final start = selection.start;
    final end = selection.end;
    for (var index = start; index < end; index += 1) {
      if (!_whiteMask[index]) {
        return false;
      }
    }
    return true;
  }

  void clearStyles() {
    _whiteMask = List<bool>.filled(text.length, false);
    notifyListeners();
  }

  void setPlainText(
    String nextText, {
    TextSelection? selection,
    bool clearStyles = true,
  }) {
    _isApplyingProgrammaticChange = true;
    value = value.copyWith(
      text: nextText,
      selection: selection ?? TextSelection.collapsed(offset: nextText.length),
      composing: TextRange.empty,
    );
    _isApplyingProgrammaticChange = false;
    _lastText = nextText;
    if (clearStyles) {
      _whiteMask = List<bool>.filled(nextText.length, false);
      notifyListeners();
    } else {
      _ensureMaskLength(nextText.length);
    }
  }

  void toggleWhiteForSelection() {
    if (!hasSelection) {
      return;
    }
    final shouldApplyWhite = !isSelectionFullyWhite;
    for (var index = selection.start; index < selection.end; index += 1) {
      _whiteMask[index] = shouldApplyWhite;
    }
    notifyListeners();
  }

  List<JournalTextStyleRange> exportWhiteRanges() {
    final ranges = <JournalTextStyleRange>[];
    var index = 0;
    while (index < _whiteMask.length) {
      if (!_whiteMask[index]) {
        index += 1;
        continue;
      }
      final start = index;
      while (index < _whiteMask.length && _whiteMask[index]) {
        index += 1;
      }
      ranges.add(
        JournalTextStyleRange(
          start: start,
          end: index,
          styleKey: JournalTextStyleKey.white,
        ),
      );
    }
    return List<JournalTextStyleRange>.unmodifiable(ranges);
  }

  List<JournalTextStyleRange> exportWhiteRangesForTrimmedText() {
    final rawText = text;
    final trimmedText = rawText.trim();
    if (trimmedText.isEmpty) {
      return const <JournalTextStyleRange>[];
    }

    final leadingTrimmedLength = rawText.length - rawText.trimLeft().length;
    return exportWhiteRanges()
        .map(
          (range) => JournalTextStyleRange(
            start: range.start - leadingTrimmedLength,
            end: range.end - leadingTrimmedLength,
            styleKey: range.styleKey,
          ).clampToTextLength(trimmedText.length),
        )
        .where((range) => range.isValid)
        .toList(growable: false);
  }

  void applyWhiteRanges(List<JournalTextStyleRange> ranges) {
    _whiteMask = List<bool>.filled(text.length, false);
    for (final range in ranges) {
      if (range.styleKey != JournalTextStyleKey.white) {
        continue;
      }
      final normalized = range.clampToTextLength(text.length);
      if (!normalized.isValid) {
        continue;
      }
      for (var index = normalized.start; index < normalized.end; index += 1) {
        _whiteMask[index] = true;
      }
    }
    notifyListeners();
  }

  bool matchesStyledText(
    String nextText,
    List<JournalTextStyleRange> nextRanges,
  ) {
    if (text != nextText) {
      return false;
    }
    final currentRanges = exportWhiteRanges();
    if (currentRanges.length != nextRanges.length) {
      return false;
    }
    for (var index = 0; index < currentRanges.length; index += 1) {
      final current = currentRanges[index];
      final next = nextRanges[index];
      if (current.start != next.start ||
          current.end != next.end ||
          current.styleKey != next.styleKey) {
        return false;
      }
    }
    return true;
  }

  @override
  set value(TextEditingValue newValue) {
    if (!_isApplyingProgrammaticChange) {
      _syncMaskForTextChange(oldText: _lastText, newText: newValue.text);
    }
    super.value = newValue;
    _lastText = newValue.text;
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final segments = <InlineSpan>[];
    final composing = value.composing;
    final effectiveStyle = style ?? DefaultTextStyle.of(context).style;

    if (text.isEmpty) {
      return TextSpan(style: effectiveStyle, text: text);
    }

    var segmentStart = 0;
    while (segmentStart < text.length) {
      final isWhite = _whiteMask[segmentStart];
      var segmentEnd = segmentStart + 1;
      while (segmentEnd < text.length && _whiteMask[segmentEnd] == isWhite) {
        segmentEnd += 1;
      }
      _appendSegment(
        segments: segments,
        sourceText: text,
        start: segmentStart,
        end: segmentEnd,
        baseStyle: effectiveStyle,
        useWhite: isWhite,
        composing: withComposing ? composing : TextRange.empty,
      );
      segmentStart = segmentEnd;
    }

    return TextSpan(style: effectiveStyle, children: segments);
  }

  void _appendSegment({
    required List<InlineSpan> segments,
    required String sourceText,
    required int start,
    required int end,
    required TextStyle baseStyle,
    required bool useWhite,
    required TextRange composing,
  }) {
    if (!composing.isValid || composing.isCollapsed) {
      segments.add(
        TextSpan(
          text: sourceText.substring(start, end),
          style: _segmentStyle(
            baseStyle,
            useWhite: useWhite,
            isComposing: false,
          ),
        ),
      );
      return;
    }

    final composingStart = composing.start.clamp(start, end);
    final composingEnd = composing.end.clamp(start, end);

    if (composingStart <= start && composingEnd >= end) {
      segments.add(
        TextSpan(
          text: sourceText.substring(start, end),
          style: _segmentStyle(
            baseStyle,
            useWhite: useWhite,
            isComposing: true,
          ),
        ),
      );
      return;
    }

    if (composingStart > start) {
      segments.add(
        TextSpan(
          text: sourceText.substring(start, composingStart),
          style: _segmentStyle(
            baseStyle,
            useWhite: useWhite,
            isComposing: false,
          ),
        ),
      );
    }

    if (composingEnd > composingStart) {
      segments.add(
        TextSpan(
          text: sourceText.substring(composingStart, composingEnd),
          style: _segmentStyle(
            baseStyle,
            useWhite: useWhite,
            isComposing: true,
          ),
        ),
      );
    }

    if (composingEnd < end) {
      segments.add(
        TextSpan(
          text: sourceText.substring(composingEnd, end),
          style: _segmentStyle(
            baseStyle,
            useWhite: useWhite,
            isComposing: false,
          ),
        ),
      );
    }
  }

  TextStyle _segmentStyle(
    TextStyle baseStyle, {
    required bool useWhite,
    required bool isComposing,
  }) {
    return baseStyle.copyWith(
      color: useWhite ? Colors.white : baseStyle.color,
      decoration: isComposing ? TextDecoration.underline : TextDecoration.none,
    );
  }

  void _ensureMaskLength(int length) {
    if (_whiteMask.length == length) {
      return;
    }
    if (_whiteMask.length > length) {
      _whiteMask = _whiteMask.sublist(0, length);
      return;
    }
    _whiteMask = <bool>[
      ..._whiteMask,
      ...List<bool>.filled(length - _whiteMask.length, false),
    ];
  }

  void _syncMaskForTextChange({
    required String oldText,
    required String newText,
  }) {
    if (oldText == newText) {
      return;
    }

    var prefixLength = 0;
    final maxPrefixLength = oldText.length < newText.length
        ? oldText.length
        : newText.length;
    while (prefixLength < maxPrefixLength &&
        oldText.codeUnitAt(prefixLength) == newText.codeUnitAt(prefixLength)) {
      prefixLength += 1;
    }

    var oldSuffixStart = oldText.length;
    var newSuffixStart = newText.length;
    while (oldSuffixStart > prefixLength &&
        newSuffixStart > prefixLength &&
        oldText.codeUnitAt(oldSuffixStart - 1) ==
            newText.codeUnitAt(newSuffixStart - 1)) {
      oldSuffixStart -= 1;
      newSuffixStart -= 1;
    }

    final prefixMask = _whiteMask.take(prefixLength).toList(growable: false);
    final suffixMask = _whiteMask.sublist(oldSuffixStart);
    final insertedLength = newSuffixStart - prefixLength;
    final inheritedWhite = prefixLength > 0
        ? _whiteMask[prefixLength - 1]
        : oldSuffixStart < _whiteMask.length
        ? _whiteMask[oldSuffixStart]
        : false;
    final insertedMask = List<bool>.filled(
      insertedLength,
      inheritedWhite,
      growable: false,
    );

    _whiteMask = <bool>[...prefixMask, ...insertedMask, ...suffixMask];
    _ensureMaskLength(newText.length);
  }
}
