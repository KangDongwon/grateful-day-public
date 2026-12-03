import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../l10n/l10n.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_loading_overlay.dart';

class EmailLoginEntryScreen extends StatefulWidget {
  EmailLoginEntryScreen({
    super.key,
    AuthService? authService,
    this.initialEmail,
    this.isProcessingLink = false,
    this.processingMessage,
    this.initialStatusMessage,
  }) : authService = authService ?? FirebaseAuthService();

  final AuthService authService;
  final String? initialEmail;
  final bool isProcessingLink;
  final String? processingMessage;
  final String? initialStatusMessage;

  @override
  State<EmailLoginEntryScreen> createState() => _EmailLoginEntryScreenState();
}

class _EmailLoginEntryScreenState extends State<EmailLoginEntryScreen> {
  late final TextEditingController _emailController;
  late final FocusNode _emailFocusNode;
  bool _isSending = false;
  String? _statusMessage;
  bool _didSend = false;
  String? _statusBaselineEmail;

  bool get _canContinue =>
      !widget.isProcessingLink &&
      !_isSending &&
      !_didSend &&
      _isValidEmail(_emailController.text.trim());

  void _dismissLoadingDialog() {
    if (!mounted) return;
    Navigator.of(
      context,
      rootNavigator: true,
    ).popUntil((route) => route is! RawDialogRoute);
  }

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail)
      ..addListener(_handleChanged);
    _emailFocusNode = FocusNode();
    _statusMessage = widget.initialStatusMessage;
    if (!widget.isProcessingLink) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _emailFocusNode.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _emailController
      ..removeListener(_handleChanged)
      ..dispose();
    _emailFocusNode.dispose();
    super.dispose();
  }

  void _handleChanged() {
    if (widget.isProcessingLink) {
      return;
    }
    if (_statusMessage != null) {
      final currentEmail = _emailController.text.trim();
      if (currentEmail == (_statusBaselineEmail ?? '')) {
        return;
      }
      setState(() {
        _statusMessage = null;
        _didSend = false;
        _statusBaselineEmail = null;
      });
      return;
    }

    setState(() {});
  }

  bool _isValidEmail(String value) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value);
  }

  String _messageForSendFailure(Object error) {
    final l10n = context.l10n;
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return l10n.emailEntryInvalidEmailMessage;
        case 'too-many-requests':
          return l10n.emailEntryRetryLaterMessage;
        case 'network-request-failed':
          return l10n.emailEntryRetryLaterMessage;
      }
    }

    return l10n.emailEntryRetryLaterMessage;
  }

  Future<void> _sendEmailLink() async {
    if (!_canContinue) return;
    FocusScope.of(context).unfocus();
    final email = _emailController.text.trim();
    setState(() {
      _isSending = true;
      _statusMessage = null;
      _didSend = false;
    });
    unawaited(
      showAppLoadingDialog(
        context: context,
        title: context.l10n.emailLoginEntryTitle,
        message: context.l10n.emailEntrySendingMessage,
        showProgressLabel: false,
      ),
    );

    try {
      await widget.authService.sendEmailSignInLink(
        email: email,
        flow: EmailLinkFlow.signInExistingUser,
      );
      _dismissLoadingDialog();
      if (!mounted) return;
      setState(() {
        _statusMessage = context.l10n.emailEntrySentMessage(email);
        _didSend = true;
        _statusBaselineEmail = email;
      });
    } catch (error, stackTrace) {
      _dismissLoadingDialog();
      debugPrint(
        'EmailLoginEntryScreen: failed to send email sign-in link: $error',
      );
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      setState(() {
        _statusMessage = _messageForSendFailure(error);
        _didSend = false;
        _statusBaselineEmail = email;
      });
    } finally {
      _dismissLoadingDialog();
      _emailFocusNode.unfocus();
      FocusManager.instance.primaryFocus?.unfocus();
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.emailLoginEntryTitle)),
      bottomNavigationBar: widget.isProcessingLink
          ? null
          : SafeArea(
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
                    onPressed: _canContinue ? _sendEmailLink : null,
                    child: Text(l10n.emailLoginEntrySubmitButton),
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
                l10n.emailLoginEntryHeadline,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppColors.primaryStrong,
                  fontWeight: FontWeight.w700,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                l10n.emailLoginEntryDescription,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppColors.mutedText,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                child: Text(
                  l10n.emailEntryFieldLabel,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _emailController,
                focusNode: _emailFocusNode,
                enabled: !widget.isProcessingLink,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                autocorrect: false,
                enableSuggestions: false,
                onTapOutside: (_) => FocusScope.of(context).unfocus(),
                decoration: InputDecoration(
                  hintText: l10n.emailEntryFieldHint,
                  errorText:
                      _emailController.text.trim().isEmpty ||
                          _isValidEmail(_emailController.text.trim())
                      ? null
                      : l10n.emailEntryFieldError,
                ),
                onSubmitted: (_) => _sendEmailLink(),
              ),
              const SizedBox(height: 20),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                child: Text(
                  l10n.emailLoginEntryFieldHint,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryStrong,
                    height: 1.5,
                  ),
                ),
              ),
              if (widget.isProcessingLink) ...[
                const SizedBox(height: 24),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.w),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.4),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Text(
                          widget.processingMessage ??
                              l10n.emailLinkProcessingLoginMessage,
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(color: AppColors.mutedText),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (_statusMessage != null) ...[
                const SizedBox(height: 10),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.w),
                  child: Text(
                    _statusMessage!,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: _didSend
                          ? const Color(0xFF6B8A7A)
                          : const Color(0xFFD05C5C),
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
