part of '../gratitude_sharing_screen.dart';

class _HomeEmptyState extends StatelessWidget {
  const _HomeEmptyState({
    required this.title,
    required this.message,
    this.rotatingHints = const <String>[],
  });

  final String title;
  final String message;

  final List<String> rotatingHints;

  @override
  Widget build(BuildContext context) {
    final currentHint = rotatingHints.isNotEmpty ? rotatingHints.first : null;
    final hasHints = currentHint != null && currentHint.isNotEmpty;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(18.w, 18, 18.w, 18),
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(22.r),
        border: Border.all(color: AppColors.outline.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppColors.primaryStrong,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: AppColors.mutedText,
              height: 1.5,
            ),
          ),
          if (hasHints) ...[
            const SizedBox(height: 16),
            Divider(
              height: 1,
              color: AppColors.outline.withValues(alpha: 0.55),
            ),
            const SizedBox(height: 16),
            StyledReadOnlyTextField(
              text: currentHint,
              styleRanges: const <JournalTextStyleRange>[],
              maxLines: null,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: AppColors.textPrimary.withValues(alpha: 0.8),
                fontWeight: FontWeight.w500,
                height: 1.65,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
