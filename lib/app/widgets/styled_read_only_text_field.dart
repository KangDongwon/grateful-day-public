import 'package:flutter/material.dart';

import '../models/journal_text_style_range.dart';
import 'selective_text_color_controller.dart';

class StyledReadOnlyTextField extends StatefulWidget {
  const StyledReadOnlyTextField({
    super.key,
    required this.text,
    this.styleRanges = const <JournalTextStyleRange>[],
    this.style,
    this.textAlign = TextAlign.left,
    this.minLines = 1,
    this.maxLines,
    this.expands = false,
    this.fillColor,
    this.autofocus = false,
    this.bottomPadding = 0.0,
  });

  final String text;
  final List<JournalTextStyleRange> styleRanges;
  final TextStyle? style;
  final TextAlign textAlign;
  final int? minLines;
  final int? maxLines;
  final bool expands;
  final Color? fillColor;
  final bool autofocus;
  // Extra space appended below the text inside the scrollable area. Lets the
  // last line scroll above any overlay (e.g., reaction strip) that visually
  // covers the bottom of this widget.
  final double bottomPadding;

  @override
  State<StyledReadOnlyTextField> createState() =>
      _StyledReadOnlyTextFieldState();
}

class _StyledReadOnlyTextFieldState extends State<StyledReadOnlyTextField> {
  late final SelectiveTextColorController _controller;
  late final FocusNode _focusNode;
  late final Color? fillColor;

  @override
  void initState() {
    super.initState();
    fillColor = widget.fillColor;
    _controller = SelectiveTextColorController();
    _focusNode = FocusNode(skipTraversal: true);
    _applyWidgetState();
  }

  @override
  void didUpdateWidget(covariant StyledReadOnlyTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text ||
        !_sameRanges(oldWidget.styleRanges, widget.styleRanges)) {
      _applyWidgetState();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _applyWidgetState() {
    final padded = _appendScrollPaddingLines(widget.text);
    _controller.setPlainText(
      padded,
      selection: const TextSelection.collapsed(offset: -1),
    );
    _controller.applyWhiteRanges(widget.styleRanges);
  }

  String _appendScrollPaddingLines(String text) {
    if (widget.bottomPadding <= 0) return text;
    final style = widget.style;
    final fontSize = style?.fontSize ?? 14.0;
    final lineHeight = fontSize * (style?.height ?? 1.4);
    if (lineHeight <= 0) return text;
    final lines = (widget.bottomPadding / lineHeight).ceil();
    if (lines <= 0) return text;
    return '$text${'\n' * lines}';
  }

  bool _sameRanges(
    List<JournalTextStyleRange> left,
    List<JournalTextStyleRange> right,
  ) {
    if (left.length != right.length) {
      return false;
    }
    for (var index = 0; index < left.length; index += 1) {
      if (left[index].start != right[index].start ||
          left[index].end != right[index].end ||
          left[index].styleKey != right[index].styleKey) {
        return false;
      }
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      focusNode: _focusNode,
      readOnly: true,
      enableInteractiveSelection: true,
      showCursor: false,
      autofocus: widget.autofocus,
      textAlign: widget.textAlign,
      minLines: widget.expands ? null : widget.minLines,
      maxLines: widget.expands ? null : widget.maxLines,
      expands: widget.expands,
      keyboardType: TextInputType.multiline,
      decoration: InputDecoration(
        isCollapsed: true,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        disabledBorder: InputBorder.none,
        contentPadding: EdgeInsets.zero,
        filled: fillColor != null,
        fillColor: fillColor,
      ),
      style: widget.style,
    );
  }
}
