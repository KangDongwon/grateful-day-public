import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../l10n/l10n.dart';
import '../../models/user_profile.dart';
import '../../providers/app_providers.dart';
import '../../theme/app_theme.dart';
import '../auth/email_login_entry_screen.dart';

class AccountInfoScreen extends ConsumerWidget {
  const AccountInfoScreen({super.key, required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // profile.email 은 Firestore 저장 값이라 실제 로그인 이메일과 어긋날
    // 수 있음 → auth 의 email 을 직접 노출.
    final user = ref.watch(authStateProvider).asData?.value;
    final isGuest = user?.isAnonymous ?? false;
    final displayEmail = isGuest
        ? context.l10n.accountInfoGuestValue
        : _maskEmail(user?.email);
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(context.l10n.accountInfoTitle),
      ),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(20.w, 16, 20.w, 24),
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22.r),
                border: Border.all(color: AppColors.outline),
              ),
              child: Column(
                children: [
                  _InfoRow(
                    label: context.l10n.accountInfoEmailLabel,
                    value: displayEmail,
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 18.w),
                    child: Divider(height: 1, color: AppColors.outline),
                  ),
                  _InfoRow(
                    label: context.l10n.accountInfoLockedInviteesLabel,
                    value: '${profile.lockedInviteeCount}',
                  ),
                ],
              ),
            ),
            if (isGuest) ...[
              const SizedBox(height: 12),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 6.w),
                child: Text(
                  context.l10n.accountInfoGuestNotice,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.mutedText,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => EmailLoginEntryScreen(),
                      ),
                    );
                  },
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    foregroundColor: AppColors.primaryStrong,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        context.l10n.guestVerifyEmailButton,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.primaryStrong,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: AppColors.primaryStrong,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// local part 앞 2글자만 노출, 나머지는 원본 길이만큼 dot 으로 마스킹, 도메인
/// 그대로. 예: `dongwon@gmail.com` → `do•••••@gmail.com`.
/// - 이메일 없음/빈값 → `-`
/// - `@` 없거나 local 이 비면 원문 그대로 (마스킹 무의미)
/// - local 이 2글자 이하면 그대로 (앞 2글자로도 이미 다 노출)
String _maskEmail(String? email) {
  if (email == null || email.isEmpty) return '-';
  final atIndex = email.indexOf('@');
  if (atIndex <= 0) return email;
  final local = email.substring(0, atIndex);
  final domain = email.substring(atIndex);
  if (local.length <= 2) return email;
  final maskedCount = local.length - 2;
  return '${local.substring(0, 2)}${'•' * maskedCount}$domain';
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 16),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: AppColors.textPrimary),
            ),
          ),
          Text(
            value,
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(color: AppColors.mutedText),
          ),
        ],
      ),
    );
  }
}
