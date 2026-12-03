import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class OnboardingProgressHeader extends StatelessWidget
    implements PreferredSizeWidget {
  const OnboardingProgressHeader({super.key, required this.progress});

  final double progress;

  @override
  Size get preferredSize => const Size.fromHeight(2);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.background,
      child: ClipRRect(
        child: LinearProgressIndicator(
          value: progress.clamp(0, 1),
          minHeight: 2,
          backgroundColor: AppColors.indicator,
          valueColor: const AlwaysStoppedAnimation<Color>(
            AppColors.primaryStrong,
          ),
        ),
      ),
    );
  }
}
