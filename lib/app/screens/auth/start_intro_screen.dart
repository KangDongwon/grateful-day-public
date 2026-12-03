import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../l10n/l10n.dart';
import '../../providers/app_providers.dart';
import '../../services/app_flow_service.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/onboarding_progress_header.dart';
import '../onboarding/invite_code_screen.dart';

class StartIntroScreen extends ConsumerStatefulWidget {
  const StartIntroScreen({
    super.key,
    required this.authService,
    required this.appFlowService,
  });

  final AuthService authService;
  final AppFlowService appFlowService;

  @override
  ConsumerState<StartIntroScreen> createState() => _StartIntroScreenState();
}

class _StartIntroScreenState extends ConsumerState<StartIntroScreen>
    with SingleTickerProviderStateMixin {
  static const _sequenceDuration = Duration(seconds: 10);

  late final AnimationController _controller;
  _StartIntroStage _stage = _StartIntroStage.intro;
  Object? _error;
  bool _isNavigating = false;
  bool _isSignInComplete = false;
  bool _isSequenceComplete = false;

  int get _remainingSeconds {
    final remaining =
        ((_sequenceDuration.inMilliseconds * (1 - _controller.value)) / 1000)
            .ceil()
            .clamp(0, _sequenceDuration.inSeconds);
    return remaining == 0 ? 1 : remaining;
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _sequenceDuration);
    _controller.addStatusListener(_handleAnimationStatus);
    _controller.forward();
    unawaited(_startAnonymousSignIn());
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_handleAnimationStatus);
    _controller.dispose();
    super.dispose();
  }

  void _handleAnimationStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _isSequenceComplete) {
      return;
    }
    _isSequenceComplete = true;
    if (mounted && !_isSignInComplete && _error == null) {
      setState(() {
        _stage = _StartIntroStage.waitingForAuth;
      });
    }
    unawaited(_tryCompleteFlow());
  }

  Future<void> _startAnonymousSignIn() async {
    try {
      if (widget.authService.currentUser == null) {
        await widget.authService.signInAnonymously();
      }
      // anon sign-in 직후 runtime config 첫 emit 까지 같이 기다림 — main 진입
      // 직전에 force update 판정이 완료되도록.
      try {
        await ref.read(appRuntimeConfigProvider.future);
      } catch (_) {
        // fail-open — 첫 emit 못 받아도 flow 진행. 이후 emit 으로 자가 복구.
      }
      _isSignInComplete = true;
      await _tryCompleteFlow();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _stage = _StartIntroStage.error;
        _error = error;
      });
    }
  }

  Future<void> _tryCompleteFlow() async {
    if (!_isSignInComplete || !_isSequenceComplete || _isNavigating) return;
    _isNavigating = true;
    ref.read(authAutoNavigationHoldProvider.notifier).state = false;
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => InviteCodeScreen(appFlowService: widget.appFlowService),
      ),
    );
    if (mounted) {
      _isNavigating = false;
      ref.read(authAutoNavigationHoldProvider.notifier).state = true;
    }
  }

  Future<void> _retry() async {
    setState(() {
      _stage = _StartIntroStage.waitingForAuth;
      _error = null;
    });
    _isNavigating = false;
    _isSignInComplete = false;
    ref.read(authAutoNavigationHoldProvider.notifier).state = true;
    await _startAnonymousSignIn();
  }

  void _skipOneSecond() {
    if (_stage != _StartIntroStage.intro ||
        _error != null ||
        _isSequenceComplete) {
      return;
    }
    final remainingSeconds =
        _sequenceDuration.inSeconds * (1 - _controller.value);
    if (remainingSeconds < 2) {
      return;
    }
    final nextValue = _controller.value + (3 / _sequenceDuration.inSeconds);
    if (nextValue >= 1) {
      _controller.value = 1;
      return;
    }
    _controller.forward(from: nextValue);
  }

  void _finishIntroImmediately() {
    if (_stage != _StartIntroStage.intro ||
        _error != null ||
        _isSequenceComplete) {
      return;
    }
    _controller.value = 1;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${context.l10n.onboardingStartTitle} ${context.l10n.onboardingStepOneOfThree}',
        ),
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_ios_new),
        ),
        bottom: OnboardingProgressHeader(progress: 1 / 3),
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _skipOneSecond,
        onDoubleTap: _finishIntroImmediately,
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.surfaceSoft, AppColors.background],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(24.w, 28, 24.w, 32),
              child: SizedBox.expand(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 20),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: SingleChildScrollView(
                              physics: const NeverScrollableScrollPhysics(),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                child: _error == null
                                    ? _IntroCopyBlock(
                                        phase: _introPhase,
                                        lineOne:
                                            context.l10n.startIntroMessageOne,
                                        lineTwo:
                                            context.l10n.startIntroMessageTwo,
                                        lineThree:
                                            context.l10n.startIntroMessageThree,
                                      )
                                    : Text(
                                        context.l10n.startFailed,
                                        style: Theme.of(context)
                                            .textTheme
                                            .headlineSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                              height: 1.35,
                                            ),
                                      ),
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 32),
                          child: _error == null
                              ? Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _footerTitleText(context),
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.primaryStrong,
                                          ),
                                    ),
                                    const SizedBox(height: 14),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(
                                        999.r,
                                      ),
                                      child: LinearProgressIndicator(
                                        value: _progressValue,
                                        minHeight: 8,
                                        backgroundColor: AppColors.indicator,
                                        valueColor:
                                            const AlwaysStoppedAnimation<Color>(
                                              AppColors.primary,
                                            ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      _footerCaptionText(context),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: AppColors.mutedText,
                                          ),
                                    ),
                                  ],
                                )
                              : SizedBox(
                                  width: double.infinity,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      FilledButton(
                                        onPressed: _retry,
                                        child: Text(context.l10n.retryButton),
                                      ),
                                      const SizedBox(height: 10),
                                      OutlinedButton(
                                        onPressed: () =>
                                            Navigator.of(context).maybePop(),
                                        child: Text(
                                          context.l10n.startIntroBackButton,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum _StartIntroStage { intro, waitingForAuth, error }

extension on _StartIntroScreenState {
  double get _progressValue {
    return switch (_stage) {
      _StartIntroStage.intro => _controller.value.clamp(0, 1),
      _StartIntroStage.waitingForAuth => 1,
      _StartIntroStage.error => 0,
    };
  }

  _IntroPhase get _introPhase {
    if (_stage == _StartIntroStage.waitingForAuth) {
      return _IntroPhase.finalState;
    }
    if (_stage == _StartIntroStage.error) {
      return _IntroPhase.finalState;
    }
    final value = _controller.value;
    if (value < 0.3) {
      return _IntroPhase.first;
    }
    if (value < 0.6) {
      return _IntroPhase.second;
    }
    if (value < 0.8) {
      return _IntroPhase.third;
    }
    return _IntroPhase.finalState;
  }

  String _footerTitleText(BuildContext context) {
    return switch (_stage) {
      _StartIntroStage.intro => switch (_introPhase) {
        _IntroPhase.first => context.l10n.startIntroPhaseOneTitle,
        _IntroPhase.second => context.l10n.startIntroPhaseTwoTitle,
        _IntroPhase.third => context.l10n.startIntroPhaseThreeTitle,
        _IntroPhase.finalState => context.l10n.startIntroPhaseFourTitle,
      },
      _StartIntroStage.waitingForAuth => context.l10n.startIntroWaitingTitle,
      _StartIntroStage.error => context.l10n.startIntroErrorTitle,
    };
  }

  String _footerCaptionText(BuildContext context) {
    return switch (_stage) {
      _StartIntroStage.intro => context.l10n.startIntroProgressLabel(
        _remainingSeconds,
      ),
      _StartIntroStage.waitingForAuth => context.l10n.startIntroWaitingCaption,
      _StartIntroStage.error => context.l10n.startIntroErrorCaption,
    };
  }
}

enum _IntroPhase { first, second, third, finalState }

class _IntroCopyBlock extends StatelessWidget {
  const _IntroCopyBlock({
    required this.phase,
    required this.lineOne,
    required this.lineTwo,
    required this.lineThree,
  });

  final _IntroPhase phase;
  final String lineOne;
  final String lineTwo;
  final String lineThree;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 520),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (currentChild, previousChildren) =>
          currentChild ?? const SizedBox.shrink(),
      transitionBuilder: (child, animation) {
        final scale = Tween<double>(begin: 0.96, end: 1).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
        );
        final offset =
            Tween<Offset>(
              begin: const Offset(0, 0.04),
              end: Offset.zero,
            ).animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
            );
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: offset,
            child: ScaleTransition(
              scale: scale,
              alignment: Alignment.topLeft,
              child: child,
            ),
          ),
        );
      },
      child: _IntroCopyPhaseView(
        key: ValueKey<_IntroPhase>(phase),
        lineOne: lineOne,
        lineTwo: lineTwo,
        lineThree: lineThree,
        lineStyles: (
          _styleForLine(context, line: 1, phase: phase),
          _styleForLine(context, line: 2, phase: phase),
          _styleForLine(context, line: 3, phase: phase),
        ),
        phase: phase,
      ),
    );
  }

  TextStyle _styleForLine(
    BuildContext context, {
    required int line,
    required _IntroPhase phase,
  }) {
    final base = Theme.of(context).textTheme.bodyLarge?.copyWith(
      color: AppColors.textPrimary,
      height: 1.45,
      fontWeight: FontWeight.w600,
    );

    switch (phase) {
      case _IntroPhase.first:
        return base!.copyWith(fontSize: 30.sp, fontWeight: FontWeight.w800);
      case _IntroPhase.second:
        return line == 2
            ? base!.copyWith(fontSize: 28.sp, fontWeight: FontWeight.w800)
            : base!.copyWith(
                fontSize: 17.sp,
                fontWeight: FontWeight.w600,
                color: AppColors.mutedText,
              );
      case _IntroPhase.third:
        return line == 3
            ? base!.copyWith(fontSize: 28.sp, fontWeight: FontWeight.w800)
            : base!.copyWith(
                fontSize: 17.sp,
                fontWeight: FontWeight.w600,
                color: AppColors.mutedText,
              );
      case _IntroPhase.finalState:
        return base!.copyWith(fontSize: 22.sp, fontWeight: FontWeight.w700);
    }
  }
}

class _IntroCopyPhaseView extends StatelessWidget {
  const _IntroCopyPhaseView({
    super.key,
    required this.lineOne,
    required this.lineTwo,
    required this.lineThree,
    required this.lineStyles,
    required this.phase,
  });

  final String lineOne;
  final String lineTwo;
  final String lineThree;
  final (TextStyle, TextStyle, TextStyle) lineStyles;
  final _IntroPhase phase;

  @override
  Widget build(BuildContext context) {
    final (styleOne, styleTwo, styleThree) = lineStyles;
    return Column(
      key: key,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(lineOne, style: styleOne),
        if (phase != _IntroPhase.first) ...[
          const SizedBox(height: 12),
          Text(lineTwo, style: styleTwo),
        ],
        if (phase == _IntroPhase.third || phase == _IntroPhase.finalState) ...[
          const SizedBox(height: 12),
          Text(lineThree, style: styleThree),
        ],
      ],
    );
  }
}
