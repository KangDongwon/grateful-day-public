import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gratefulday/app/screens/main/account_info_screen.dart';

import '../../l10n/app_date_formatter.dart';
import '../../l10n/country_display.dart';
import '../../l10n/l10n.dart';
import '../../models/journal_entry.dart';
import '../../models/user_profile.dart';
import '../../providers/app_providers.dart';
import '../../services/account_management_service.dart';
import '../../services/legal_document_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_content_widgets.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/app_loading_overlay.dart';
import '../../widgets/app_network_image.dart';
import '../../widgets/styled_read_only_text_field.dart';
import 'gratitude_rules_screen.dart';
import 'legal_document_screen.dart';
import 'local_journal_entries_screen.dart';

class AccountHealthScreen extends ConsumerStatefulWidget {
  const AccountHealthScreen({super.key});

  @override
  ConsumerState<AccountHealthScreen> createState() =>
      _AccountHealthScreenState();
}

class _AccountHealthScreenState extends ConsumerState<AccountHealthScreen> {
  Future<void> _deleteAccount({required bool isAnonymous}) async {
    final accountManagementService = ref.read(accountManagementServiceProvider);
    final hasVisibleEntries = await accountManagementService
        .hasVisiblePublicJournalEntries();
    if (hasVisibleEntries) {
      if (!mounted) return;
      final continueDeletion = await showAppConfirmDialog(
        context,
        title: context.l10n.deleteAccountVisibleEntriesTitle,
        content: Text(
          context.l10n.deleteAccountVisibleEntriesContinueMessage,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.6),
        ),
        cancelLabel: context.l10n.profileImageCancel,
        confirmLabel: context.l10n.deleteAccountContinueButton,
      );
      if (continueDeletion != true || !mounted) {
        return;
      }
    }

    if (!mounted) return;
    final confirmed = await showAppConfirmDialog(
      context,
      title: context.l10n.deleteAccountDialogTitle,
      content: Text(
        hasVisibleEntries
            ? context.l10n.deleteAccountDialogMessageWithVisibleEntries
            : context.l10n.deleteAccountDialogMessage,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.6),
      ),
      cancelLabel: context.l10n.profileImageCancel,
      confirmLabel: context.l10n.deleteAccountButton,
      destructive: true,
    );
    if (confirmed != true || !mounted) {
      return;
    }

    if (isAnonymous) {
      final confirmedAnonymousWarning = await showAppConfirmDialog(
        context,
        title: context.l10n.deleteAnonymousWarningTitle,
        content: Text(
          context.l10n.deleteAnonymousWarningMessage,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.6),
        ),
        cancelLabel: context.l10n.profileImageCancel,
        confirmLabel: context.l10n.deleteAccountButton,
        destructive: true,
      );
      if (confirmedAnonymousWarning != true || !mounted) {
        return;
      }
    }

    showAppLoadingDialog(
      context: context,
      title: context.l10n.deleteAccountLoadingTitle,
      message: context.l10n.deleteAccountLoadingMessage,
      showProgressLabel: false,
    );

    try {
      await accountManagementService.requestCurrentAccountDeletion();
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
    } on AccountDeletionException catch (error) {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      final message = error.code == 'requires-recent-login'
          ? context.l10n.deleteAccountRequiresRecentLoginMessage
          : context.l10n.deleteAccountFailedMessage;
      await showAppMessageDialog(
        context,
        message: message,
        confirmLabel: context.l10n.confirmButton,
      );
    } catch (_) {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      await showAppMessageDialog(
        context,
        message: context.l10n.deleteAccountFailedMessage,
        confirmLabel: context.l10n.confirmButton,
      );
    }
  }

  void _openLegalDocument({required LegalDocumentType type}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => LegalDocumentScreen(type: type)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(currentUserProfileProvider);
    final localEntriesAsync = ref.watch(latestLocalJournalEntriesProvider);
    final profile = profileAsync.asData?.value;

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(context.l10n.accountHealthTitle),
      ),
      body: SafeArea(
        child: profile == null && profileAsync.hasError
            ? _ScreenBody(
                child: _FallbackCard(message: context.l10n.profileLoadFailed),
              )
            : profile == null && profileAsync.isLoading
            ? const _ScreenBody(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: AppLoadingIndicator(showProgressLabel: false),
                  ),
                ),
              )
            : profile == null
            ? _ScreenBody(
                child: _FallbackCard(message: context.l10n.profileEmptyMessage),
              )
            : _ScreenBody(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ProfileHeroReadOnly(profile: profile),
                    const SizedBox(height: 20),
                    _ProfileStatusReadOnly(profile: profile),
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
                    _BottomActionSection(
                      onTermsTap: () => _openLegalDocument(
                        type: LegalDocumentType.termsOfService,
                      ),
                      onPrivacyTap: () => _openLegalDocument(
                        type: LegalDocumentType.privacyPolicy,
                      ),
                      onAccountInfoTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => AccountInfoScreen(profile: profile),
                          ),
                        );
                      },
                      onDeleteTap: () =>
                          _deleteAccount(isAnonymous: profile.isAnonymous),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _ScreenBody extends StatelessWidget {
  const _ScreenBody({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.fromLTRB(20.w, 10, 20.w, 120),
      children: [child],
    );
  }
}

class _ProfileHeroReadOnly extends StatelessWidget {
  const _ProfileHeroReadOnly({required this.profile});

  final UserProfile profile;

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
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileStatusReadOnly extends StatelessWidget {
  const _ProfileStatusReadOnly({required this.profile});

  final UserProfile profile;

  void _openRules(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const GratitudeRulesScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final joinedDate = profile.createdAt;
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
    final treeLevel = math.max(0, profile.streakBalance);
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
          child: IntrinsicHeight(
            child: Row(
              children: [
                SizedBox(
                  width: 92.w,
                  height: 110,
                  child: CustomPaint(
                    painter: _GratitudeTreePainter(
                      level: treeLevel,
                      isBlocked: profile.status == UserStatus.blocked,
                    ),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n.profileGratitudeTreeLevel(
                          treeStageLabel,
                          treeLevel,
                        ),
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: treeStageColor,
                          fontWeight: FontWeight.w700,
                        ),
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
                              children: [
                                Icon(
                                  Icons.menu_book_outlined,
                                  color: const Color(0xFF6E4D34),
                                  size: 16.sp,
                                ),
                                SizedBox(width: 8.w),
                                Expanded(
                                  child: Text(
                                    context.l10n.profileJourneyRulesButton,
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          color: const Color(0xFF6E4D34),
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                ),
                                SizedBox(width: 8.w),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: const Color(0xFF6E4D34),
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
          _FallbackCard(message: context.l10n.profileLoadFailed),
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
              _FallbackCard(message: context.l10n.localJournalEmptyMessage)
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
              StyledReadOnlyTextField(
                text: entry.content,
                styleRanges: entry.contentStyleRanges,
                minLines: 1,
                maxLines: 3,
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

class _BottomActionSection extends StatelessWidget {
  const _BottomActionSection({
    required this.onTermsTap,
    required this.onPrivacyTap,
    required this.onAccountInfoTap,
    required this.onDeleteTap,
  });

  final VoidCallback onTermsTap;
  final VoidCallback onPrivacyTap;
  final VoidCallback onAccountInfoTap;
  final VoidCallback onDeleteTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _ActionTile(
          icon: Icons.description_outlined,
          label: context.l10n.termsOfServiceButton,
          onTap: onTermsTap,
        ),
        const SizedBox(height: 10),
        _ActionTile(
          icon: Icons.privacy_tip_outlined,
          label: context.l10n.privacyPolicyButton,
          onTap: onPrivacyTap,
        ),
        const SizedBox(height: 10),
        _ActionTile(
          icon: Icons.account_circle_outlined,
          label: context.l10n.profileAccountInfoButton,
          onTap: onAccountInfoTap,
        ),
        const SizedBox(height: 10),
        _ActionTile(
          icon: Icons.delete_outline_rounded,
          label: context.l10n.deleteAccountButton,
          color: const Color(0xFFB85E3B),
          onTap: onDeleteTap,
        ),
        const SizedBox(height: 10),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(color: AppColors.outline),
          ),
          child: Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                color: AppColors.textPrimary,
                size: 20.sp,
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Text(
                  context.l10n.accountHealthAppVersionLabel,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const _AppVersionLabel(),
            ],
          ),
        ),
      ],
    );
  }
}

class _AppVersionLabel extends ConsumerWidget {
  const _AppVersionLabel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final label = ref.watch(currentAppVersionLabelProvider).asData?.value;
    if (label == null) return const SizedBox.shrink();
    return Text(
      label,
      style: Theme.of(
        context,
      ).textTheme.bodyMedium?.copyWith(color: AppColors.mutedText),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final foreground = color ?? AppColors.textPrimary;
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
              Icon(icon, color: foreground, size: 20.sp),
              SizedBox(width: 12.w),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: foreground,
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

class _FallbackCard extends StatelessWidget {
  const _FallbackCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20.w, 20, 20.w, 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: AppColors.outline),
      ),
      child: Text(
        message,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: AppColors.mutedText),
      ),
    );
  }
}

_GratitudeTreeStage _resolveTreeStage(int level) {
  if (level <= 3) return _GratitudeTreeStage.withered;
  if (level <= 7) return _GratitudeTreeStage.sprout;
  if (level <= 15) return _GratitudeTreeStage.young;
  return _GratitudeTreeStage.lush;
}

enum _GratitudeTreeStage { withered, sprout, young, lush }

class _GratitudeTreePainter extends CustomPainter {
  const _GratitudeTreePainter({required this.level, required this.isBlocked});

  final int level;
  final bool isBlocked;

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    final groundY = size.height * 0.9;
    final stage = _resolveTreeStage(level);
    final visibleFruitCount = math.min(10, math.max(0, level));
    final shortSide = math.min(size.width, size.height);

    final groundPaint = Paint()
      ..color = const Color(0xFFE9D9BE)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = shortSide * 0.035;
    canvas.drawLine(
      Offset(centerX - size.width * 0.32, groundY),
      Offset(centerX + size.width * 0.32, groundY),
      groundPaint,
    );

    if (level <= 0) {
      final seedPaint = Paint()..color = const Color(0xFF8D6847);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(centerX, groundY - size.height * 0.055),
          width: shortSide * 0.16,
          height: shortSide * 0.11,
        ),
        seedPaint,
      );
      return;
    }

    final trunkPaint = Paint()
      ..color = stage == _GratitudeTreeStage.withered
          ? const Color(0xFF8E7A66)
          : const Color(0xFF8A6547)
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..strokeWidth = shortSide * 0.038;
    final leafPaint = Paint()
      ..color = switch (stage) {
        _GratitudeTreeStage.withered => const Color(0xFFD5C5B5),
        _GratitudeTreeStage.sprout => const Color(0xFF9FBE7B),
        _GratitudeTreeStage.young => const Color(0xFF84AC62),
        _GratitudeTreeStage.lush => const Color(0xFF5F8F49),
      }
      ..style = PaintingStyle.fill;
    final accentLeafPaint = Paint()
      ..color = switch (stage) {
        _GratitudeTreeStage.withered => const Color(0xFFE6DBCF),
        _GratitudeTreeStage.sprout => const Color(0xFFC4DD96),
        _GratitudeTreeStage.young => const Color(0xFFA8CC7E),
        _GratitudeTreeStage.lush => const Color(0xFF7CAF5B),
      }
      ..style = PaintingStyle.fill;
    final shouldDrawFruit = true;
    final fruitPaint = Paint()
      ..color = isBlocked ? const Color(0xFFC9B7A3) : const Color(0xFFE8875B)
      ..style = PaintingStyle.fill;

    final trunkBottom = Offset(centerX, groundY - size.height * 0.03);

    if (stage == _GratitudeTreeStage.withered) {
      final top = Offset(centerX, size.height * 0.42);
      canvas.drawLine(
        trunkBottom,
        top,
        trunkPaint..strokeWidth = shortSide * 0.029,
      );
      canvas.drawLine(
        Offset(centerX, groundY - size.height * 0.19),
        Offset(centerX - size.width * 0.17, groundY - size.height * 0.28),
        trunkPaint..strokeWidth = shortSide * 0.022,
      );
      canvas.drawLine(
        Offset(centerX, groundY - size.height * 0.14),
        Offset(centerX + size.width * 0.2, groundY - size.height * 0.23),
        trunkPaint..strokeWidth = shortSide * 0.022,
      );
      if (level >= 2) {
        canvas.drawCircle(
          Offset(centerX - size.width * 0.11, groundY - size.height * 0.14),
          shortSide * 0.036,
          leafPaint,
        );
      }
      if (level >= 3) {
        canvas.drawCircle(
          Offset(centerX + size.width * 0.13, groundY - size.height * 0.19),
          shortSide * 0.036,
          accentLeafPaint,
        );
      }
      return;
    }

    if (stage == _GratitudeTreeStage.sprout) {
      final sproutTop = Offset(centerX, groundY - size.height * 0.14);
      canvas.drawLine(
        trunkBottom,
        sproutTop,
        trunkPaint..strokeWidth = shortSide * 0.024,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(
            centerX - size.width * 0.11,
            groundY - size.height * 0.18,
          ),
          width: shortSide * 0.16,
          height: shortSide * 0.09,
        ),
        leafPaint,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(
            centerX + size.width * 0.11,
            groundY - size.height * 0.23,
          ),
          width: shortSide * 0.16,
          height: shortSide * 0.09,
        ),
        accentLeafPaint,
      );
      return;
    }

    if (stage == _GratitudeTreeStage.young) {
      final smallTreeTop = Offset(centerX, size.height * 0.42);
      canvas.drawLine(
        trunkBottom,
        smallTreeTop,
        trunkPaint..strokeWidth = shortSide * 0.031,
      );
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
      for (final center in smallCanopyCenters) {
        canvas.drawCircle(center, shortSide * 0.11, leafPaint);
      }
      canvas.drawCircle(
        Offset(
          centerX + size.width * 0.02,
          smallTreeTop.dy + size.height * 0.11,
        ),
        shortSide * 0.09,
        accentLeafPaint,
      );
      final smallFruitCenters = <Offset>[
        Offset(
          centerX - size.width * 0.13,
          smallTreeTop.dy + size.height * 0.07,
        ),
        Offset(
          centerX + size.width * 0.11,
          smallTreeTop.dy + size.height * 0.11,
        ),
        Offset(
          centerX + size.width * 0.02,
          smallTreeTop.dy - size.height * 0.02,
        ),
        Offset(
          centerX - size.width * 0.04,
          smallTreeTop.dy + size.height * 0.18,
        ),
        Offset(
          centerX + size.width * 0.22,
          smallTreeTop.dy + size.height * 0.02,
        ),
      ];
      for (final center in smallFruitCenters.take(
        math.min(visibleFruitCount, 2),
      )) {
        canvas.drawCircle(center, shortSide * 0.036, fruitPaint);
      }
      return;
    }

    final normalizedTrunkTop = Offset(centerX, size.height * 0.28);
    canvas.drawLine(trunkBottom, normalizedTrunkTop, trunkPaint);

    final branchLeft = Offset(
      centerX - size.width * 0.19,
      normalizedTrunkTop.dy + size.height * 0.16,
    );
    final branchRight = Offset(
      centerX + size.width * 0.19,
      normalizedTrunkTop.dy + size.height * 0.11,
    );
    canvas.drawLine(
      Offset(centerX, normalizedTrunkTop.dy + size.height * 0.2),
      branchLeft,
      trunkPaint,
    );
    canvas.drawLine(
      Offset(centerX, normalizedTrunkTop.dy + size.height * 0.16),
      branchRight,
      trunkPaint,
    );

    final canopyCenters = <Offset>[
      Offset(
        centerX - size.width * 0.26,
        normalizedTrunkTop.dy + size.height * 0.09,
      ),
      Offset(
        centerX - size.width * 0.09,
        normalizedTrunkTop.dy + size.height * 0.01,
      ),
      Offset(centerX + size.width * 0.09, normalizedTrunkTop.dy),
      Offset(
        centerX + size.width * 0.25,
        normalizedTrunkTop.dy + size.height * 0.07,
      ),
      Offset(centerX, normalizedTrunkTop.dy - size.height * 0.07),
      Offset(
        centerX - size.width * 0.02,
        normalizedTrunkTop.dy + size.height * 0.13,
      ),
    ];

    for (final center in canopyCenters) {
      canvas.drawCircle(center, shortSide * 0.115, leafPaint);
    }
    canvas.drawCircle(
      Offset(
        centerX + size.width * 0.03,
        normalizedTrunkTop.dy + size.height * 0.02,
      ),
      shortSide * 0.102,
      accentLeafPaint,
    );

    final fruitCenters = <Offset>[
      Offset(
        centerX - size.width * 0.19,
        normalizedTrunkTop.dy + size.height * 0.06,
      ),
      Offset(
        centerX - size.width * 0.05,
        normalizedTrunkTop.dy - size.height * 0.02,
      ),
      Offset(
        centerX + size.width * 0.1,
        normalizedTrunkTop.dy + size.height * 0.01,
      ),
      Offset(
        centerX + size.width * 0.24,
        normalizedTrunkTop.dy + size.height * 0.06,
      ),
      Offset(centerX, normalizedTrunkTop.dy - size.height * 0.1),
      Offset(
        centerX - size.width * 0.12,
        normalizedTrunkTop.dy + size.height * 0.14,
      ),
      Offset(
        centerX + size.width * 0.03,
        normalizedTrunkTop.dy + size.height * 0.13,
      ),
      Offset(
        centerX + size.width * 0.16,
        normalizedTrunkTop.dy + size.height * 0.16,
      ),
      Offset(
        centerX - size.width * 0.24,
        normalizedTrunkTop.dy + size.height * 0.15,
      ),
      Offset(
        centerX + size.width * 0.31,
        normalizedTrunkTop.dy + size.height * 0.13,
      ),
    ];

    final displayedFruitCenters = stage == _GratitudeTreeStage.lush
        ? <Offset>[
            fruitCenters[1].translate(0, -size.height * 0.12),
            fruitCenters[3].translate(0, -size.height * 0.06),
            fruitCenters[5].translate(0, -size.height * 0.06),
            fruitCenters[6].translate(0, -size.height * 0.06),
          ].take(math.min(visibleFruitCount, 4))
        : fruitCenters.take(visibleFruitCount);
    if (shouldDrawFruit) {
      for (final center in displayedFruitCenters) {
        canvas.drawCircle(center, shortSide * 0.032, fruitPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GratitudeTreePainter oldDelegate) {
    return oldDelegate.level != level || oldDelegate.isBlocked != isBlocked;
  }
}
