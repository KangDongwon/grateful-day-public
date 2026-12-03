import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../theme/app_theme.dart';

enum AppSnackBarTone { info, success, warning, error }

Color _snackBarBackground(AppSnackBarTone tone) {
  return switch (tone) {
    AppSnackBarTone.info => AppColors.textPrimary.withValues(alpha: 0.94),
    AppSnackBarTone.success => AppColors.primaryStrong.withValues(alpha: 0.95),
    AppSnackBarTone.warning => AppColors.warningText.withValues(alpha: 0.92),
    AppSnackBarTone.error => AppColors.error.withValues(alpha: 0.94),
  };
}

IconData _snackBarIcon(AppSnackBarTone tone) {
  return switch (tone) {
    AppSnackBarTone.info => Icons.info_outline_rounded,
    AppSnackBarTone.success => Icons.check_circle_outline_rounded,
    AppSnackBarTone.warning => Icons.error_outline_rounded,
    AppSnackBarTone.error => Icons.report_gmailerrorred_rounded,
  };
}

void showAppSnackBar(
  BuildContext context, {
  required String message,
  AppSnackBarTone tone = AppSnackBarTone.info,
}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(milliseconds: 1200),
        margin: EdgeInsets.fromLTRB(20.w, 0, 20.w, 20),
        showCloseIcon: false,
        dismissDirection: DismissDirection.down,
        elevation: 0,
        backgroundColor: Colors.transparent,
        content: DecoratedBox(
          decoration: BoxDecoration(
            color: _snackBarBackground(tone),
            borderRadius: BorderRadius.circular(18.r),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(
                    _snackBarIcon(tone),
                    color: Colors.white,
                    size: 20.sp,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Text(
                    message,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.white,
                      height: 1.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      snackBarAnimationStyle: const AnimationStyle(
        duration: Duration(milliseconds: 300),
        reverseDuration: Duration(milliseconds: 1000),
      ),
    );
}

Future<void> showAppMessageDialog(
  BuildContext context, {
  required String message,
  required String confirmLabel,
  String? title,
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return AppDialogShell(
        title: title,
        content: Text(
          message,
          style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
            color: AppColors.textPrimary,
            height: 1.6,
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(confirmLabel),
          ),
        ],
      );
    },
  );
}

Future<bool?> showAppConfirmDialog(
  BuildContext context, {
  required String title,
  required Widget content,
  required String cancelLabel,
  required String confirmLabel,
  bool destructive = false,
}) {
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AppDialogShell(
        title: title,
        content: content,
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(cancelLabel),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: AppColors.error,
                    shadowColor: AppColors.error.withValues(alpha: 0.22),
                  )
                : null,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      );
    },
  );
}

class AppDialogShell extends StatelessWidget {
  const AppDialogShell({
    super.key,
    required this.content,
    required this.actions,
    this.title,
  });

  final String? title;
  final Widget content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(horizontal: 24.w),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(28.r),
          border: Border.all(color: AppColors.outline.withValues(alpha: 0.75)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 28,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        padding: EdgeInsets.fromLTRB(22.w, 22, 22.w, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null) ...[
              Text(
                title!,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 14),
            ],
            content,
            const SizedBox(height: 20),
            Row(
              children: [
                for (var i = 0; i < actions.length; i++) ...[
                  Expanded(child: actions[i]),
                  if (i != actions.length - 1) SizedBox(width: 10.w),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
