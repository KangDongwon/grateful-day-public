part of '../write_screen.dart';

class _CompletedActionRow extends StatelessWidget {
  const _CompletedActionRow({
    required this.canRewrite,
    required this.canDelete,
    required this.isSubmitting,
    required this.onRewrite,
    required this.onDelete,
    required this.onRewriteUnavailable,
    required this.onDeleteUnavailable,
  });

  final bool canRewrite;
  final bool canDelete;
  final bool isSubmitting;
  final VoidCallback onRewrite;
  final VoidCallback onDelete;
  final VoidCallback onRewriteUnavailable;
  final VoidCallback onDeleteUnavailable;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Expanded(
          child: TextButton(
            onPressed: isSubmitting
                ? null
                : () {
                    if (!canRewrite) {
                      onRewriteUnavailable();
                      return;
                    }
                    onRewrite();
                  },
            style: TextButton.styleFrom(
              foregroundColor: canRewrite
                  ? AppColors.primaryStrong
                  : AppColors.mutedText.withValues(alpha: 0.55),
              textStyle: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: canRewrite ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
            child: Text(context.l10n.writeDeleteAndRewriteButton),
          ),
        ),
        SizedBox(width: 10.w),
        Text(
          '|',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppColors.mutedText),
        ),
        SizedBox(width: 10.w),
        Expanded(
          child: TextButton(
            onPressed: isSubmitting
                ? null
                : () {
                    if (!canDelete) {
                      onDeleteUnavailable();
                      return;
                    }
                    onDelete();
                  },
            style: TextButton.styleFrom(
              foregroundColor: canDelete
                  ? AppColors.mutedText
                  : AppColors.mutedText.withValues(alpha: 0.55),
              textStyle: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: canDelete ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
            child: Text(context.l10n.writeDeleteButton),
          ),
        ),
      ],
    );
  }
}
