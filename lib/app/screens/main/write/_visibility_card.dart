part of '../write_screen.dart';

class _VisibilityCard extends StatelessWidget {
  const _VisibilityCard({
    required this.expanded,
    required this.onToggle,
    required this.untilLabel,
  });

  final bool expanded;
  final VoidCallback onToggle;
  // 현재 적용 중인 visibleUntil 자막 — null 이면 default "원래 24h" 카피 사용.
  final String? untilLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: AppColors.outline.withValues(alpha: 0.35)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20.r),
          onTap: onToggle,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16.w, 16, 16.w, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4.w),
                        child: Text(
                          context.l10n.writeVisibilitySharingTitle,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ),
                    SizedBox(width: 12.w),
                    AnimatedRotation(
                      turns: expanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 180),
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 22.sp,
                        color: AppColors.mutedText,
                      ),
                    ),
                  ],
                ),
                AnimatedCrossFade(
                  firstChild: const SizedBox.shrink(),
                  secondChild: Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 4.w),
                          child: Text(
                            context.l10n.writeVisibilityIntro,
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(
                                  color: AppColors.primaryStrong,
                                  fontWeight: FontWeight.w500,
                                  height: 1.45,
                                ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 4.w),
                          child: InfoLine(
                            icon: Icons.schedule_outlined,
                            text:
                                untilLabel ??
                                context.l10n.writeDefaultVisibilitySubtitle,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 4.w),
                          child: InfoLine(
                            icon: Icons.cloud_outlined,
                            text: context.l10n.writeServerDeleteInfo,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 4.w),
                          child: InfoLine(
                            icon: Icons.phone_android_outlined,
                            text: context.l10n.writeLocalSaveInfo,
                          ),
                        ),
                      ],
                    ),
                  ),
                  crossFadeState: expanded
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                  duration: const Duration(milliseconds: 180),
                  sizeCurve: Curves.easeOutCubic,
                  firstCurve: Curves.easeOut,
                  secondCurve: Curves.easeOut,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
