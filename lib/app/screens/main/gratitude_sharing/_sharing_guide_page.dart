part of '../gratitude_sharing_screen.dart';

class _SharingGuidePage extends StatelessWidget {
  const _SharingGuidePage({
    required this.item,
    required this.showReadingCue,
    required this.readingCueSeed,
    required this.contentLength,
  });

  final _SharingPageItem item;
  final bool showReadingCue;
  final int readingCueSeed;
  final int contentLength;

  @override
  Widget build(BuildContext context) {
    final title = item.guideTitle ?? '';
    final message = item.guideMessage ?? '';
    final body = item.guideBody ?? '';

    return _SharingCardFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                message,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.mutedText,
                  height: 1.45,
                ),
              ),
            ],
          ),
          Expanded(child: _GuideContentPreview(text: body)),
          if (showReadingCue)
            _ReadingCue(
              animationSeed: readingCueSeed,
              contentLength: contentLength,
            ),
        ],
      ),
    );
  }
}
