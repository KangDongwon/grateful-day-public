import 'dart:async';
import 'dart:math' as math;

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:native_glass_navbar/native_glass_navbar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/app_feature_flags.dart';
import '../../l10n/l10n.dart';
import '../../models/journal_entry.dart';
import '../../providers/app_providers.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_feedback.dart';
import 'expiring_entry_screen.dart';
import 'gratitude_sharing_screen.dart';
import 'invite_code_management_screen.dart';
import 'profile_screen.dart';
import 'write_notebook_screen.dart';
import 'write_screen.dart';

/// 마지막으로 보고 있던 하단 탭 인덱스. 콜드스타트 복원 + 로그아웃 시 클리어.
const String kLastVisitedTabIndexPrefKey = 'last_visited_tab_index';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell>
    with SingleTickerProviderStateMixin {
  static const double _navigationBarHeight = 80;

  late int _currentIndex;
  double _bodyOpacity = 1;
  bool _didCheckNotificationPermission = false;
  bool _iapButterflyDismissed = false;
  bool _isPromptActive = false;
  bool _hasOpenedWriteTabThisSession = false;
  bool _hasOpenedInviteTabThisSession = false;
  bool _hasDismissedPrimaryWritePromptThisSession = false;
  bool _shouldShowSharePromptThisSession = false;
  bool _hasOpenedHomeTabAfterFirstWriteThisSession = false;
  bool _hasDismissedPrimarySharePromptThisSession = false;
  bool? _hasCompletedFirstJournalLocally;
  String? _loadedFirstJournalTutorialUid;
  bool? _lastLoggedShouldShowWritePrompt;
  bool? _lastLoggedShouldShowSharePrompt;
  late final AnimationController _promptController;
  StreamSubscription<List<PurchaseDetails>>? _dewPurchaseSubscription;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _hasOpenedWriteTabThisSession = widget.initialIndex == 1;
    _hasOpenedInviteTabThisSession = widget.initialIndex == 2;
    _promptController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 7200),
    );
    _dewPurchaseSubscription = ref
        .read(dewIapServiceProvider)
        .purchaseStream
        .listen(
          _handleDewPurchaseUpdates,
          onError: (Object error) {
            debugPrint('AppShell: dew purchaseStream error=$error');
          },
        );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeRequestNotificationPermission();
    });
  }

  @override
  void dispose() {
    _dewPurchaseSubscription?.cancel();
    _promptController.dispose();
    super.dispose();
  }

  void _handleIapButterflyTap(JournalEntry entry) {
    setState(() => _iapButterflyDismissed = true);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ExpiringEntryScreen(entry: entry),
      ),
    );
  }

  void _setDewUiState(DewIapProgress progress, {String? message}) {
    if (!mounted) return;
    ref.read(dewIapUiStateProvider.notifier).state = DewIapUiState(
      progress: progress,
      message: message,
    );
  }

  Future<void> _handleDewPurchaseUpdates(List<PurchaseDetails> updates) async {
    for (final purchase in updates) {
      debugPrint(
        'AppShell: _handleDewPurchaseUpdates purchase=${purchase.productID} ${purchase.status} ${purchase.pendingCompletePurchase}',
      );
      switch (purchase.status) {
        case PurchaseStatus.pending:
          _setDewUiState(
            DewIapProgress.confirming,
            message: context.l10n.dewIapProgressConfirming,
          );
          break;
        case PurchaseStatus.canceled:
          _setDewUiState(DewIapProgress.idle);
          if (mounted) {
            showAppSnackBar(
              context,
              message: context.l10n.dewIapPurchaseCanceled,
              tone: AppSnackBarTone.info,
            );
          }
          if (purchase.pendingCompletePurchase) {
            await ref.read(dewIapServiceProvider).completePurchase(purchase);
          }
          break;
        case PurchaseStatus.error:
          final initialErrorCode = purchase.error?.code ?? 'unknown';
          final hasReceipt =
              purchase.verificationData.serverVerificationData.isNotEmpty;
          if (hasReceipt) {
            // 영수증 있음 → 서버 검증으로 위임. 성공/실패는 _applyDewPurchase 가 처리.
            await _applyDewPurchase(purchase);
          } else {
            // 검증 보낼 게 없음 → 즉시 실패 팝업 + 큐 제거.
            _setDewUiState(DewIapProgress.idle);
            if (mounted) {
              await showAppMessageDialog(
                context,
                title: context.l10n.dewIapPaymentFailedTitle,
                message: context.l10n.dewIapPaymentFailedMessage(
                  initialErrorCode,
                ),
                confirmLabel: context.l10n.confirmButton,
              );
            }
            if (purchase.pendingCompletePurchase) {
              await ref.read(dewIapServiceProvider).completePurchase(purchase);
            }
          }
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          await _applyDewPurchase(purchase);
          break;
      }
    }
  }

  Future<void> _applyDewPurchase(PurchaseDetails purchase) async {
    final service = ref.read(dewIapServiceProvider);
    // 3) 로딩 유지하면서 메시지만 변경
    _setDewUiState(
      DewIapProgress.verifying,
      message: purchase.status == PurchaseStatus.error
          ? context.l10n.dewIapProgressVerifying
          : context.l10n.dewIapProgressCharging,
    );
    try {
      final result = await service.applyPurchase(purchase: purchase);
      _setDewUiState(DewIapProgress.idle);
      if (mounted) {
        showAppSnackBar(
          context,
          message: context.l10n.dewIapChargeSuccess(
            result.dewAmount,
            result.balanceAfter,
          ),
          tone: AppSnackBarTone.success,
        );
      }
      // 3) 콜러블 성공 → 큐에서 제거
      if (purchase.pendingCompletePurchase) {
        await service.completePurchase(purchase);
      }
    } catch (error) {
      debugPrint('AppShell: applyDewPurchase failed error=$error');
      _setDewUiState(DewIapProgress.idle);
      var code = error is FirebaseFunctionsException
          ? error.code
          : error.runtimeType.toString();
      var terminal = false;
      if (error is FirebaseFunctionsException) {
        final details = error.details;
        if (details is Map) {
          if (details['code'] is String) {
            code = details['code'] as String;
          }
          if (details['terminal'] == true) {
            terminal = true;
          }
        }
      }
      if (mounted) {
        await showAppMessageDialog(
          context,
          title: purchase.status == PurchaseStatus.error
              ? context.l10n.dewIapVerificationFailedTitle
              : context.l10n.dewIapChargeFailedTitle,
          message: terminal
              ? context.l10n.dewIapInvalidPurchaseMessage(code)
              : context.l10n.dewIapChargeRetryMessage(code),
          confirmLabel: context.l10n.confirmButton,
        );
      }
      // terminal: 검증 결과 무효 → 영수증 정리. 그 외(검증 과정 실패)는 영수증 유지 → 재시도 가능.
      if (terminal && purchase.pendingCompletePurchase) {
        await ref.read(dewIapServiceProvider).completePurchase(purchase);
      }
    }
  }

  void _syncPromptAnimation(bool shouldShow) {
    if (shouldShow == _isPromptActive) {
      return;
    }
    _isPromptActive = shouldShow;
    if (shouldShow) {
      _promptController.repeat();
    } else {
      _promptController.stop();
      _promptController.value = 0;
    }
  }

  void _dismissPrimaryWritePrompt() {
    if (_hasDismissedPrimaryWritePromptThisSession) {
      return;
    }
    setState(() {
      _hasDismissedPrimaryWritePromptThisSession = true;
    });
  }

  void _dismissPrimarySharePrompt() {
    if (_hasDismissedPrimarySharePromptThisSession) {
      return;
    }
    setState(() {
      _hasDismissedPrimarySharePromptThisSession = true;
    });
  }

  void _handleTodayEntryChanged(bool didCompleteFirstJournal) {
    if (!didCompleteFirstJournal || !mounted) {
      return;
    }
    setState(() {
      _hasCompletedFirstJournalLocally = true;
      _shouldShowSharePromptThisSession = true;
      _hasOpenedHomeTabAfterFirstWriteThisSession = _currentIndex == 0;
      _hasDismissedPrimarySharePromptThisSession = false;
    });
  }

  Future<void> _handleDestinationSelected(int index) async {
    if (_shouldShowSharePromptThisSession) {
      if (index == 0) {
        _hasOpenedHomeTabAfterFirstWriteThisSession = true;
        _shouldShowSharePromptThisSession = false;
      } else if (!_hasDismissedPrimarySharePromptThisSession) {
        _hasDismissedPrimarySharePromptThisSession = true;
      }
    } else if (index == 1) {
      _hasOpenedWriteTabThisSession = true;
    } else if (index == 2) {
      _hasOpenedInviteTabThisSession = true;
    } else if (!_hasDismissedPrimaryWritePromptThisSession) {
      _hasDismissedPrimaryWritePromptThisSession = true;
    }

    if (_currentIndex == index) {
      if (mounted) {
        setState(() {});
      }
      return;
    }

    setState(() {
      _bodyOpacity = 0;
    });

    await Future<void>.delayed(const Duration(milliseconds: 50));
    if (!mounted) return;

    setState(() {
      _currentIndex = index;
      _bodyOpacity = 1;
    });
    // 콜드스타트 복원용 — fire-and-forget.
    unawaited(
      SharedPreferences.getInstance().then(
        (prefs) => prefs.setInt(kLastVisitedTabIndexPrefKey, index),
      ),
    );
  }

  Future<void> _maybeRequestNotificationPermission() async {
    debugPrint(
      'AppShell: _maybeRequestNotificationPermission start didCheck=$_didCheckNotificationPermission',
    );
    if (_didCheckNotificationPermission) {
      debugPrint(
        'AppShell: skip notification permission request because already checked',
      );
      return;
    }
    _didCheckNotificationPermission = true;

    try {
      final profile = await ref
          .read(userProfileServiceProvider)
          .getCurrentUserProfile();
      if (profile == null) {
        debugPrint(
          'AppShell: skip notification permission request because profile is null',
        );
        return;
      }

      final pushEnabled = await ref
          .read(userProfileServiceProvider)
          .getCurrentPushNotificationPreference();
      if (!pushEnabled) {
        debugPrint(
          'AppShell: skip notification permission request because pushEnabled is false',
        );
        return;
      }

      final reminderSettingsService = ref.read(reminderSettingsServiceProvider);
      final isSystemNotificationEnabled = await reminderSettingsService
          .isSystemNotificationEnabled();
      if (isSystemNotificationEnabled) {
        debugPrint(
          'AppShell: skip notification permission request because system permission is already enabled',
        );
        await reminderSettingsService.syncReminderSchedule();
        return;
      }

      debugPrint(
        'AppShell: requesting notification permission uid=${profile.uid} pushEnabled=$pushEnabled systemEnabled=$isSystemNotificationEnabled',
      );
      final isGranted = await reminderSettingsService
          .requestNotificationPermission();
      await ref
          .read(userProfileServiceProvider)
          .updateCurrentNotificationPreferences(
            pushNotificationsEnabled: isGranted,
          );
    } catch (error, stackTrace) {
      debugPrint('AppShell: notification permission request failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final currentUserProfileAsync = ref.watch(currentUserProfileProvider);
    final currentUserProfile = currentUserProfileAsync.asData?.value;

    if (!currentUserProfileAsync.isLoading &&
        !currentUserProfileAsync.hasError &&
        currentUserProfile != null &&
        _loadedFirstJournalTutorialUid != currentUserProfile.uid) {
      final uid = currentUserProfile.uid;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted || _loadedFirstJournalTutorialUid == uid) {
          return;
        }
        final hasCompleted = await ref
            .read(firstJournalTutorialServiceProvider)
            .hasCompletedFirstJournal();
        if (!mounted) {
          return;
        }
        setState(() {
          _loadedFirstJournalTutorialUid = uid;
          _hasCompletedFirstJournalLocally = hasCompleted;
        });
        debugPrint(
          'AppShell.firstJournalTutorial: loaded uid=$uid hasCompleted=$hasCompleted',
        );
      });
    }

    final shouldShowWritePrompt =
        _currentIndex != 1 &&
        !_hasOpenedWriteTabThisSession &&
        !_shouldShowSharePromptThisSession &&
        !currentUserProfileAsync.isLoading &&
        !currentUserProfileAsync.hasError &&
        currentUserProfile != null &&
        _hasCompletedFirstJournalLocally != true &&
        currentUserProfile.lastJournalWrittenAt == null;
    final shouldShowSharePrompt =
        _shouldShowSharePromptThisSession &&
        _currentIndex != 0 &&
        !_hasOpenedHomeTabAfterFirstWriteThisSession;
    final shouldShowInvitePrompt =
        !shouldShowSharePrompt &&
        !shouldShowWritePrompt &&
        _currentIndex != 2 &&
        !_hasOpenedInviteTabThisSession &&
        currentUserProfile != null &&
        (!currentUserProfile.emailVerified ||
            currentUserProfile.firstInviteCodeCreatedAt == null);

    if (_lastLoggedShouldShowWritePrompt != shouldShowWritePrompt) {
      _lastLoggedShouldShowWritePrompt = shouldShowWritePrompt;
      debugPrint(
        'AppShell.writePrompt: shouldShow=$shouldShowWritePrompt '
        'currentIndex=$_currentIndex '
        'hasOpenedWrite=$_hasOpenedWriteTabThisSession '
        'dismissedPrimary=$_hasDismissedPrimaryWritePromptThisSession '
        'sharePromptPending=$_shouldShowSharePromptThisSession '
        'profileLoading=${currentUserProfileAsync.isLoading} '
        'profileError=${currentUserProfileAsync.hasError} '
        'hasProfile=${currentUserProfile != null} '
        'isAnonymous=${currentUserProfile?.isAnonymous} '
        'firstJournalCompleted=$_hasCompletedFirstJournalLocally '
        'lastJournalWrittenAt=${currentUserProfile?.lastJournalWrittenAt}',
      );
    }

    if (_lastLoggedShouldShowSharePrompt != shouldShowSharePrompt) {
      _lastLoggedShouldShowSharePrompt = shouldShowSharePrompt;
      debugPrint(
        'AppShell.sharePrompt: shouldShow=$shouldShowSharePrompt '
        'currentIndex=$_currentIndex '
        'hasOpenedHomeAfterFirstWrite=$_hasOpenedHomeTabAfterFirstWriteThisSession '
        'dismissedPrimary=$_hasDismissedPrimarySharePromptThisSession '
        'sharePromptPending=$_shouldShowSharePromptThisSession',
      );
    }

    final promptKind = shouldShowSharePrompt
        ? _TutorialPromptKind.share
        : shouldShowWritePrompt
        ? _TutorialPromptKind.write
        : shouldShowInvitePrompt
        ? _TutorialPromptKind.invite
        : null;
    final promptStage = promptKind == _TutorialPromptKind.share
        ? (_hasDismissedPrimarySharePromptThisSession
              ? _TutorialPromptStage.secondary
              : _TutorialPromptStage.primary)
        : promptKind == _TutorialPromptKind.write
        ? (_hasDismissedPrimaryWritePromptThisSession
              ? _TutorialPromptStage.secondary
              : _TutorialPromptStage.primary)
        : promptKind == _TutorialPromptKind.invite
        ? _TutorialPromptStage.secondary
        : null;

    _syncPromptAnimation(promptKind != null);

    final expiringEntry = _iapButterflyDismissed
        ? null
        : ref.watch(expiringTodayEntryProvider).asData?.value;

    return Stack(
      children: [
        Scaffold(
          body: ColoredBox(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: AnimatedOpacity(
              opacity: _bodyOpacity,
              duration: const Duration(milliseconds: 100),
              curve: Curves.easeOut,
              child: IndexedStack(
                index: _currentIndex,
                children: [
                  GratitudeSharingScreen(isActive: _currentIndex == 0),
                  // 본인 작성 누적 개수가 임계값 이상이면 노트 뷰, 미만이면
                  // 기존 컴포저. drift watch 라 새 entry 작성 시 자동 갱신.
                  (ref.watch(selfEntryCountProvider).asData?.value ?? 0) >=
                          AppFeatureFlags.writeNotebookMinEntries
                      ? const WriteNotebookScreen()
                      : WriteScreen(
                          onTodayEntryChanged: _handleTodayEntryChanged,
                        ),
                  const InviteCodeManagementScreen(),
                  ProfileScreen(isActive: _currentIndex == 3),
                ],
              ),
            ),
          ),
          bottomNavigationBar: NativeGlassNavBar(
            currentIndex: _currentIndex,
            onTap: _handleDestinationSelected,
            tintColor: AppColors.primaryStrong,
            tabs: [
              NativeGlassNavBarItem(
                label: context.l10n.tabHome,
                symbol: 'person.3.fill',
              ),
              NativeGlassNavBarItem(
                label: context.l10n.tabWrite,
                symbol: 'square.and.pencil',
              ),
              NativeGlassNavBarItem(
                label: context.l10n.tabInvite,
                symbol: 'person.badge.plus',
              ),
              NativeGlassNavBarItem(
                label: context.l10n.tabProfile,
                symbol: 'person.fill',
              ),
            ],
            fallback: ColoredBox(
              color: Theme.of(context).scaffoldBackgroundColor,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Divider(height: 1),
                  NavigationBar(
                    height: _navigationBarHeight,
                    selectedIndex: _currentIndex,
                    onDestinationSelected: _handleDestinationSelected,
                    destinations: [
                      NavigationDestination(
                        icon: Icon(Icons.groups_2_outlined, size: 24.sp),
                        selectedIcon: Icon(Icons.groups_2, size: 24.sp),
                        label: context.l10n.tabHome,
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.edit_outlined, size: 24.sp),
                        selectedIcon: Icon(Icons.edit, size: 24.sp),
                        label: context.l10n.tabWrite,
                      ),
                      NavigationDestination(
                        icon: Icon(
                          Icons.person_add_alt_1_outlined,
                          size: 24.sp,
                        ),
                        selectedIcon: Icon(Icons.person_add_alt_1, size: 24.sp),
                        label: context.l10n.tabInvite,
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.person_outline, size: 24.sp),
                        selectedIcon: Icon(Icons.person, size: 24.sp),
                        label: context.l10n.tabProfile,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        if (promptKind != null || _promptController.isAnimating)
          Positioned.fill(
            child: Stack(
              children: [
                if (promptStage == _TutorialPromptStage.primary)
                  Positioned(
                    left: 0,
                    top: 0,
                    right: 0,
                    bottom: _navigationBarHeight + bottomPadding,
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onTap: promptKind == _TutorialPromptKind.share
                          ? _dismissPrimarySharePrompt
                          : _dismissPrimaryWritePrompt,
                      child: ColoredBox(
                        color: Colors.black.withValues(alpha: 0.1),
                      ),
                    ),
                  ),
                _TutorialPromptButterflyOverlay(
                  progress: _promptController,
                  navigationBarHeight: _navigationBarHeight,
                  stage: promptStage ?? _TutorialPromptStage.secondary,
                  kind: promptKind ?? _TutorialPromptKind.write,
                ),
              ],
            ),
          ),
        if (expiringEntry != null && _currentIndex != 0)
          Positioned(
            left: 16.w,
            top: MediaQuery.of(context).padding.top + 10,
            child: _IapExpiringButterflyButton(
              onTap: () => _handleIapButterflyTap(expiringEntry),
            ),
          ),
      ],
    );
  }
}

enum _TutorialPromptStage { primary, secondary }

enum _TutorialPromptKind { write, share, invite }

class _IapExpiringButterflyButton extends StatefulWidget {
  const _IapExpiringButterflyButton({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_IapExpiringButterflyButton> createState() =>
      _IapExpiringButterflyButtonState();
}

class _IapExpiringButterflyButtonState
    extends State<_IapExpiringButterflyButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final wingScale =
            0.82 + (math.sin(_controller.value * math.pi * 2).abs() * 0.24);
        return GestureDetector(
          onTap: widget.onTap,
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: CustomPaint(
              size: Size(28.w, 28.w),
              painter: _ButterflyPainter(wingScale: wingScale),
            ),
          ),
        );
      },
    );
  }
}

class _TutorialPromptButterflyOverlay extends StatelessWidget {
  const _TutorialPromptButterflyOverlay({
    required this.progress,
    required this.navigationBarHeight,
    required this.stage,
    required this.kind,
  });

  final Animation<double> progress;
  final double navigationBarHeight;
  final _TutorialPromptStage stage;
  final _TutorialPromptKind kind;

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final textTheme = Theme.of(context).textTheme;

    return AnimatedBuilder(
      animation: progress,
      builder: (context, child) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final phase = progress.value;
            final isPrimary = stage == _TutorialPromptStage.primary;
            final bubbleFadeInProgress = Curves.easeOut.transform(
              _phaseProgress(phase, start: 0.0, end: 0.08),
            );
            final bubbleFadeOutProgress = _phaseProgress(
              phase,
              start: 0.68,
              end: 0.82,
            );
            final flightProgress = Curves.easeInOut.transform(
              _phaseProgress(phase, start: 0.18, end: 0.68),
            );
            final perchProgress = _phaseProgress(phase, start: 0.68, end: 0.86);
            final fadeOutProgress = _phaseProgress(
              phase,
              start: 0.86,
              end: 0.96,
            );

            final bubbleHorizontalPadding = 20.w;
            final bubbleWidth =
                constraints.maxWidth - (bubbleHorizontalPadding * 2);
            final bubbleHeight = 76.0;
            final bubbleLeft = bubbleHorizontalPadding;
            final bubbleTop = topPadding + 96;
            final bubbleOpacity = phase < 0.08
                ? bubbleFadeInProgress
                : phase < 0.68
                ? 1.0
                : 1 - bubbleFadeOutProgress;

            final start = Offset(
              bubbleLeft +
                  (bubbleWidth *
                      (kind == _TutorialPromptKind.share
                          ? 0.32
                          : kind == _TutorialPromptKind.invite
                          ? 0.5
                          : 0.68)),
              bubbleTop + bubbleHeight - 18,
            );
            final end = Offset(
              constraints.maxWidth *
                  (kind == _TutorialPromptKind.share
                      ? 0.125
                      : kind == _TutorialPromptKind.invite
                      ? 0.625
                      : 0.375),
              constraints.maxHeight -
                  bottomPadding -
                  (navigationBarHeight * 0.58),
            );
            final controlOne = Offset(
              constraints.maxWidth * 0.76,
              bubbleTop + 98,
            );
            final controlTwo = Offset(
              constraints.maxWidth * 0.46,
              constraints.maxHeight - navigationBarHeight - 92,
            );

            final position = isPrimary
                ? Offset(
                    _cubicBezier(
                      start.dx,
                      controlOne.dx,
                      controlTwo.dx,
                      end.dx,
                      flightProgress,
                    ),
                    _cubicBezier(
                      start.dy,
                      controlOne.dy,
                      controlTwo.dy,
                      end.dy,
                      flightProgress,
                    ),
                  )
                : Offset(end.dx, end.dy - 26);

            final bob = isPrimary
                ? math.sin((flightProgress + perchProgress) * math.pi * 5) * 2.4
                : math.sin(phase * math.pi * 2) * 1.2;
            final rotation = isPrimary
                ? (-0.32 + (flightProgress * 0.56)) +
                      (math.sin(flightProgress * math.pi * 4) * 0.08)
                : 0.0;
            final wingPhase = math.sin(phase * math.pi * 12);
            final wingScale = isPrimary
                ? 0.9 + (wingPhase.abs() * 0.16)
                : 0.96 + (wingPhase.abs() * 0.1);
            final opacity = isPrimary
                ? phase < 0.18
                      ? Curves.easeOut.transform(
                          _phaseProgress(phase, start: 0.08, end: 0.18),
                        )
                      : phase > 0.84
                      ? 1 - fadeOutProgress
                      : 1.0
                : 1.0;
            final scale = isPrimary
                ? perchProgress > 0
                      ? 1.0 - (perchProgress * 0.08)
                      : 1.0
                : 0.92;
            final bubbleScale = 0.98 + (bubbleFadeInProgress * 0.02);
            final trailOpacity = isPrimary
                ? (opacity.clamp(0, 1) * (1 - perchProgress)).clamp(0, 1)
                : 0.0;

            return Stack(
              children: [
                if (isPrimary)
                  Positioned(
                    left: bubbleLeft,
                    top: bubbleTop,
                    child: Opacity(
                      opacity: bubbleOpacity.clamp(0, 1),
                      child: Transform.scale(
                        scale: bubbleScale,
                        alignment: Alignment.topCenter,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: const Color.fromARGB(219, 242, 244, 238),
                            borderRadius: BorderRadius.circular(22.r),
                            border: Border.all(
                              color: AppColors.outline.withValues(alpha: 0.35),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0x14000000),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: SizedBox(
                            width: bubbleWidth,
                            height: bubbleHeight,
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: 20.w),
                              child: Center(
                                child: Text(
                                  kind == _TutorialPromptKind.share
                                      ? context.l10n.homeShareGuideMessage
                                      : kind == _TutorialPromptKind.invite
                                      ? context.l10n.tabInvite
                                      : context.l10n.homeWriteGuideMessage,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.titleMedium?.copyWith(
                                    color: AppColors.primaryStrong,
                                    fontWeight: FontWeight.w700,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                if (trailOpacity > 0.02)
                  ...List.generate(3, (index) {
                    final offsetProgress = (index + 1) * 0.045;
                    final trailT = math.max(
                      0.0,
                      flightProgress - offsetProgress,
                    );
                    final trailPosition = Offset(
                      _cubicBezier(
                        start.dx,
                        controlOne.dx,
                        controlTwo.dx,
                        end.dx,
                        trailT,
                      ),
                      _cubicBezier(
                        start.dy,
                        controlOne.dy,
                        controlTwo.dy,
                        end.dy,
                        trailT,
                      ),
                    );
                    final trailScale = 1 - (index * 0.18);
                    final trailSize = (10 - (index * 2)).w;
                    final trailAlpha =
                        (0.22 - (index * 0.05)) * trailOpacity.clamp(0, 1);

                    return Positioned(
                      left: trailPosition.dx - (trailSize / 2),
                      top: trailPosition.dy - (trailSize / 2) + (bob * 0.35),
                      child: IgnorePointer(
                        child: Opacity(
                          opacity: trailAlpha.clamp(0, 1),
                          child: Transform.scale(
                            scale: trailScale,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.primaryStrong.withValues(
                                  alpha: 0.42,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primaryStrong.withValues(
                                      alpha: 0.22,
                                    ),
                                    blurRadius: 12,
                                    spreadRadius: 1.5,
                                  ),
                                  BoxShadow(
                                    color: Colors.white.withValues(alpha: 0.12),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                              child: SizedBox.square(dimension: trailSize),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                Positioned(
                  left: position.dx - 14,
                  top: position.dy - 14 + bob,
                  child: Opacity(
                    opacity: opacity.clamp(0, 1),
                    child: Transform.rotate(
                      angle: rotation,
                      child: Transform.scale(
                        scale: scale,
                        child: CustomPaint(
                          size: Size(28.w, 28.w),
                          painter: _ButterflyPainter(wingScale: wingScale),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  static double _phaseProgress(
    double value, {
    required double start,
    required double end,
  }) {
    if (value <= start) return 0;
    if (value >= end) return 1;
    return (value - start) / (end - start);
  }

  static double _cubicBezier(
    double p0,
    double p1,
    double p2,
    double p3,
    double t,
  ) {
    final mt = 1 - t;
    return (mt * mt * mt * p0) +
        (3 * mt * mt * t * p1) +
        (3 * mt * t * t * p2) +
        (t * t * t * p3);
  }
}

class _ButterflyPainter extends CustomPainter {
  const _ButterflyPainter({required this.wingScale});

  final double wingScale;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final leftWingPaint = Paint()..color = const Color(0xFFB2D0A8);
    final rightWingPaint = Paint()..color = const Color(0xFFD6E8C8);
    final bodyPaint = Paint()..color = const Color(0xFF5D7A62);
    final antennaPaint = Paint()
      ..color = const Color(0xFF5D7A62)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    canvas.save();
    canvas.translate(center.dx - 3.2, center.dy - 1.2);
    canvas.scale(wingScale, 1.0);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-5.5, -2.5), width: 12, height: 11),
      leftWingPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-4.2, 6), width: 10, height: 9),
      leftWingPaint..color = const Color(0xFFA3C497),
    );
    canvas.restore();

    canvas.save();
    canvas.translate(center.dx + 3.2, center.dy - 1.2);
    canvas.scale(wingScale, 1.0);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(5.5, -2.5), width: 12, height: 11),
      rightWingPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(4.2, 6), width: 10, height: 9),
      rightWingPaint..color = const Color(0xFFC7DDB8),
    );
    canvas.restore();

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: 3.2, height: 14),
        const Radius.circular(999),
      ),
      bodyPaint,
    );
    canvas.drawLine(
      Offset(center.dx - 0.8, center.dy - 6),
      Offset(center.dx - 4.5, center.dy - 10),
      antennaPaint,
    );
    canvas.drawLine(
      Offset(center.dx + 0.8, center.dy - 6),
      Offset(center.dx + 4.5, center.dy - 10),
      antennaPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ButterflyPainter oldDelegate) {
    return oldDelegate.wingScale != wingScale;
  }
}
