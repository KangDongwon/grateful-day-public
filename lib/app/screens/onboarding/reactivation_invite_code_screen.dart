import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../l10n/l10n.dart';
import '../../models/auth_flow_state.dart';
import '../../providers/app_providers.dart';
import '../../services/invite_code_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_loading_overlay.dart';

enum InviteRecoveryFlowMode { accountReactivation, invitePrivilegeRestore }

class ReactivationInviteCodeScreen extends ConsumerStatefulWidget {
  const ReactivationInviteCodeScreen({
    super.key,
    this.mode = InviteRecoveryFlowMode.accountReactivation,
  });

  final InviteRecoveryFlowMode mode;

  @override
  ConsumerState<ReactivationInviteCodeScreen> createState() =>
      _ReactivationInviteCodeScreenState();
}

class _ReactivationInviteCodeScreenState
    extends ConsumerState<ReactivationInviteCodeScreen> {
  late final TextEditingController _inviteCodeController;
  late final FocusNode _inviteCodeFocusNode;
  bool _isSubmitting = false;
  String? _errorMessage;

  bool get _canContinue =>
      !_isSubmitting && _inviteCodeController.text.trim().isNotEmpty;

  bool get _isAccountReactivation =>
      widget.mode == InviteRecoveryFlowMode.accountReactivation;

  String get _appBarTitle => _isAccountReactivation
      ? context.l10n.reactivationInviteAppBarTitle
      : context.l10n.inviteCodeRestoreLockedUsersAppBarTitle;

  String get _headline => _isAccountReactivation
      ? context.l10n.reactivationInviteTitle
      : context.l10n.inviteCodeRestoreLockedUsersTitle;

  String get _description => _isAccountReactivation
      ? context.l10n.reactivationInviteDescription
      : context.l10n.inviteCodeRestoreLockedUsersDescription;

  String get _submitButtonText => _isAccountReactivation
      ? context.l10n.blockedFlowButton
      : context.l10n.restoreButton;

  @override
  void initState() {
    super.initState();
    _inviteCodeController = TextEditingController();
    _inviteCodeFocusNode = FocusNode();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _inviteCodeFocusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _inviteCodeController.dispose();
    _inviteCodeFocusNode.dispose();
    super.dispose();
  }

  void _dismissLoadingDialog() {
    if (!mounted) return;
    Navigator.of(
      context,
      rootNavigator: true,
    ).popUntil((route) => route is! RawDialogRoute);
  }

  String _messageForError(Object error) {
    if (error is InviteCodeValidationException) {
      return switch (error.code) {
        'network' => context.l10n.inviteCodeErrorNetwork,
        'already_used_inviter' =>
          context.l10n.reactivationInviteCodeErrorAlreadyUsedInviter,
        'used' => context.l10n.inviteCodeErrorUsed,
        'expired' => context.l10n.inviteCodeErrorExpired,
        'not_found' => context.l10n.inviteCodeErrorInvalid,
        _ => context.l10n.inviteCodeErrorInvalid,
      };
    }

    // FirebaseFunctionsException 이 아닌 raw 네트워크 예외 (SocketException,
    // TimeoutException 등) 도 네트워크 오류로 표시.
    return context.l10n.inviteCodeErrorNetwork;
  }

  Future<void> _submit() async {
    if (!_canContinue) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    unawaited(
      showAppLoadingDialog(
        context: context,
        title: _appBarTitle,
        message: context.l10n.inviteCodeCheckingMessage,
        showProgressLabel: false,
      ),
    );

    try {
      switch (widget.mode) {
        case InviteRecoveryFlowMode.accountReactivation:
          await ref
              .read(inviteCodeServiceProvider)
              .reactivateCurrentUser(code: _inviteCodeController.text.trim());
          break;
        case InviteRecoveryFlowMode.invitePrivilegeRestore:
          await ref
              .read(inviteCodeServiceProvider)
              .restoreInvitePrivilege(code: _inviteCodeController.text.trim());
          break;
      }
      _dismissLoadingDialog();
      if (!mounted) return;
      if (widget.mode == InviteRecoveryFlowMode.accountReactivation) {
        // route builder 는 이 화면이 dispose 된 이후 호출되므로 그 안에서
        // ref.read 하면 StateError. push 전에 destination 을 미리 생성.
        final destination = ref
            .read(appFlowServiceProvider)
            .buildDestination(AuthFlowState.signedIn);
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute<void>(builder: (_) => destination),
          (route) => false,
        );
      } else {
        Navigator.of(context).pop(true);
      }
    } catch (error) {
      _dismissLoadingDialog();
      if (!mounted) return;
      setState(() {
        _errorMessage = _messageForError(error);
      });
      // 로딩 다이얼로그 닫히면서 이전 focus (TextField) 로 복원되어 키보드
      // 다시 올라오는 걸 방지.
      _inviteCodeFocusNode.unfocus();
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
      appBar: AppBar(centerTitle: true, title: Text(_appBarTitle)),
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
              onPressed: _canContinue ? _submit : null,
              child: Text(_submitButtonText),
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
                _headline,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppColors.primaryStrong,
                  fontWeight: FontWeight.w700,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _description,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppColors.mutedText,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 8.w),
                child: Text(
                  context.l10n.inviteCodeLabel,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _inviteCodeController,
                focusNode: _inviteCodeFocusNode,
                textInputAction: TextInputAction.done,
                textCapitalization: TextCapitalization.characters,
                onTapOutside: (_) => FocusScope.of(context).unfocus(),
                decoration: InputDecoration(
                  hintText: context.l10n.inviteCodeHint,
                  errorText: _errorMessage,
                  // 기본 errorMaxLines=1 → ...으로 짤림. 안내 문구가 여러 줄
                  // 필요할 수 있으니 최대 3줄까지 wrap.
                  errorMaxLines: 3,
                ),
                onChanged: (_) {
                  if (_errorMessage != null) {
                    setState(() => _errorMessage = null);
                  } else {
                    setState(() {});
                  }
                },
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 8.w),
                child: Text(
                  context.l10n.inviteCodeRestoreLockedUsersHint,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.mutedText,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
