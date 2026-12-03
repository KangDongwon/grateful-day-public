part of '../gratitude_sharing_screen.dart';

class _SharingEntryPage extends ConsumerWidget {
  const _SharingEntryPage({
    required this.item,
    required this.showReadingCue,
    required this.readingCueSeed,
    required this.contentLength,
    required this.isActive,
  });

  final _SharingPageItem item;
  final bool showReadingCue;
  final int readingCueSeed;
  final int contentLength;
  // 현재 PageView에서 보고 있는 카드인지. _MarqueeText 애니메이션 제어용.
  final bool isActive;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUid = ref.watch(authStateProvider).asData?.value?.uid;
    final isOwnEntry = currentUid != null && item.authorUid == currentUid;
    // 본인 일지는 리액션 토글 UI 가 없으므로 reactions 문서를 구독하지 않음.
    final reactions = isOwnEntry
        ? const <JournalReactionType>{}
        : (ref.watch(entryReactionProvider(item.entryId)).asData?.value ??
              const <JournalReactionType>{});
    // 본인 reaction 빼고 누군가 reaction 했으면 empathy 있음.
    final totalReactionCount = item.reactionTypeCounts.values.fold<int>(
      0,
      (a, b) => a + b,
    );
    final hasEmpathy = totalReactionCount > reactions.length;
    // 저장된 코드가 'WORLD' sentinel 이면 viewer 국가/앱 로케일 기준으로 폴백.
    // effectiveCountryCode 참고.
    final displayCode = effectiveCountryCode(
      context,
      item.authorCountryCode,
      viewerCountryCode: ref
          .watch(currentUserProfileProvider)
          .asData
          ?.value
          ?.countryCode,
    );
    final countryLabel =
        item.authorCountryLabel ??
        (displayCode == null
            ? null
            : localizedCountryLabel(
                context,
                displayCode,
                includeFlagEmoji: true,
              ));
    void openPublicProfile() {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PublicProfileScreen(uid: item.authorUid),
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        _SharingCardFrame(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: openPublicProfile,
                borderRadius: BorderRadius.circular(18.r),
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 1),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _ProfileAvatar(
                        profilePath: item.authorProfilePath,
                        nickname: item.authorNickname,
                        isAI: item.isAI,
                        aiStyle: item.authorAiStyle,
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          item.authorNickname,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleSmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                                height: 1.25,
                                              ),
                                        ),
                                      ),
                                      if (item.isAI) AiBadge(fontSize: 11.sp),
                                    ],
                                  ),
                                ),
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    showReportBottomSheet(
                                      context: context,
                                      ref: ref,
                                      entryId: item.entryId,
                                      onViewProfile: openPublicProfile,
                                      isOwnEntry: isOwnEntry,
                                    );
                                  },
                                  child: PlatformMoreIcon(
                                    size: 20.sp,
                                    color: AppColors.mutedText,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 1),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child:
                                      countryLabel != null &&
                                          countryLabel.isNotEmpty
                                      ? Text(
                                          countryLabel,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: AppColors.mutedText,
                                              ),
                                        )
                                      : const SizedBox.shrink(),
                                ),
                                SizedBox(width: 12.w),
                                Text(
                                  context.dateFormatter.formatMonthDay(
                                    item.writtenAt,
                                  ),
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(color: AppColors.mutedText),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: _EntryContentPreview(
                  content: item.content,
                  contentStyleRanges: item.contentStyleRanges,
                ),
              ),
            ],
          ),
        ),
        Positioned(
          left: 4,
          right: 4,
          bottom: 0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showReadingCue) ...[
                _ReadingCue(
                  animationSeed: readingCueSeed,
                  contentLength: contentLength,
                ),
              ],
              if (!isOwnEntry && hasEmpathy) ...[
                Text(
                  context.l10n.homeEmpathyHint,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.primaryStrong,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.w),
                child: ClipRRect(
                  borderRadius: BorderRadiusGeometry.circular(50.r),
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 4, sigmaY: 4),
                    child: Container(
                      color: Colors.white.withValues(alpha: 0.6),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(0, 3, 0, 2),
                        child: Row(
                          children: [
                            _MindReactionButton(
                              mindCount:
                                  item.reactionTypeCounts[JournalReactionType
                                      .mind] ??
                                  0,
                              isMine: reactions.contains(
                                JournalReactionType.mind,
                              ),
                              onTap: isOwnEntry
                                  ? null
                                  : () => _toggleReaction(
                                      context,
                                      ref,
                                      JournalReactionType.mind,
                                      wasMine: reactions.contains(
                                        JournalReactionType.mind,
                                      ),
                                    ),
                            ),
                            if (!isOwnEntry &&
                                !reactions.contains(JournalReactionType.mind) &&
                                !ref.watch(hasLeftMindTodayProvider))
                              Expanded(
                                child: _MarqueeText(
                                  text: context.l10n.homeReactionMindMarquee,
                                  isActive: isActive,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: AppColors.mutedText,
                                        height: 1.4,
                                      ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _toggleReaction(
    BuildContext context,
    WidgetRef ref,
    JournalReactionType type, {
    bool wasMine = false,
  }) async {
    try {
      await ref
          .read(gratitudeSharingServiceProvider)
          .toggleReaction(entryId: item.entryId, type: type);
      // hasEmpathy 는 entryReactionProvider + entry.reactionTypeCounts 로 inline
      // 계산 — 별도 invalidate 불필요.
      // 새로 'mind' 리액션을 남긴 경우(이전엔 안 누른 상태) → 오늘 플래그 on + 디스크 저장.
      if (type == JournalReactionType.mind && !wasMine) {
        ref.read(hasLeftMindTodayProvider.notifier).state = true;
        unawaited(ref.read(viewedEntriesServiceProvider).markMindLeftToday());
      }
    } catch (error, stackTrace) {
      debugPrint('Sharing reaction failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!context.mounted) {
        return;
      }
      showAppSnackBar(
        context,
        message: context.l10n.homeReactionFailed,
        tone: AppSnackBarTone.error,
      );
    }
  }
}
