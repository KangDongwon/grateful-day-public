import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../l10n/l10n.dart';
import '../../providers/app_providers.dart';
import '../../services/account_management_service.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/app_loading_overlay.dart';

class AccountRecoveryScreen extends ConsumerWidget {
  const AccountRecoveryScreen({super.key});

  Future<void> _restoreAccount(BuildContext context, WidgetRef ref) async {
    showAppLoadingDialog(
      context: context,
      title: context.l10n.accountRecoveryLoadingTitle,
      message: context.l10n.accountRecoveryLoadingMessage,
      showProgressLabel: false,
    );

    try {
      debugPrint('AccountRecoveryScreen: restore requested');
      await ref
          .read(accountManagementServiceProvider)
          .restoreCurrentDeletedAccount();
      debugPrint('AccountRecoveryScreen: restore succeeded');
      if (!context.mounted) {
        return;
      }
      Navigator.of(context, rootNavigator: true).pop();
      showAppSnackBar(
        context,
        message: context.l10n.accountRecoverySuccessMessage,
        tone: AppSnackBarTone.success,
      );
    } on AccountDeletionException catch (error, stackTrace) {
      debugPrint(
        'AccountRecoveryScreen: restore failed with AccountDeletionException code=${error.code}',
      );
      debugPrintStack(stackTrace: stackTrace);
      if (!context.mounted) {
        return;
      }
      Navigator.of(context, rootNavigator: true).pop();
      showAppSnackBar(
        context,
        message: context.l10n.accountRecoveryFailedMessage,
        tone: AppSnackBarTone.error,
      );
    } catch (error, stackTrace) {
      debugPrint(
        'AccountRecoveryScreen: restore failed with unexpected error=$error',
      );
      debugPrintStack(stackTrace: stackTrace);
      if (!context.mounted) {
        return;
      }
      Navigator.of(context, rootNavigator: true).pop();
      showAppSnackBar(
        context,
        message: context.l10n.accountRecoveryFailedMessage,
        tone: AppSnackBarTone.error,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20.w, 24, 20.w, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 60),
              Container(
                width: 84.w,
                height: 84.w,
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F1E8),
                  borderRadius: BorderRadius.circular(28.r),
                ),
                child: Icon(
                  Icons.restore_rounded,
                  size: 38.sp,
                  color: const Color(0xFF6B8A7A),
                ),
              ),
              const SizedBox(height: 28),
              Text(
                context.l10n.accountRecoveryTitle,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                context.l10n.accountRecoveryDescription,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: const Color(0xFF707789),
                  height: 1.6,
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => _restoreAccount(context, ref),
                  child: Text(context.l10n.accountRecoveryButton),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
