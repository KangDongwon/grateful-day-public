part of '../gratitude_sharing_screen.dart';

class _EntryContentPreview extends StatelessWidget {
  const _EntryContentPreview({
    required this.content,
    required this.contentStyleRanges,
  });

  final String content;
  final List<JournalTextStyleRange> contentStyleRanges;

  @override
  Widget build(BuildContext context) {
    final textStyle = Theme.of(context).textTheme.bodyLarge?.copyWith(
      height: 1.65,
      color: const Color(0xFF2D3250),
      fontWeight: FontWeight.w500,
    );

    return Padding(
      padding: EdgeInsets.only(top: 10, bottom: 10, left: 4.w, right: 4.w),
      child: StyledReadOnlyTextField(
        text: content,
        styleRanges: contentStyleRanges,
        expands: true,
        style: textStyle,
        // Reserve room below the text so the last line can scroll above the
        // reaction overlay (positioned at the card's bottom).
        bottomPadding: 56,
      ),
    );
  }
}
