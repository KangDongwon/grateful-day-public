part of '../gratitude_sharing_screen.dart';

class _GuideContentPreview extends StatelessWidget {
  const _GuideContentPreview({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final textStyle = Theme.of(context).textTheme.bodyLarge?.copyWith(
      height: 1.65,
      color: const Color(0xFF2D3250),
      fontWeight: FontWeight.w500,
    );

    return Padding(
      padding: EdgeInsets.only(top: 26, bottom: 18, left: 4.w, right: 4.w),
      child: StyledReadOnlyTextField(
        text: text,
        styleRanges: const <JournalTextStyleRange>[],
        expands: true,
        style: textStyle,
      ),
    );
  }
}
