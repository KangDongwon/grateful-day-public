import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../l10n/app_date_formatter.dart';
import '../../l10n/country_display.dart';
import '../../l10n/l10n.dart';
import '../../models/journal_entry.dart';
import '../../models/user_profile.dart';
import '../../providers/app_providers.dart';
import '../../theme/app_theme.dart';
import '../../widgets/dew_drop_icon.dart';
import '../../widgets/journal_styled_text.dart';
import '../../widgets/app_content_widgets.dart';
import '../../widgets/app_loading_overlay.dart';
import '../../widgets/app_network_image.dart';
import 'alerts_screen.dart';
import 'dew_screen.dart';
import 'gratitude_rules_screen.dart';
import 'local_journal_entries_screen.dart';
import 'public_profile_screen.dart';
import 'profile_edit_screen.dart';
import 'profile_settings_screen.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key, required this.isActive});

  final bool isActive;

  void _openSettings(BuildContext context, UserProfile profile) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfileSettingsScreen(profile: profile),
      ),
    );
  }

  void _openPublicProfile(BuildContext context, UserProfile profile) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PublicProfileScreen(uid: profile.uid),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentUserProfileProvider);
    final localEntriesAsync = ref.watch(latestLocalJournalEntriesProvider);
    final currentProfile = profileAsync.asData?.value;

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(context.l10n.profileTitle),
        actions: [
          if (currentProfile != null)
            Padding(
              padding: EdgeInsets.only(right: 6.w),
              child: IconButton(
                onPressed: () => _openSettings(context, currentProfile),
                icon: const Icon(Icons.settings_rounded),
                tooltip: context.l10n.profileSettingsTitle,
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: profileAsync.when(
          error: (error, stackTrace) => _ProfileBody(
            child: _ProfileFallbackCard(
              message: context.l10n.profileLoadFailed,
            ),
          ),
          loading: () => const _ProfileBody(
            child: Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: AppLoadingIndicator(showProgressLabel: false),
              ),
            ),
          ),
          data: (profile) {
            if (profile == null) {
              return _ProfileBody(
                child: _ProfileFallbackCard(
                  message: context.l10n.profileEmptyMessage,
                ),
              );
            }

            return _ProfileBody(
              child: _ProfileContent(
                profile: profile,
                localEntriesAsync: localEntriesAsync,
                onOpenPublicProfile: () => _openPublicProfile(context, profile),
                isActive: isActive,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ProfileBody extends StatefulWidget {
  const _ProfileBody({required this.child});

  final Widget child;

  @override
  State<_ProfileBody> createState() => _ProfileBodyState();
}

class _ProfileBodyState extends State<_ProfileBody> {
  static const _fadeHeight = 72.0;
  final ScrollController _controller = ScrollController();
  bool _atBottom = true;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _onScroll());
  }

  @override
  void dispose() {
    _controller.removeListener(_onScroll);
    _controller.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_controller.hasClients) return;
    final pos = _controller.position;
    final atBottom =
        pos.maxScrollExtent <= 0 || pos.pixels >= pos.maxScrollExtent - 1;
    if (atBottom != _atBottom) {
      setState(() => _atBottom = atBottom);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bg = Theme.of(context).scaffoldBackgroundColor;
    return Stack(
      children: [
        ListView(
          controller: _controller,
          padding: EdgeInsets.fromLTRB(20.w, 10, 20.w, 120),
          children: [widget.child],
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: IgnorePointer(
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 180),
              opacity: _atBottom ? 0 : 1,
              child: Container(
                height: _fadeHeight,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [bg.withValues(alpha: 0), bg],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfileContent extends StatelessWidget {
  const _ProfileContent({
    required this.profile,
    required this.localEntriesAsync,
    required this.onOpenPublicProfile,
    required this.isActive,
  });

  final UserProfile profile;
  final AsyncValue<List<JournalEntry>> localEntriesAsync;
  final VoidCallback onOpenPublicProfile;
  final bool isActive;

  void _openProfileEdit(BuildContext context, WidgetRef ref) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfileEditScreen(
          profile: profile,
          userProfileService: ref.read(userProfileServiceProvider),
          journalService: ref.read(journalServiceProvider),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ProfileHeroCard(
              profile: profile,
              onEditPressed: () => _openProfileEdit(context, ref),
              onOpenPublicProfile: onOpenPublicProfile,
            ),
            const SizedBox(height: 20),
            _ProfileStatusCard(profile: profile, isActive: isActive),
            const SizedBox(height: 20),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 10.w),
              child: Divider(color: AppColors.outline, height: 1),
            ),
            const SizedBox(height: 12),
            _LocalJournalSection(localEntriesAsync: localEntriesAsync),
            const SizedBox(height: 20),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 10.w),
              child: Divider(color: AppColors.outline, height: 1),
            ),
            const SizedBox(height: 28),
            _ProfileQuickLinksSection(profile: profile),
          ],
        );
      },
    );
  }
}

class _ProfileHeroCard extends StatelessWidget {
  const _ProfileHeroCard({
    required this.profile,
    required this.onEditPressed,
    required this.onOpenPublicProfile,
  });

  final UserProfile profile;
  final VoidCallback onEditPressed;
  final VoidCallback onOpenPublicProfile;

  @override
  Widget build(BuildContext context) {
    final displayInitial = profile.nickname.isNotEmpty
        ? profile.nickname.characters.first
        : '?';
    final countryLabel = localizedCountryLabel(
      context,
      profile.countryCode,
      includeFlagEmoji: true,
    );
    final bioText = profile.bio?.trim().replaceAll('\n', ' ');
    final hasBio = bioText != null && bioText.isNotEmpty;

    return Container(
      padding: EdgeInsets.fromLTRB(20.w, 20, 20.w, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24.r),
        border: Border.all(color: AppColors.outline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          profile.photoPath != null && profile.photoPath!.isNotEmpty
              ? AppNetworkImage(
                  imagePath: profile.photoPath!,
                  width: 66.r * 2,
                  height: 66.r * 2,
                  isCircular: true,
                  errorChild: CircleAvatar(
                    radius: 33.r,
                    backgroundColor: AppColors.avatarBackground,
                    child: Text(
                      displayInitial,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                )
              : CircleAvatar(
                  radius: 33.r,
                  backgroundColor: AppColors.avatarBackground,
                  child: Text(
                    displayInitial,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
          SizedBox(width: 16.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: onEditPressed,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.mutedText,
                        padding: EdgeInsets.symmetric(
                          horizontal: 4.w,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                      ),
                      label: Text(context.l10n.profileEditShortButton),
                      icon: Icon(Icons.edit_outlined, size: 16.sp),
                      iconAlignment: IconAlignment.end,
                    ),
                  ],
                ),
                Text(
                  profile.nickname,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                if (countryLabel != null)
                  Text(
                    countryLabel,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyLarge?.copyWith(color: AppColors.mutedText),
                  ),
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: onOpenPublicProfile,
                  behavior: HitTestBehavior.opaque,
                  child: Text(
                    hasBio ? bioText : context.l10n.profileBioEmpty,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: hasBio
                          ? AppColors.textPrimary
                          : AppColors.mutedText,
                      height: 1.45,
                    ),
                  ),
                ),
                if (profile.status == UserStatus.blocked) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1E8),
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                    child: Text(
                      context.l10n.profileBlockedMessage,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: const Color(0xFFB85E3B),
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileStatusCard extends StatefulWidget {
  const _ProfileStatusCard({required this.profile, required this.isActive});

  final UserProfile profile;
  final bool isActive;

  @override
  State<_ProfileStatusCard> createState() => _ProfileStatusCardState();
}

class _ProfileStatusCardState extends State<_ProfileStatusCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _treeController;
  late final Animation<double> _treeProgress;
  bool _hasStarted = false;

  @override
  void initState() {
    super.initState();
    final level = math.max(0, widget.profile.streakBalance);
    final duration = level == 0
        ? const Duration(milliseconds: 800)
        : switch (_resolveTreeStage(level)) {
            _GratitudeTreeStage.withered => const Duration(milliseconds: 1200),
            _GratitudeTreeStage.sprout => const Duration(milliseconds: 1600),
            _GratitudeTreeStage.young => const Duration(milliseconds: 2000),
            _GratitudeTreeStage.lush => const Duration(milliseconds: 2600),
          };
    _treeController = AnimationController(vsync: this, duration: duration);
    _treeProgress = CurvedAnimation(
      parent: _treeController,
      curve: Curves.easeOut,
    );
    if (widget.isActive) _scheduleStart();
  }

  @override
  void didUpdateWidget(covariant _ProfileStatusCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !_hasStarted) _scheduleStart();
  }

  void _scheduleStart() {
    _hasStarted = true;
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) _treeController.forward();
    });
  }

  @override
  void dispose() {
    _treeController.dispose();
    super.dispose();
  }

  void _openRules(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const GratitudeRulesScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final joinedDate = widget.profile.createdAt;
    final now = DateTime.now();
    final joinedDays = joinedDate == null
        ? 0
        : math.max(
            1,
            DateTime(now.year, now.month, now.day)
                    .difference(
                      DateTime(
                        joinedDate.year,
                        joinedDate.month,
                        joinedDate.day,
                      ),
                    )
                    .inDays +
                1,
          );
    final treeLevel = math.max(0, widget.profile.streakBalance);
    final joinedDateLabel = joinedDate == null
        ? '-'
        : context.dateFormatter.formatLongDate(joinedDate);
    final treeStage = _resolveTreeStage(treeLevel);
    final treeStageLabel = switch (treeStage) {
      _GratitudeTreeStage.withered => context.l10n.profileGratitudeTreeWithered,
      _GratitudeTreeStage.sprout => context.l10n.profileGratitudeTreeSprout,
      _GratitudeTreeStage.young => context.l10n.profileGratitudeTreeYoung,
      _GratitudeTreeStage.lush => context.l10n.profileGratitudeTreeLush,
    };
    final treeStageColor = switch (treeStage) {
      _GratitudeTreeStage.withered =>
        treeLevel == 0 ? AppColors.error : AppColors.warningText,
      _GratitudeTreeStage.sprout => const Color(0xFF7AA45A),
      _GratitudeTreeStage.young => const Color(0xFF4F8B52),
      _GratitudeTreeStage.lush => const Color(0xFF2E6A3D),
    };
    final treeWarningMessage = treeLevel == 0
        ? context.l10n.profileGratitudeTreeCriticalWarning
        : context.l10n.profileGratitudeTreeWarning;
    final treeWarningMessageColor = treeLevel == 0
        ? AppColors.error
        : AppColors.warningText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 10.w),
          child: Text(
            context.l10n.profileGratitudeTreeTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(16.w, 16, 16.w, 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18.r),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IntrinsicHeight(
                child: Row(
                  children: [
                    SizedBox(
                      width: 92.w,
                      height: 110,
                      child: AnimatedBuilder(
                        animation: _treeProgress,
                        builder: (context, _) => CustomPaint(
                          painter: _GratitudeTreePainter(
                            level: treeLevel,
                            isBlocked:
                                widget.profile.status == UserStatus.blocked,
                            progress: _treeProgress.value,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  context.l10n.profileGratitudeTreeLevel(
                                    treeStageLabel,
                                    treeLevel,
                                  ),
                                  style: Theme.of(context).textTheme.bodyLarge
                                      ?.copyWith(
                                        color: treeStageColor,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ),
                              InkWell(
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => const DewScreen(),
                                    ),
                                  );
                                },
                                borderRadius: BorderRadius.circular(20),
                                child: const Padding(
                                  padding: EdgeInsets.all(4),
                                  child: DewDropIcon(size: 20),
                                ),
                              ),
                            ],
                          ),
                          if (treeStage == _GratitudeTreeStage.withered) ...[
                            Text(
                              treeWarningMessage,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: treeWarningMessageColor,
                                    fontWeight: FontWeight.w600,
                                    height: 1.45,
                                  ),
                            ),
                          ] else ...[
                            Text(
                              context.l10n.profileJourneyTreeMessage,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: AppColors.primaryStrong,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ],
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () => _openRules(context),
                              borderRadius: BorderRadius.circular(14.r),
                              child: Ink(
                                width: double.infinity,
                                padding: EdgeInsets.symmetric(
                                  horizontal: 12.w,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF7F1E8),
                                  borderRadius: BorderRadius.circular(14.r),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.menu_book_outlined,
                                      color: Color(0xFF6E4D34),
                                      size: 16.sp,
                                    ),
                                    SizedBox(width: 8.w),
                                    Expanded(
                                      child: Text(
                                        context.l10n.profileJourneyRulesButton,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: Color(0xFF6E4D34),
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                    ),
                                    SizedBox(width: 8.w),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      color: Color(0xFF6E4D34),
                                      size: 18.sp,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 10.w),
          child: Row(
            children: [
              Text(
                context.l10n.profileJourneyTitle,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppColors.primaryStrong,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                context.l10n.profileJourneyDayCount(joinedDays),
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppColors.primaryStrong,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 10.w),
          child: Text(
            context.l10n.profileJourneyTogetherSinceMessage(joinedDateLabel),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.textPrimary,
              height: 1.55,
            ),
          ),
        ),
      ],
    );
  }
}

/// streakBalance(level) 값을 감사나무 시각 단계로 변환.
/// - 0~3: 시든 나무 (withered)
/// - 4~7: 새싹 (sprout)
/// - 8~15: 어린 나무 (young)
/// - 16+: 무성한 나무 (lush)
_GratitudeTreeStage _resolveTreeStage(int level) {
  if (level <= 3) return _GratitudeTreeStage.withered;
  if (level <= 7) return _GratitudeTreeStage.sprout;
  if (level <= 15) return _GratitudeTreeStage.young;
  return _GratitudeTreeStage.lush;
}

/// 감사나무 4단계. level 구간에 따라 표시 이미지가 달라짐.
enum _GratitudeTreeStage { withered, sprout, young, lush }

class _LocalJournalSection extends StatelessWidget {
  const _LocalJournalSection({required this.localEntriesAsync});

  final AsyncValue<List<JournalEntry>> localEntriesAsync;
  static const int _previewCount = 3;

  void _openAllEntries(BuildContext context, List<JournalEntry> entries) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LocalJournalEntriesScreen(
          initialEntry: entries.isEmpty ? null : entries.first,
          initialCalendarExpanded: true,
        ),
      ),
    );
  }

  void _openEntryFromPreview(
    BuildContext context,
    List<JournalEntry> entries,
    JournalEntry entry,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LocalJournalEntriesScreen(
          initialEntry: entry,
          initialCalendarExpanded: false,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return localEntriesAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(child: AppLoadingIndicator(showProgressLabel: false)),
      ),
      error: (error, stackTrace) =>
          _ProfileFallbackCard(message: context.l10n.profileLoadFailed),
      data: (entries) {
        final sortedEntries = [...entries]
          ..sort((left, right) => right.writtenAt.compareTo(left.writtenAt));

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: context.l10n.profileJournalSectionTitle,
              trailing: TextButton(
                onPressed: sortedEntries.isEmpty
                    ? null
                    : () => _openAllEntries(context, sortedEntries),
                child: Text(context.l10n.viewAllButton),
              ),
            ),
            const SizedBox(height: 3),
            if (sortedEntries.isEmpty)
              _ProfileFallbackCard(
                message: context.l10n.localJournalEmptyMessage,
              )
            else
              Column(
                children: [
                  for (final entry in sortedEntries.take(_previewCount))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _ProfileJournalPreviewCard(
                        entry: entry,
                        onTap: () => _openEntryFromPreview(
                          context,
                          sortedEntries,
                          entry,
                        ),
                      ),
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}

class _ProfileJournalPreviewCard extends StatelessWidget {
  const _ProfileJournalPreviewCard({required this.entry, this.onTap});

  final JournalEntry entry;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20.r),
        child: Ink(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(20.w, 16, 20.w, 18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(color: AppColors.outline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.dateFormatter.formatMonthDayWeekday2(entry.writtenAt),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              JournalStyledText(
                text: entry.content.trim().replaceAll('\n', ' '),
                styleRanges: entry.contentStyleRanges,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFF2D3250),
                  height: 1.65,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileQuickLinksSection extends StatelessWidget {
  const _ProfileQuickLinksSection({required this.profile});

  final UserProfile profile;

  void _openSettings(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfileSettingsScreen(profile: profile),
      ),
    );
  }

  void _openAlerts(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const AlertsScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _ProfileQuickLinkTile(
          icon: Icons.notifications_none_rounded,
          label: context.l10n.profileNotificationSettingsButton,
          onTap: () => _openAlerts(context),
        ),
        const SizedBox(height: 10),
        _ProfileQuickLinkTile(
          icon: Icons.settings_rounded,
          label: context.l10n.profileSettingsTitle,
          onTap: () => _openSettings(context),
        ),
      ],
    );
  }
}

class _ProfileQuickLinkTile extends StatelessWidget {
  const _ProfileQuickLinkTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18.r),
        child: Ink(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(color: AppColors.outline),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppColors.mutedText, size: 20.sp),
              SizedBox(width: 12.w),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.mutedText,
                size: 20.sp,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GratitudeTreePainter extends CustomPainter {
  const _GratitudeTreePainter({
    required this.level,
    required this.isBlocked,
    this.progress = 1.0,
  });

  final int level;
  final bool isBlocked;
  final double progress;

  double _phase(double start, double end) =>
      ((progress - start) / (end - start)).clamp(0.0, 1.0);

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    final groundY = size.height * 0.9;
    final stage = _resolveTreeStage(level);
    final visibleFruitCount = math.min(10, math.max(0, level));
    final shortSide = math.min(size.width, size.height);

    final trunkColor = stage == _GratitudeTreeStage.withered
        ? const Color(0xFF8E7A66)
        : const Color(0xFF8A6547);
    final leafBaseColor = switch (stage) {
      _GratitudeTreeStage.withered => const Color(0xFFD5C5B5),
      _GratitudeTreeStage.sprout => const Color(0xFF9FBE7B),
      _GratitudeTreeStage.young => const Color(0xFF84AC62),
      _GratitudeTreeStage.lush => const Color(0xFF5F8F49),
    };
    final accentLeafBaseColor = switch (stage) {
      _GratitudeTreeStage.withered => const Color(0xFFE6DBCF),
      _GratitudeTreeStage.sprout => const Color(0xFFC4DD96),
      _GratitudeTreeStage.young => const Color(0xFFA8CC7E),
      _GratitudeTreeStage.lush => const Color(0xFF7CAF5B),
    };
    final fruitBaseColor = isBlocked
        ? const Color(0xFFC9B7A3)
        : const Color(0xFFE8875B);

    // Ground grows from center outward
    final groundT = _phase(0.0, 0.14);
    if (groundT > 0) {
      canvas.drawLine(
        Offset(centerX - size.width * 0.32 * groundT, groundY),
        Offset(centerX + size.width * 0.32 * groundT, groundY),
        Paint()
          ..color = const Color(0xFFE9D9BE)
          ..strokeCap = StrokeCap.round
          ..strokeWidth = shortSide * 0.035,
      );
    }

    if (level <= 0) {
      final seedT = _phase(0.35, 1.0);
      if (seedT > 0) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(centerX, groundY - size.height * 0.055),
            width: shortSide * 0.16 * seedT,
            height: shortSide * 0.11 * seedT,
          ),
          Paint()
            ..color = const Color(0xFF8D6847).withValues(alpha: seedT)
            ..style = PaintingStyle.fill,
        );
      }
      return;
    }

    Paint mkTrunk(double width) => Paint()
      ..color = trunkColor
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;

    Paint mkLeaf(Color base, double opacity) => Paint()
      ..color = base.withValues(alpha: opacity)
      ..style = PaintingStyle.fill;

    final trunkBottom = Offset(centerX, groundY - size.height * 0.03);

    // ---- WITHERED ----
    if (stage == _GratitudeTreeStage.withered) {
      final top = Offset(centerX, size.height * 0.42);
      final trunkT = _phase(0.10, 0.48);
      if (trunkT > 0) {
        canvas.drawLine(
          trunkBottom,
          Offset.lerp(trunkBottom, top, trunkT)!,
          mkTrunk(shortSide * 0.029),
        );
      }
      final lBranchT = _phase(0.44, 0.63);
      if (lBranchT > 0) {
        final s = Offset(centerX, groundY - size.height * 0.19);
        final e = Offset(
          centerX - size.width * 0.17,
          groundY - size.height * 0.28,
        );
        canvas.drawLine(
          s,
          Offset.lerp(s, e, lBranchT)!,
          mkTrunk(shortSide * 0.022),
        );
      }
      final rBranchT = _phase(0.49, 0.68);
      if (rBranchT > 0) {
        final s = Offset(centerX, groundY - size.height * 0.14);
        final e = Offset(
          centerX + size.width * 0.2,
          groundY - size.height * 0.23,
        );
        canvas.drawLine(
          s,
          Offset.lerp(s, e, rBranchT)!,
          mkTrunk(shortSide * 0.022),
        );
      }
      if (level >= 2) {
        final t = _phase(0.65, 0.85);
        if (t > 0) {
          canvas.drawCircle(
            Offset(centerX - size.width * 0.11, groundY - size.height * 0.14),
            shortSide * 0.036,
            mkLeaf(leafBaseColor, t),
          );
        }
      }
      if (level >= 3) {
        final t = _phase(0.77, 0.97);
        if (t > 0) {
          canvas.drawCircle(
            Offset(centerX + size.width * 0.13, groundY - size.height * 0.19),
            shortSide * 0.036,
            mkLeaf(accentLeafBaseColor, t),
          );
        }
      }
      return;
    }

    // ---- SPROUT ----
    if (stage == _GratitudeTreeStage.sprout) {
      final sproutTop = Offset(centerX, groundY - size.height * 0.14);
      final trunkT = _phase(0.10, 0.48);
      if (trunkT > 0) {
        canvas.drawLine(
          trunkBottom,
          Offset.lerp(trunkBottom, sproutTop, trunkT)!,
          mkTrunk(shortSide * 0.024),
        );
      }
      final lLeafT = _phase(0.46, 0.74);
      if (lLeafT > 0) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(
              centerX - size.width * 0.11,
              groundY - size.height * 0.18,
            ),
            width: shortSide * 0.16,
            height: shortSide * 0.09,
          ),
          mkLeaf(leafBaseColor, lLeafT),
        );
      }
      final rLeafT = _phase(0.60, 0.88);
      if (rLeafT > 0) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(
              centerX + size.width * 0.11,
              groundY - size.height * 0.23,
            ),
            width: shortSide * 0.16,
            height: shortSide * 0.09,
          ),
          mkLeaf(accentLeafBaseColor, rLeafT),
        );
      }
      return;
    }

    // ---- YOUNG ----
    if (stage == _GratitudeTreeStage.young) {
      final smallTreeTop = Offset(centerX, size.height * 0.42);
      final trunkT = _phase(0.08, 0.40);
      if (trunkT > 0) {
        canvas.drawLine(
          trunkBottom,
          Offset.lerp(trunkBottom, smallTreeTop, trunkT)!,
          mkTrunk(shortSide * 0.031),
        );
      }
      final smallCanopyCenters = <Offset>[
        Offset(
          centerX - size.width * 0.19,
          smallTreeTop.dy + size.height * 0.09,
        ),
        Offset(centerX, smallTreeTop.dy - size.height * 0.02),
        Offset(
          centerX + size.width * 0.19,
          smallTreeTop.dy + size.height * 0.07,
        ),
      ];
      for (int i = 0; i < smallCanopyCenters.length; i++) {
        final t = _phase(0.38 + i * 0.07, 0.62 + i * 0.07);
        if (t > 0) {
          canvas.drawCircle(
            smallCanopyCenters[i],
            shortSide * 0.11,
            mkLeaf(leafBaseColor, t),
          );
        }
      }
      final accentT = _phase(0.60, 0.78);
      if (accentT > 0) {
        canvas.drawCircle(
          Offset(
            centerX + size.width * 0.02,
            smallTreeTop.dy + size.height * 0.11,
          ),
          shortSide * 0.09,
          mkLeaf(accentLeafBaseColor, accentT),
        );
      }
      final smallFruitCenters = <Offset>[
        Offset(
          centerX - size.width * 0.13,
          smallTreeTop.dy + size.height * 0.07,
        ),
        Offset(
          centerX + size.width * 0.11,
          smallTreeTop.dy + size.height * 0.11,
        ),
      ];
      for (int i = 0; i < math.min(visibleFruitCount, 2); i++) {
        final t = _phase(0.76 + i * 0.10, 0.92 + i * 0.10);
        if (t > 0) {
          canvas.drawCircle(
            smallFruitCenters[i],
            shortSide * 0.036,
            mkLeaf(fruitBaseColor, t),
          );
        }
      }
      return;
    }

    // ---- LUSH ----
    final normalizedTrunkTop = Offset(centerX, size.height * 0.28);
    final trunkT = _phase(0.06, 0.34);
    if (trunkT > 0) {
      canvas.drawLine(
        trunkBottom,
        Offset.lerp(trunkBottom, normalizedTrunkTop, trunkT)!,
        mkTrunk(shortSide * 0.038),
      );
    }

    final lBranchStart = Offset(
      centerX,
      normalizedTrunkTop.dy + size.height * 0.2,
    );
    final lBranchEnd = Offset(
      centerX - size.width * 0.19,
      normalizedTrunkTop.dy + size.height * 0.16,
    );
    final rBranchStart = Offset(
      centerX,
      normalizedTrunkTop.dy + size.height * 0.16,
    );
    final rBranchEnd = Offset(
      centerX + size.width * 0.19,
      normalizedTrunkTop.dy + size.height * 0.11,
    );

    final lBranchT = _phase(0.30, 0.50);
    if (lBranchT > 0) {
      canvas.drawLine(
        lBranchStart,
        Offset.lerp(lBranchStart, lBranchEnd, lBranchT)!,
        mkTrunk(shortSide * 0.038),
      );
    }
    final rBranchT = _phase(0.34, 0.54);
    if (rBranchT > 0) {
      canvas.drawLine(
        rBranchStart,
        Offset.lerp(rBranchStart, rBranchEnd, rBranchT)!,
        mkTrunk(shortSide * 0.038),
      );
    }

    final canopyCenters = <Offset>[
      Offset(
        centerX - size.width * 0.26,
        normalizedTrunkTop.dy + size.height * 0.09,
      ),
      Offset(
        centerX - size.width * 0.09,
        normalizedTrunkTop.dy - size.height * 0.05,
      ),
      Offset(
        centerX + size.width * 0.13,
        normalizedTrunkTop.dy - size.height * 0.09,
      ),
      Offset(
        centerX + size.width * 0.3,
        normalizedTrunkTop.dy + size.height * 0.07,
      ),
      Offset(centerX, normalizedTrunkTop.dy + size.height * 0.14),
    ];
    for (int i = 0; i < canopyCenters.length; i++) {
      final t = _phase(0.48 + i * 0.04, 0.66 + i * 0.04);
      if (t > 0) {
        canvas.drawCircle(
          canopyCenters[i],
          shortSide * 0.135,
          mkLeaf(leafBaseColor, t),
        );
      }
    }

    final accentCenters = <Offset>[
      Offset(
        centerX - size.width * 0.15,
        normalizedTrunkTop.dy + size.height * 0.02,
      ),
      Offset(
        centerX + size.width * 0.11,
        normalizedTrunkTop.dy + size.height * 0.04,
      ),
      Offset(
        centerX + size.width * 0.02,
        normalizedTrunkTop.dy - size.height * 0.13,
      ),
    ];
    for (int i = 0; i < accentCenters.length; i++) {
      final t = _phase(0.64 + i * 0.04, 0.81 + i * 0.04);
      if (t > 0) {
        canvas.drawCircle(
          accentCenters[i],
          shortSide * 0.09,
          mkLeaf(accentLeafBaseColor, t),
        );
      }
    }

    final fruitCenters = <Offset>[
      Offset(
        centerX - size.width * 0.06,
        normalizedTrunkTop.dy - size.height * 0.07,
      ),
      Offset(
        centerX + size.width * 0.24,
        normalizedTrunkTop.dy - size.height * 0.02,
      ),
      Offset(
        centerX - size.width * 0.15,
        normalizedTrunkTop.dy + size.height * 0.15,
      ),
      Offset(
        centerX + size.width * 0.04,
        normalizedTrunkTop.dy + size.height * 0.13,
      ),
    ];
    final displayedFruits = fruitCenters
        .take(math.min(visibleFruitCount, 4))
        .toList();
    for (int i = 0; i < displayedFruits.length; i++) {
      final t = _phase(0.77 + i * 0.05, 0.91 + i * 0.05);
      if (t > 0) {
        canvas.drawCircle(
          displayedFruits[i],
          shortSide * 0.04,
          mkLeaf(fruitBaseColor, t),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GratitudeTreePainter oldDelegate) {
    return oldDelegate.level != level ||
        oldDelegate.isBlocked != isBlocked ||
        oldDelegate.progress != progress;
  }
}

class _ProfileFallbackCard extends StatelessWidget {
  const _ProfileFallbackCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: AppColors.outline),
      ),
      child: Text(
        message,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: AppColors.mutedText,
          height: 1.55,
        ),
      ),
    );
  }
}
