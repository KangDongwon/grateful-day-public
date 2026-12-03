import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../theme/app_theme.dart';

class AppLoadingIndicator extends StatelessWidget {
  const AppLoadingIndicator({
    super.key,
    this.title,
    this.message,
    this.progress,
    this.showProgressLabel = true,
    this.indicatorColor = AppColors.primaryStrong,
    this.titleColor = AppColors.textPrimary,
    this.messageColor = AppColors.mutedText,
    this.progressTrackColor,
  });

  final String? title;
  final String? message;
  final double? progress;
  final bool showProgressLabel;
  final Color indicatorColor;
  final Color titleColor;
  final Color messageColor;
  final Color? progressTrackColor;

  @override
  Widget build(BuildContext context) {
    final normalizedProgress = progress?.clamp(0.0, 1.0);
    final hasText = title != null || message != null;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: 288.w),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 28.w,
            height: 28.w,
            child: CircularProgressIndicator(
              strokeWidth: 2.6,
              valueColor: AlwaysStoppedAnimation<Color>(indicatorColor),
            ),
          ),
          if (hasText) const SizedBox(height: 20),
          if (title != null)
            Text(
              title!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: titleColor,
              ),
            ),
          if (message != null) ...[
            SizedBox(height: title != null ? 10 : 16),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: messageColor,
                height: 1.5,
              ),
            ),
          ],
          if (normalizedProgress != null) ...[
            const SizedBox(height: 18),
            ClipRRect(
              borderRadius: BorderRadius.circular(999.r),
              child: LinearProgressIndicator(
                value: normalizedProgress,
                minHeight: 6,
                backgroundColor:
                    progressTrackColor ??
                    indicatorColor.withValues(alpha: 0.16),
                valueColor: AlwaysStoppedAnimation<Color>(indicatorColor),
              ),
            ),
            if (showProgressLabel) ...[
              const SizedBox(height: 8),
              Text(
                '${(normalizedProgress * 100).round()}%',
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: messageColor),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class AppLoadingOverlay extends StatelessWidget {
  const AppLoadingOverlay({
    super.key,
    this.title,
    this.message,
    this.progress,
    this.showProgressLabel = true,
    this.blockPop = true,
  });

  final String? title;
  final String? message;
  final double? progress;
  final bool showProgressLabel;
  final bool blockPop;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !blockPop,
      child: AbsorbPointer(
        absorbing: true,
        child: ColoredBox(
          color: AppColors.overlay,
          child: Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 24.w),
              child: AppLoadingIndicator(
                title: title,
                message: message,
                progress: progress,
                showProgressLabel: showProgressLabel,
                indicatorColor: Colors.white,
                titleColor: Colors.white,
                messageColor: AppColors.surfaceSoft,
                progressTrackColor: const Color(0x33FFFFFF),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showAppLoadingDialog({
  required BuildContext context,
  String? title,
  String? message,
  double? progress,
  ValueListenable<double?>? progressListenable,
  bool showProgressLabel = true,
  bool blockPop = true,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'loading',
    barrierColor: Colors.transparent,
    transitionDuration: Duration.zero,
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      final overlay = AppLoadingOverlay(
        title: title,
        message: message,
        progress: progress,
        showProgressLabel: showProgressLabel,
        blockPop: blockPop,
      );

      return Material(
        color: Colors.transparent,
        child: progressListenable == null
            ? overlay
            : ValueListenableBuilder<double?>(
                valueListenable: progressListenable,
                builder: (context, value, child) {
                  return AppLoadingOverlay(
                    title: title,
                    message: message,
                    progress: value,
                    showProgressLabel: showProgressLabel,
                    blockPop: blockPop,
                  );
                },
              ),
      );
    },
  );
}
