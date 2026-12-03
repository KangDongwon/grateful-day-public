part of '../gratitude_sharing_screen.dart';

/// 단순 가로 marquee — 텍스트를 무한히 오른쪽 → 왼쪽으로 천천히 스크롤.
/// isActive == false 면 애니메이션 정지(현재 PageView 카드만 흐르도록).
class _MarqueeText extends StatefulWidget {
  const _MarqueeText({required this.text, required this.isActive, this.style});

  final String text;
  final bool isActive;
  final TextStyle? style;

  @override
  State<_MarqueeText> createState() => _MarqueeTextState();
}

class _MarqueeTextState extends State<_MarqueeText>
    with SingleTickerProviderStateMixin {
  static const double _gap = 12;
  static const double _pixelsPerSecond = 28;

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    // duration 은 build 안에서 텍스트 폭 알게 된 뒤 재설정.
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );
    if (widget.isActive) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant _MarqueeText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive != oldWidget.isActive) {
      if (widget.isActive) {
        _controller.repeat();
      } else {
        _controller.stop();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textPainter = TextPainter(
      text: TextSpan(text: widget.text, style: widget.style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final textWidth = textPainter.size.width;
    final loopWidth = textWidth + _gap;
    final desiredDuration = Duration(
      milliseconds: (loopWidth / _pixelsPerSecond * 1000).round().clamp(
        4000,
        60000,
      ),
    );
    if (_controller.duration != desiredDuration) {
      _controller.duration = desiredDuration;
      _controller
        ..stop()
        ..repeat();
    }

    final textWidget = Text(
      widget.text,
      style: widget.style,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.visible,
    );

    return ClipRect(
      child: SizedBox(
        height: textPainter.size.height,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final offset = -_controller.value * loopWidth;
            return OverflowBox(
              minWidth: 0,
              maxWidth: double.infinity,
              alignment: Alignment.centerLeft,
              child: Transform.translate(
                offset: Offset(offset, 0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    textWidget,
                    const SizedBox(width: _gap),
                    textWidget,
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
