import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../l10n/l10n.dart';
import '../../providers/app_providers.dart';
import '../../services/app_flow_service.dart';
import '../../services/invite_code_service.dart';
import '../../services/invite_request_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_loading_overlay.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/onboarding_progress_header.dart';
import 'profile_setup_screen.dart';

class InviteCodeScreen extends ConsumerStatefulWidget {
  const InviteCodeScreen({super.key, required this.appFlowService});

  final AppFlowService appFlowService;

  @override
  ConsumerState<InviteCodeScreen> createState() => _InviteCodeScreenState();
}

class _InviteCodeScreenState extends ConsumerState<InviteCodeScreen> {
  late final TextEditingController _inviteCodeController;
  bool _isSubmitting = false;
  String? _errorMessage;
  bool _isInfoExpanded = false;
  bool _isHowExpanded = false;
  bool _isRequestExpanded = false;

  bool get _canContinue =>
      !_isSubmitting && _inviteCodeController.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _inviteCodeController = TextEditingController();
  }

  @override
  void dispose() {
    _inviteCodeController.dispose();
    super.dispose();
  }

  Future<void> _goBack() async {
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _dismissLoadingDialog() {
    if (!mounted) return;
    Navigator.of(
      context,
      rootNavigator: true,
    ).popUntil((route) => route is! RawDialogRoute);
  }

  Future<void> _openInviteRequestSheet() async {
    FocusScope.of(context).unfocus();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      builder: (context) {
        return _InviteRequestSheet(
          inviteRequestService: ref.read(inviteRequestServiceProvider),
        );
      },
    );
    if (!mounted) return;
    FocusScope.of(context).unfocus();
  }

  String _messageForError(Object error) {
    if (error is InviteCodeValidationException) {
      return switch (error.code) {
        'network' => context.l10n.inviteCodeErrorNetwork,
        'used' => context.l10n.inviteCodeErrorUsed,
        'expired' => context.l10n.inviteCodeErrorExpired,
        'creator_email_unverified' => context.l10n.inviteCodeErrorUnavailable,
        'creator_inactive' => context.l10n.inviteCodeErrorUnavailable,
        'locked_invitees' => context.l10n.inviteCodeErrorUnavailable,
        'inactive' => context.l10n.inviteCodeErrorUnavailable,
        'not_found' => context.l10n.inviteCodeErrorInvalid,
        _ => context.l10n.inviteCodeErrorInvalid,
      };
    }

    // FirebaseFunctionsException 이 아닌 raw 네트워크 예외도 네트워크 오류로.
    return context.l10n.inviteCodeErrorNetwork;
  }

  Future<void> _continueToProfileSetup() async {
    if (!_canContinue) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    unawaited(
      showAppLoadingDialog(
        context: context,
        title: context.l10n.inviteEntryTitle,
        message: context.l10n.inviteCodeCheckingMessage,
        showProgressLabel: false,
      ),
    );

    try {
      final validatedCode = await ref
          .read(inviteCodeServiceProvider)
          .prepareSignupInviteCode(code: _inviteCodeController.text.trim());
      _dismissLoadingDialog();
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ProfileSetupScreen(
            signupService: ref.read(signupServiceProvider),
            appFlowService: widget.appFlowService,
            inviteCode: validatedCode,
          ),
        ),
      );
    } catch (error) {
      _dismissLoadingDialog();
      if (!mounted) return;
      setState(() {
        _errorMessage = _messageForError(error);
      });
    } finally {
      _dismissLoadingDialog();
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${context.l10n.onboardingInviteTitle} ${context.l10n.onboardingStepTwoOfThree}',
        ),
        leading: IconButton(
          onPressed: _goBack,
          icon: const Icon(Icons.arrow_back_ios_new),
        ),
        bottom: OnboardingProgressHeader(progress: 2 / 3),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20.w,
            12,
            20.w,
            24 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _canContinue ? _continueToProfileSetup : null,
              // onPressed: () {
              //   Navigator.of(context).push(
              //     MaterialPageRoute<void>(
              //       builder: (_) => ProfileSetupScreen(
              //         signupService: ref.read(signupServiceProvider),
              //         appFlowService: widget.appFlowService,
              //         inviteCode: 'adbd',
              //       ),
              //     ),
              //   );
              // },
              child: Text(context.l10n.inviteEntryContinueButton),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(
            20.w,
            8,
            20.w,
            24 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),
              Text(
                context.l10n.inviteEntryIntro,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppColors.primaryStrong,
                  fontWeight: FontWeight.w700,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                child: Text(
                  context.l10n.inviteCodeLabel,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _inviteCodeController,
                textInputAction: TextInputAction.done,
                textCapitalization: TextCapitalization.characters,
                onTapOutside: (_) => FocusScope.of(context).unfocus(),
                decoration: InputDecoration(
                  hintText: context.l10n.inviteCodeHint,
                  errorText: _errorMessage,
                ),
                onChanged: (_) {
                  if (_errorMessage != null) {
                    setState(() => _errorMessage = null);
                  } else {
                    setState(() {});
                  }
                },
                onSubmitted: (_) => _continueToProfileSetup(),
              ),
              const SizedBox(height: 48),
              _InviteInfoCard(
                title: context.l10n.inviteEntryInfoTitle,
                body: context.l10n.inviteEntryInfoBody,
                isExpanded: _isInfoExpanded,
                onToggle: () {
                  setState(() {
                    _isInfoExpanded = !_isInfoExpanded;
                  });
                },
              ),
              const SizedBox(height: 12),
              _InviteInfoCard(
                title: context.l10n.inviteEntryHowTitle,
                body: context.l10n.inviteEntryHowBody,
                isExpanded: _isHowExpanded,
                onToggle: () {
                  setState(() {
                    _isHowExpanded = !_isHowExpanded;
                  });
                },
              ),
              const SizedBox(height: 12),
              _InviteRequestCallout(
                isExpanded: _isRequestExpanded,
                onToggle: () {
                  setState(() {
                    _isRequestExpanded = !_isRequestExpanded;
                  });
                },
                onPressed: _openInviteRequestSheet,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InviteInfoCard extends StatelessWidget {
  const _InviteInfoCard({
    required this.title,
    required this.body,
    required this.isExpanded,
    required this.onToggle,
  });

  final String title;
  final String body;
  final bool isExpanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return _InviteExpandableCard(
      isExpanded: isExpanded,
      onToggle: onToggle,
      backgroundColor: AppColors.surfaceSoft,
      header: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w600,
          color: AppColors.mutedText,
        ),
      ),
      child: Text(
        body,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: AppColors.mutedText,
          height: 1.55,
        ),
      ),
    );
  }
}

class _InviteRequestCallout extends StatelessWidget {
  const _InviteRequestCallout({
    required this.isExpanded,
    required this.onToggle,
    required this.onPressed,
  });

  final bool isExpanded;
  final VoidCallback onToggle;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return _InviteExpandableCard(
      isExpanded: isExpanded,
      onToggle: onToggle,
      backgroundColor: AppColors.surface,
      header: Text(
        context.l10n.inviteEntryRequestTitle,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w600,
          color: AppColors.mutedText,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.inviteEntryRequestBody,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.mutedText,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton(
            onPressed: onPressed,
            child: Text(context.l10n.inviteEntryRequestButton),
          ),
        ],
      ),
    );
  }
}

class _InviteExpandableCard extends StatelessWidget {
  const _InviteExpandableCard({
    required this.isExpanded,
    required this.onToggle,
    required this.backgroundColor,
    required this.header,
    required this.child,
  });

  final bool isExpanded;
  final VoidCallback onToggle;
  final Color backgroundColor;
  final Widget header;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(8.r),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: header),
                  SizedBox(width: 12.w),
                  AnimatedRotation(
                    turns: isExpanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 20.sp,
                      color: AppColors.mutedText,
                    ),
                  ),
                ],
              ),
              AnimatedCrossFade(
                firstChild: const SizedBox.shrink(),
                secondChild: Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: child,
                ),
                crossFadeState: isExpanded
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
    );
  }
}

class _InviteRequestSheet extends StatefulWidget {
  const _InviteRequestSheet({required this.inviteRequestService});

  final InviteRequestService inviteRequestService;

  @override
  State<_InviteRequestSheet> createState() => _InviteRequestSheetState();
}

class _InviteRequestSheetState extends State<_InviteRequestSheet> {
  late final TextEditingController _emailController;
  late final TextEditingController _introductionController;
  late final TextEditingController _reasonController;
  bool _isSubmitting = false;
  String? _statusMessage;

  bool get _canSubmit =>
      !_isSubmitting &&
      _isValidEmail(_emailController.text.trim()) &&
      _introductionController.text.trim().isNotEmpty &&
      _reasonController.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController()..addListener(_handleChanged);
    _introductionController = TextEditingController()
      ..addListener(_handleChanged);
    _reasonController = TextEditingController()..addListener(_handleChanged);
  }

  @override
  void dispose() {
    _emailController
      ..removeListener(_handleChanged)
      ..dispose();
    _introductionController
      ..removeListener(_handleChanged)
      ..dispose();
    _reasonController
      ..removeListener(_handleChanged)
      ..dispose();
    super.dispose();
  }

  void _handleChanged() {
    if (!mounted) return;
    setState(() {
      _statusMessage = null;
    });
  }

  bool _isValidEmail(String value) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value);
  }

  Future<void> _submit() async {
    if (!_canSubmit) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _isSubmitting = true;
      _statusMessage = null;
    });

    try {
      await widget.inviteRequestService.createInviteRequest(
        email: _emailController.text.trim(),
        introduction: _introductionController.text.trim(),
        reason: _reasonController.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      showAppSnackBar(
        context,
        message: context.l10n.inviteRequestSuccessMessage,
        tone: AppSnackBarTone.success,
      );
    } on InviteRequestException catch (error) {
      if (!mounted) return;
      if (error.code == 'already_requested') {
        Navigator.of(context).pop();
        showAppSnackBar(
          context,
          message: context.l10n.inviteRequestAlreadySubmittedMessage,
          tone: AppSnackBarTone.info,
        );
      } else {
        setState(() {
          _statusMessage = context.l10n.inviteRequestFailureMessage;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _statusMessage = context.l10n.inviteRequestFailureMessage;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20.w, 20, 20.w, 24 + bottomInset),
        child: SingleChildScrollView(
          reverse: true,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 42.w,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.outline,
                    borderRadius: BorderRadius.circular(999.r),
                  ),
                ),
              ),
              SizedBox(height: 20),
              Text(
                context.l10n.inviteRequestTitle,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 8),
              Text(
                context.l10n.inviteRequestDescription,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.mutedText,
                  height: 1.55,
                ),
              ),
              SizedBox(height: 14),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                child: Text(
                  context.l10n.emailEntryFieldLabel,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              SizedBox(height: 3),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                enableSuggestions: false,
                onTapOutside: (_) => FocusScope.of(context).unfocus(),
                decoration: InputDecoration(
                  hintText: context.l10n.emailEntryFieldHint,
                  errorText:
                      _emailController.text.trim().isEmpty ||
                          _isValidEmail(_emailController.text.trim())
                      ? null
                      : context.l10n.emailEntryFieldError,
                ),
              ),
              SizedBox(height: 14),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                child: Text(
                  context.l10n.inviteRequestIntroductionLabel,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              SizedBox(height: 3),
              TextField(
                controller: _introductionController,
                textInputAction: TextInputAction.newline,
                minLines: 3,
                maxLines: 4,
                onTapOutside: (_) => FocusScope.of(context).unfocus(),
                decoration: InputDecoration(
                  hintText: context.l10n.inviteRequestIntroductionHint,
                ),
              ),
              SizedBox(height: 14),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                child: Text(
                  context.l10n.inviteRequestReasonLabel,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              SizedBox(height: 3),
              TextField(
                controller: _reasonController,
                textInputAction: TextInputAction.done,
                minLines: 3,
                maxLines: 4,
                onTapOutside: (_) => FocusScope.of(context).unfocus(),
                decoration: InputDecoration(
                  hintText: context.l10n.inviteRequestReasonHint,
                ),
                onSubmitted: (_) => _submit(),
              ),
              if (_statusMessage != null) ...[
                SizedBox(height: 12),
                Text(
                  _statusMessage!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.error,
                    height: 1.5,
                  ),
                ),
              ],
              SizedBox(height: 15),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _canSubmit ? _submit : null,
                  child: Text(context.l10n.inviteRequestSubmitButton),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
