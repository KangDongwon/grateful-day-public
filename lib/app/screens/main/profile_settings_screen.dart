import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../l10n/l10n.dart';
import '../../models/user_profile.dart';
import '../../providers/app_providers.dart';
import '../../services/account_management_service.dart';
import '../../services/legal_document_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/app_loading_overlay.dart';
import 'account_info_screen.dart';
import 'alerts_screen.dart';
import 'legal_document_screen.dart';

class ProfileSettingsScreen extends ConsumerWidget {
  const ProfileSettingsScreen({super.key, required this.profile});

  final UserProfile profile;

  Future<void> _deleteAccount(
    BuildContext context,
    WidgetRef ref, {
    required bool isAnonymous,
  }) async {
    final accountManagementService = ref.read(accountManagementServiceProvider);
    final hasVisibleEntries = await accountManagementService
        .hasVisiblePublicJournalEntries();
    if (hasVisibleEntries) {
      if (!context.mounted) {
        return;
      }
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
      if (continueDeletion != true || !context.mounted) {
        return;
      }
    }

    if (!context.mounted) {
      return;
    }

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

    if (confirmed != true || !context.mounted) {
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

      if (confirmedAnonymousWarning != true || !context.mounted) {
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
      if (!context.mounted) {
        return;
      }
      Navigator.of(context, rootNavigator: true).pop();
    } on AccountDeletionException catch (error) {
      if (!context.mounted) {
        return;
      }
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
      if (!context.mounted) {
        return;
      }
      Navigator.of(context, rootNavigator: true).pop();
      await showAppMessageDialog(
        context,
        message: context.l10n.deleteAccountFailedMessage,
        confirmLabel: context.l10n.confirmButton,
      );
    }
  }

  void _openLegalDocument(
    BuildContext context, {
    required LegalDocumentType type,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => LegalDocumentScreen(type: type)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(context.l10n.profileSettingsTitle),
      ),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(20.w, 16, 20.w, 120),
          children: [
            _SettingsSection(
              title: context.l10n.profileSettingsPreferencesTitle,
              children: [
                _SettingsTile(
                  icon: Icons.notifications_none_rounded,
                  label: context.l10n.profileNotificationSettingsButton,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const AlertsScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SettingsSection(
              title: context.l10n.profileSettingsInfoTitle,
              children: [
                _SettingsTile(
                  icon: Icons.description_outlined,
                  label: context.l10n.termsOfServiceButton,
                  onTap: () => _openLegalDocument(
                    context,
                    type: LegalDocumentType.termsOfService,
                  ),
                ),
                _SettingsDivider(),
                _SettingsTile(
                  icon: Icons.privacy_tip_outlined,
                  label: context.l10n.privacyPolicyButton,
                  onTap: () => _openLegalDocument(
                    context,
                    type: LegalDocumentType.privacyPolicy,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SettingsSection(
              title: context.l10n.profileSettingsAccountTitle,
              children: [
                if (profile.emailVerified) ...[
                  _SettingsTile(
                    icon: Icons.account_circle_outlined,
                    label: context.l10n.profileAccountInfoButton,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => AccountInfoScreen(profile: profile),
                        ),
                      );
                    },
                  ),
                  _SettingsDivider(),
                ],
                _SettingsTile(
                  icon: Icons.delete_outline_rounded,
                  label: context.l10n.deleteAccountButton,
                  foregroundColor: const Color(0xFFB85E3B),
                  onTap: () => _deleteAccount(
                    context,
                    ref,
                    isAnonymous: profile.isAnonymous,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _SettingsSection(
              title: context.l10n.profileSettingsAppTitle,
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 16),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        color: AppColors.textPrimary,
                        size: 22.sp,
                      ),
                      SizedBox(width: 14.w),
                      Expanded(
                        child: Text(
                          context.l10n.profileSettingsAppVersionLabel,
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(color: AppColors.textPrimary),
                        ),
                      ),
                      const _AppVersionLabel(),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AppVersionLabel extends ConsumerWidget {
  const _AppVersionLabel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final label = ref.watch(currentAppVersionLabelProvider).asData?.value;
    if (label == null) return const SizedBox.shrink();
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: EdgeInsetsGeometry.symmetric(horizontal: 10.w),
        child: Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(color: AppColors.mutedText),
        ),
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(left: 10.w, bottom: 10),
          child: Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(color: AppColors.mutedText),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22.r),
            border: Border.all(color: AppColors.outline),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.foregroundColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final color = foregroundColor ?? AppColors.textPrimary;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22.r),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 16),
          child: Row(
            children: [
              Icon(icon, color: color, size: 22.sp),
              SizedBox(width: 14.w),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(color: color),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.mutedText,
                size: 22.sp,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 18.w),
      child: Divider(height: 1, color: AppColors.outline),
    );
  }
}
