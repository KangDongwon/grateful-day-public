import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:share_plus/share_plus.dart';

import '../../l10n/l10n.dart';
import '../../models/invite_code.dart';
import '../../models/user_profile.dart';
import '../../providers/app_providers.dart';
import '../../services/invite_code_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/app_loading_overlay.dart';
import '../auth/email_entry_screen.dart';
import 'account_health_screen.dart';
import 'gratitude_rules_screen.dart';

class InviteCodeManagementScreen extends ConsumerStatefulWidget {
  const InviteCodeManagementScreen({super.key});

  @override
  ConsumerState<InviteCodeManagementScreen> createState() =>
      _InviteCodeManagementScreenState();
}

class _InviteCodeManagementScreenState
    extends ConsumerState<InviteCodeManagementScreen> {
  late Future<InviteDashboardData> _dashboardFuture;
  InviteDashboardData? _lastDashboardData;
  String? _lastDashboardProfileFingerprint;
  bool _didAttemptVerifiedSyncRecovery = false;

  @override
  void initState() {
    super.initState();
    _dashboardFuture = _loadDashboard();
  }

  Future<InviteDashboardData> _loadDashboard({UserProfile? profile}) {
    return ref
        .read(inviteCodeServiceProvider)
        .loadInviteDashboard(profile: profile);
  }

  Future<InviteDashboardData> _reloadDashboard({UserProfile? profile}) async {
    final dashboard = await _loadDashboard(profile: profile);
    if (!mounted) return dashboard;
    setState(() {
      _lastDashboardData = dashboard;
      _dashboardFuture = Future<InviteDashboardData>.value(dashboard);
    });
    return dashboard;
  }

  String _profileFingerprint(UserProfile? profile) {
    if (profile == null) return 'null';
    return [
      profile.uid,
      profile.emailVerified.toString(),
      profile.status.name,
      profile.invitePrivilegeEnabled.toString(),
      profile.inviteCount.toString(),
      profile.lockedInviteeCount.toString(),
    ].join('|');
  }

  String _blockedReasonMessage(String? code) {
    return switch (code) {
      'network' => context.l10n.inviteCodeErrorNetwork,
      'email_unverified' => context.l10n.inviteCodeEmailVerificationHint,
      'blocked' => context.l10n.profileBlockedMessage,
      'locked_invitees' => context.l10n.inviteBlockedByLockedUsersMessage,
      'daily_limit' => context.l10n.inviteBlockedByDailyLimitMessage,
      _ => context.l10n.inviteCodeReadyDescription,
    };
  }

  String _inviteCodeUnavailableMessage(InviteCode? code) {
    if (code == null) {
      return context.l10n.inviteCodeErrorUnavailable;
    }
    return switch (code.status) {
      InviteCodeStatus.used => context.l10n.inviteCodeErrorUsed,
      InviteCodeStatus.expired => context.l10n.inviteCodeErrorExpired,
      InviteCodeStatus.invalidated => context.l10n.inviteCodeErrorUnavailable,
      InviteCodeStatus.active when !code.expiresAt.isAfter(DateTime.now()) =>
        context.l10n.inviteCodeErrorExpired,
      _ => context.l10n.inviteCodeErrorUnavailable,
    };
  }

  bool _isInviteCodeUnavailable(InviteCode code) {
    return code.status != InviteCodeStatus.active ||
        !code.expiresAt.isAfter(DateTime.now());
  }

  String _inviteCodeAvailabilityLabel(InviteCode code) {
    if (code.status == InviteCodeStatus.used) {
      return context.l10n.inviteTabCodeUsedLabel;
    }
    if (code.status == InviteCodeStatus.invalidated) {
      return context.l10n.inviteTabCodeUnavailableLabel;
    }
    if (code.status == InviteCodeStatus.expired ||
        !code.expiresAt.isAfter(DateTime.now())) {
      return context.l10n.inviteTabCodeExpiredLabel;
    }
    final now = DateTime.now();
    final formatted = '${now.month}월 ${now.day}일 24:00';
    return context.l10n.inviteTabCodeUsableUntilLabel(formatted);
  }

  Future<void> _generateInviteCode(InviteDashboardData dashboard) async {
    if (!dashboard.canGenerate) {
      if (dashboard.blockedReason == 'email_unverified') {
        Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => EmailEntryScreen()));
      }
      return;
    }

    showAppLoadingDialog(
      context: context,
      title: context.l10n.inviteTabTitle,
      message: context.l10n.inviteCodeGeneratingMessage,
      showProgressLabel: false,
    );

    try {
      await ref.read(inviteCodeServiceProvider).generateInviteCode();
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      final latestProfile = ref.read(currentUserProfileProvider).asData?.value;
      await _reloadDashboard(profile: latestProfile);
    } catch (error) {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      await showAppMessageDialog(
        context,
        message: _blockedReasonMessage(
          error is InviteCodeValidationException ? error.code : null,
        ),
        confirmLabel: context.l10n.confirmButton,
      );
    }
  }

  Future<void> _shareInviteCode(String code, BuildContext buttonContext) async {
    final l10n = context.l10n;
    final box = buttonContext.findRenderObject() as RenderBox?;
    final sharePositionOrigin = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    final latestProfile = ref.read(currentUserProfileProvider).asData?.value;
    final latestDashboard = await _reloadDashboard(profile: latestProfile);
    final latestCode = latestDashboard.currentCode;
    if (latestCode == null ||
        latestCode.code != code ||
        _isInviteCodeUnavailable(latestCode)) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        message: _inviteCodeUnavailableMessage(latestCode),
        tone: AppSnackBarTone.warning,
      );
      return;
    }
    await Clipboard.setData(ClipboardData(text: code));
    try {
      final result = await SharePlus.instance.share(
        ShareParams(
          text: l10n.inviteTabShareMessage(code),
          sharePositionOrigin: sharePositionOrigin,
        ),
      );
      debugPrint('invite share result: ${result.status}');
    } catch (error, stackTrace) {
      debugPrint('invite share failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      showAppSnackBar(
        context,
        message: l10n.inviteTabCodeCopied,
        tone: AppSnackBarTone.info,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentProfile = ref.watch(currentUserProfileProvider).asData?.value;
    final currentEmailVerified = currentProfile?.emailVerified;
    final authEmailVerified =
        ref.read(authServiceProvider).currentUser?.emailVerified ?? false;
    final profileFingerprint = _profileFingerprint(currentProfile);
    if (_lastDashboardProfileFingerprint != profileFingerprint) {
      _lastDashboardProfileFingerprint = profileFingerprint;
      if (currentEmailVerified == true) {
        _didAttemptVerifiedSyncRecovery = false;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() {
          _dashboardFuture = _loadDashboard(profile: currentProfile);
        });
      });
    }
    if (authEmailVerified &&
        currentEmailVerified == false &&
        !_didAttemptVerifiedSyncRecovery) {
      _didAttemptVerifiedSyncRecovery = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        try {
          await ref
              .read(userProfileServiceProvider)
              .syncCurrentUserAuthFields();
        } finally {
          if (mounted) {
            setState(() {
              _dashboardFuture = _loadDashboard(profile: currentProfile);
            });
          }
        }
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.inviteTabTitle),
        actions: [
          Padding(
            padding: EdgeInsets.only(right: 6.w),
            child: IconButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const GratitudeRulesScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.menu_book_outlined),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder<InviteDashboardData>(
          initialData: _lastDashboardData,
          future: _dashboardFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done &&
                snapshot.data == null) {
              return const Center(
                child: AppLoadingIndicator(showProgressLabel: false),
              );
            }

            final dashboard =
                snapshot.data ??
                const InviteDashboardData(
                  canGenerate: false,
                  totalInvitedCount: 0,
                  lockedInviteeCount: 0,
                );
            _lastDashboardData = dashboard;

            final requiresEmailVerification =
                dashboard.blockedReason == 'email_unverified';
            final hasCurrentCode = dashboard.currentCode != null;
            final isCurrentCodeUnavailable =
                hasCurrentCode &&
                _isInviteCodeUnavailable(dashboard.currentCode!);
            final showBlockedState =
                dashboard.blockedReason != null &&
                dashboard.blockedReason != 'email_unverified' &&
                !hasCurrentCode;

            return ListView(
              padding: EdgeInsets.fromLTRB(20.w, 10, 20.w, 120),
              children: [
                const _InviteIntroSection(),
                const SizedBox(height: 22),
                if (requiresEmailVerification)
                  _InviteSectionCard(
                    title: context.l10n.inviteTabRequirementTitle,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.l10n.inviteTabRequirementBody,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: AppColors.mutedText),
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => EmailEntryScreen(),
                              ),
                            );
                          },
                          child: Text(context.l10n.inviteTabVerifyButton),
                        ),
                      ],
                    ),
                  )
                else
                  _InviteSectionCard(
                    title: context.l10n.inviteTabCodeSectionTitle,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (hasCurrentCode) ...[
                          Opacity(
                            opacity: isCurrentCodeUnavailable ? 0.45 : 1,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: double.infinity,
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 18.w,
                                    vertical: 18,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceSoft,
                                    borderRadius: BorderRadius.circular(18.r),
                                    border: Border.all(
                                      color: AppColors.outline,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            _inviteCodeAvailabilityLabel(
                                              dashboard.currentCode!,
                                            ),
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyMedium
                                                ?.copyWith(
                                                  color: AppColors.mutedText,
                                                ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          Expanded(
                                            child: SelectableText(
                                              dashboard.currentCode!.code,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .headlineSmall
                                                  ?.copyWith(
                                                    color:
                                                        AppColors.primaryStrong,
                                                    fontWeight: FontWeight.w700,
                                                    letterSpacing: 1.5,
                                                  ),
                                            ),
                                          ),
                                          SizedBox(width: 8.w),
                                          Builder(
                                            builder: (buttonContext) {
                                              return OutlinedButton.icon(
                                                onPressed:
                                                    isCurrentCodeUnavailable
                                                    ? null
                                                    : () => _shareInviteCode(
                                                        dashboard
                                                            .currentCode!
                                                            .code,
                                                        buttonContext,
                                                      ),
                                                icon: const Icon(
                                                  Icons.ios_share_rounded,
                                                  size: 18,
                                                ),
                                                label: Text(
                                                  context
                                                      .l10n
                                                      .inviteTabShareButton,
                                                ),
                                                style: OutlinedButton.styleFrom(
                                                  foregroundColor:
                                                      AppColors.primaryStrong,
                                                  side: BorderSide(
                                                    color: AppColors.outline,
                                                  ),
                                                  backgroundColor: Colors.white,
                                                  padding: EdgeInsets.symmetric(
                                                    horizontal: 10.w,
                                                    vertical: 10,
                                                  ),
                                                  textStyle: Theme.of(context)
                                                      .textTheme
                                                      .bodySmall
                                                      ?.copyWith(
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          14.r,
                                                        ),
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                                _InviteRuleLine(
                                  text: context.l10n.inviteTabCodeRuleDirect,
                                ),
                                const SizedBox(height: 5),
                                _InviteRuleLine(
                                  text: context.l10n.inviteTabCodeRuleLeak,
                                ),
                                const SizedBox(height: 5),
                                _InviteRuleLine(
                                  text: context.l10n.inviteTabCodeRuleSingleUse,
                                ),
                                const SizedBox(height: 5),
                                _InviteRuleLine(
                                  text: context
                                      .l10n
                                      .inviteTabCodeRuleExpiresToday,
                                ),
                                const SizedBox(height: 5),
                                _InviteRuleLine(
                                  text: context
                                      .l10n
                                      .inviteTabCodeRuleRegenerateTomorrow,
                                ),
                              ],
                            ),
                          ),
                        ] else ...[
                          if (!showBlockedState) ...[
                            const SizedBox(height: 5),
                            _InviteRuleLine(
                              text: context.l10n.inviteTabCodeEmptyRuleDaily,
                            ),
                            const SizedBox(height: 5),
                            _InviteRuleLine(
                              text: context.l10n.inviteTabCodeEmptyRuleShare,
                            ),
                          ],
                          const SizedBox(height: 14),
                          FilledButton(
                            onPressed: showBlockedState
                                ? null
                                : () => _generateInviteCode(dashboard),
                            child: Text(context.l10n.generateInviteCodeButton),
                          ),
                          if (showBlockedState) ...[
                            const SizedBox(height: 10),
                            TextButton(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const AccountHealthScreen(),
                                  ),
                                );
                              },
                              child: Text(context.l10n.accountHealthTitle),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _InviteIntroSection extends StatelessWidget {
  const _InviteIntroSection();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 4.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34.w,
                height: 1.5,
                decoration: BoxDecoration(
                  color: AppColors.secondaryStrong,
                  borderRadius: BorderRadius.circular(999.r),
                ),
              ),
              SizedBox(width: 10.w),
              Text(
                context.l10n.inviteTabIntroBadge,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.primaryStrong,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            context.l10n.inviteTabIntroTitle,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: AppColors.primaryStrong,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            context.l10n.inviteTabIntroBody,
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(color: AppColors.mutedText),
          ),
          const SizedBox(height: 20),
          Container(
            padding: EdgeInsets.only(left: 14.w),
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(
                  color: AppColors.secondaryStrong.withValues(alpha: 0.9),
                  width: 3,
                ),
              ),
            ),
            child: Text(
              context.l10n.inviteTabRequirementMotivation,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Color.lerp(
                  AppColors.primaryStrong,
                  AppColors.textPrimary,
                  0.45,
                ),
                fontWeight: FontWeight.w600,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InviteRuleLine extends StatelessWidget {
  const _InviteRuleLine({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Container(
            width: 5,
            height: 5,
            decoration: const BoxDecoration(
              color: AppColors.secondaryStrong,
              shape: BoxShape.circle,
            ),
          ),
        ),
        SizedBox(width: 6.w),
        Expanded(
          child: Text(
            text,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.mutedText),
          ),
        ),
      ],
    );
  }
}

class _InviteSectionCard extends StatelessWidget {
  const _InviteSectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
