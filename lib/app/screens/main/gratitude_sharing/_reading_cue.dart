part of '../gratitude_sharing_screen.dart';

class _ReadingCue extends StatefulWidget {
  const _ReadingCue({required this.animationSeed, required this.contentLength});

  final int animationSeed;
  final int contentLength;

  @override
  State<_ReadingCue> createState() => _ReadingCueState();
}

class _ReadingCueState extends State<_ReadingCue>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _durationForContentLength(widget.contentLength),
    );
    _progress = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _syncProgress(initial: true);
  }

  @override
  void didUpdateWidget(covariant _ReadingCue oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.contentLength != widget.contentLength) {
      _controller.duration = _durationForContentLength(widget.contentLength);
    }
    if (oldWidget.animationSeed != widget.animationSeed ||
        oldWidget.contentLength != widget.contentLength) {
      _syncProgress();
    }
  }

  Duration _durationForContentLength(int contentLength) {
    final normalizedLength = contentLength.clamp(
      0,
      _GratitudeSharingScreenState._maxReadingCueLength,
    );
    final ratio =
        normalizedLength / _GratitudeSharingScreenState._maxReadingCueLength;
    final durationMs =
        _GratitudeSharingScreenState._minReadingCueMs +
        ((_GratitudeSharingScreenState._maxReadingCueMs -
                    _GratitudeSharingScreenState._minReadingCueMs) *
                ratio)
            .round();
    return Duration(milliseconds: durationMs);
  }

  void _syncProgress({bool initial = false}) {
    if (initial) {
      _controller.value = 0;
    } else {
      _controller
        ..stop()
        ..value = 0;
    }
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: 1, bottom: 1),
      child: AnimatedBuilder(
        animation: _progress,
        builder: (context, child) {
          final value = _progress.value.clamp(0.0, 1.0);
          final isComplete = value >= 0.999;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(999.r),
                child: SizedBox(
                  width: double.infinity,
                  height: 2,
                  child: LinearProgressIndicator(
                    value: value,
                    minHeight: 2,
                    backgroundColor: AppColors.primaryStrong.withValues(
                      alpha: 0.14,
                    ),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      isComplete
                          ? AppColors.primaryStrong
                          : AppColors.secondaryStrong,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
