import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/l10n.dart';
import '../providers/app_providers.dart';
import '../theme/app_theme.dart';
import '../widgets/app_feedback.dart';
import 'auth/email_login_entry_screen.dart';
import 'auth/start_intro_screen.dart';
import '../services/auth_service.dart';
import '../services/app_flow_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.authService,
    required this.appFlowService,
  });

  final AuthService authService;
  final AppFlowService appFlowService;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isStarting = false;

  Future<void> _startAnonymousSignIn() async {
    if (_isStarting) return;
    FocusScope.of(context).unfocus();
    setState(() => _isStarting = true);
    final container = ProviderScope.containerOf(context, listen: false);

    try {
      container.read(authAutoNavigationHoldProvider.notifier).state = true;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => StartIntroScreen(
            authService: widget.authService,
            appFlowService: widget.appFlowService,
          ),
        ),
      );
    } catch (error, stackTrace) {
      debugPrint('LoginScreen: anonymous sign-in failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      showAppSnackBar(
        context,
        message: context.l10n.startFailed,
        tone: AppSnackBarTone.error,
      );
    } finally {
      container.read(authAutoNavigationHoldProvider.notifier).state = false;
      if (mounted) {
        setState(() => _isStarting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 40.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 180),
              Text(
                context.l10n.loginSubtitle,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontSize: 28.sp,
                  color: AppColors.primaryStrong,
                  height: 1.35,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                context.l10n.loginSubheadline,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: 16.sp,
                  color: AppColors.mutedText,
                  height: 1.5,
                  letterSpacing: -0.1,
                ),
              ),
              Spacer(),
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18.r),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryStrong.withValues(alpha: 0.22),
                      blurRadius: 22,
                      offset: const Offset(0, 10),
                    ),
                    BoxShadow(
                      color: Colors.white.withValues(alpha: 0.45),
                      blurRadius: 0,
                      spreadRadius: -2,
                      offset: const Offset(0, -1),
                    ),
                  ],
                ),
                child: FilledButton(
                  onPressed: _isStarting ? null : _startAnonymousSignIn,
                  style: ButtonStyle(
                    elevation: WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.disabled)) return 0;
                      if (states.contains(WidgetState.pressed)) return 2;
                      return 8;
                    }),
                    shadowColor: WidgetStatePropertyAll(
                      AppColors.primaryStrong.withValues(alpha: 0.28),
                    ),
                    surfaceTintColor: const WidgetStatePropertyAll(
                      Colors.transparent,
                    ),
                    side: const WidgetStatePropertyAll(
                      BorderSide(color: AppColors.secondaryStrong, width: 1),
                    ),
                    padding: const WidgetStatePropertyAll(
                      EdgeInsets.symmetric(vertical: 16),
                    ),
                    shape: WidgetStatePropertyAll(
                      RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18.r),
                      ),
                    ),
                  ),
                  child: Text(context.l10n.startButton),
                ),
              ),
              const SizedBox(height: 20),
              TextButton(
                onPressed: _isStarting
                    ? null
                    : () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => EmailLoginEntryScreen(
                              authService: widget.authService,
                            ),
                          ),
                        );
                      },
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Container(
                  padding: const EdgeInsets.only(bottom: 1),
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: AppColors.primaryStrong,
                        width: 1.1,
                      ),
                    ),
                  ),
                  child: Text(
                    context.l10n.loginWithVerifiedEmailButton,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.primaryStrong,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 72.h.clamp(56.0, 90.0)),
            ],
          ),
        ),
      ),
    );
  }
}
