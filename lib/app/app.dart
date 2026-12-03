import 'dart:async';

import 'package:country_picker/country_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gratefulday/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/l10n.dart';

import 'models/app_runtime_config.dart';
import 'models/auth_flow_state.dart';
import 'models/user_profile.dart';
import 'providers/app_providers.dart';
import 'screens/auth/email_entry_screen.dart';
import 'screens/auth/email_login_entry_screen.dart';
import 'screens/force_update_screen.dart';
import 'screens/main/app_shell.dart';
import 'screens/splash_screen.dart';
import 'services/app_flow_service.dart';
import 'services/app_link_service.dart';
import 'services/auth_service.dart';
import 'services/fcm_service.dart';
import 'services/image_upload_service.dart';
import 'services/invite_code_service.dart';
import 'services/journal_service.dart';
import 'services/reminder_settings_service.dart';
import 'services/signup_service.dart';
import 'services/user_profile_service.dart';
import 'services/user_session_service.dart';
import 'theme/app_theme.dart';
import 'widgets/app_feedback.dart';
import 'widgets/dew_iap_progress_overlay.dart';

class MyApp extends StatelessWidget {
  static const Size designSize = Size(393, 852);

  const MyApp({
    super.key,
    this.locale,
    this.initialAuthFlowState,
    this.platform,
    this.authService,
    this.imageUploadService,
    this.inviteCodeService,
    this.signupService,
    this.userProfileService,
    this.journalService,
    this.userSessionService,
    this.appFlowService,
    this.appLinkService,
    this.fcmService,
    this.reminderSettingsService,
  });

  final Locale? locale;
  final AuthFlowState? initialAuthFlowState;
  final TargetPlatform? platform;
  final AuthService? authService;
  final ImageUploadService? imageUploadService;
  final InviteCodeService? inviteCodeService;
  final SignupService? signupService;
  final UserProfileService? userProfileService;
  final JournalService? journalService;
  final UserSessionService? userSessionService;
  final AppFlowService? appFlowService;
  final AppLinkService? appLinkService;
  final FcmService? fcmService;
  final ReminderSettingsService? reminderSettingsService;

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [
        if (authService != null)
          authServiceProvider.overrideWithValue(authService!),
        if (imageUploadService != null)
          imageUploadServiceProvider.overrideWithValue(imageUploadService!),
        if (inviteCodeService != null)
          inviteCodeServiceProvider.overrideWithValue(inviteCodeService!),
        if (signupService != null)
          signupServiceProvider.overrideWithValue(signupService!),
        if (userProfileService != null)
          userProfileServiceProvider.overrideWithValue(userProfileService!),
        if (journalService != null)
          journalServiceProvider.overrideWithValue(journalService!),
        if (userSessionService != null)
          userSessionServiceProvider.overrideWithValue(userSessionService!),
        if (appFlowService != null)
          appFlowServiceProvider.overrideWithValue(appFlowService!),
        if (appLinkService != null)
          appLinkServiceProvider.overrideWithValue(appLinkService!),
        if (fcmService != null)
          fcmServiceProvider.overrideWithValue(fcmService!),
        if (reminderSettingsService != null)
          reminderSettingsServiceProvider.overrideWithValue(
            reminderSettingsService!,
          ),
      ],
      child: _AppRoot(
        locale: locale,
        initialAuthFlowState: initialAuthFlowState,
        platform: platform,
      ),
    );
  }
}

class _AppRoot extends ConsumerStatefulWidget {
  const _AppRoot({
    required this.locale,
    required this.initialAuthFlowState,
    required this.platform,
  });

  final Locale? locale;
  final AuthFlowState? initialAuthFlowState;
  final TargetPlatform? platform;

  @override
  ConsumerState<_AppRoot> createState() => _AppRootState();
}

class _AppRootState extends ConsumerState<_AppRoot> {
  static const Duration _appCheckRetryCooldown = Duration(seconds: 5);

  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  ProviderSubscription<AsyncValue<User?>>? _authStateSubscription;
  ProviderSubscription<AsyncValue<UserProfile?>>? _userProfileSubscription;
  ProviderSubscription<AsyncValue<AppRuntimeConfig?>>?
  _runtimeConfigSubscription;
  StreamSubscription<Uri>? _appLinkSubscription;
  FcmService? _fcmService;
  late final Future<void> _minimumSplashDuration;
  AuthFlowState? _currentFlowState;
  int _currentTabIndex = 0;
  double _rootOpacity = 1;
  bool _didReceiveInitialAuthState = false;
  bool _didReceiveInitialUserProfile = false;
  bool _didResolveInitialNavigation = false;
  bool _isResolvingInitialNavigation = false;
  bool? _lastObservedUserProfileExists;
  UserStatus? _lastObservedUserStatus;
  bool _didProcessInitialLink = false;
  bool _didStartFcmService = false;
  _AppCheckStartupStatus _appCheckStartupStatus =
      _AppCheckStartupStatus.pending;
  bool _isRetryingAppCheck = false;
  Object? _initialNavigationError;
  bool _isRetryingInitialNavigation = false;
  bool _isShowingEmailLinkProcessingRoute = false;

  Future<void> _syncCurrentUserAuthFieldsWithRetry() async {
    final userProfileService = ref.read(userProfileServiceProvider);
    try {
      await userProfileService.syncCurrentUserAuthFields();
    } catch (error) {
      debugPrint('MyApp: syncCurrentUserAuthFields failed, retrying: $error');
      await userProfileService.syncCurrentUserAuthFields();
    }
  }

  void _popToRootRoute() {
    final navigator = _navigatorKey.currentState;
    if (navigator == null) return;
    navigator.popUntil((route) => route.isFirst);
  }

  Future<void> _showEmailLinkProcessingRoute({
    required EmailLinkFlow? flow,
    required String? email,
  }) async {
    if (_isShowingEmailLinkProcessingRoute) {
      return;
    }
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final navigator = _navigatorKey.currentState;
    if (navigator == null) return;

    _isShowingEmailLinkProcessingRoute = true;
    final route = MaterialPageRoute<void>(
      settings: const RouteSettings(name: 'email-link-processing'),
      builder: (_) {
        if (flow == EmailLinkFlow.signInExistingUser) {
          return EmailLoginEntryScreen(
            initialEmail: email,
            isProcessingLink: true,
          );
        }
        return EmailEntryScreen(initialEmail: email, isProcessingLink: true);
      },
    );
    unawaited(
      navigator.push(route).whenComplete(() {
        _isShowingEmailLinkProcessingRoute = false;
      }),
    );
    await Future<void>.delayed(Duration.zero);
  }

  Future<void> _showEmailLinkErrorDialog({
    required String title,
    required String message,
  }) async {
    if (!mounted) return;
    final dialogContext = _navigatorKey.currentContext ?? context;
    final l10n = AppLocalizations.of(dialogContext)!;
    await showAppMessageDialog(
      dialogContext,
      title: title,
      message: message,
      confirmLabel: l10n.commonConfirm,
    );
  }

  Future<void> _showEmailRecoveryScreen({
    required EmailLinkFlow flow,
    required String message,
    bool clearEmail = false,
  }) async {
    final navigator = _navigatorKey.currentState;
    if (navigator == null || !mounted) return;
    final initialEmail = clearEmail
        ? null
        : await ref.read(authServiceProvider).getPendingEmailLinkAddress();

    if (flow == EmailLinkFlow.signInExistingUser) {
      await _navigateToState(AuthFlowState.signedOut);
      if (!mounted) return;
      await navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => EmailLoginEntryScreen(
            initialEmail: initialEmail,
            initialStatusMessage: message,
          ),
        ),
      );
      return;
    }

    final nextState = ref.read(authServiceProvider).currentUser == null
        ? AuthFlowState.signedOut
        : AuthFlowState.signedIn;
    await _navigateToState(nextState, initialTabIndex: 2);
    if (!mounted) return;
    await navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => EmailEntryScreen(
          initialEmail: initialEmail,
          initialStatusMessage: message,
        ),
      ),
    );
  }

  Future<void> _handleEmailLinkCompletionFailure(
    Object error, {
    EmailLinkFlow? pendingFlow,
  }) async {
    final l10nContext = _navigatorKey.currentContext ?? context;
    final l10n = Localizations.of<AppLocalizations>(
      l10nContext,
      AppLocalizations,
    );
    _popToRootRoute();
    ref.read(authAutoNavigationHoldProvider.notifier).state = false;
    final recoveryFlow =
        pendingFlow ??
        (ref.read(authServiceProvider).currentUser == null
            ? EmailLinkFlow.signInExistingUser
            : EmailLinkFlow.linkCurrentUser);
    final retryLoginMessage =
        l10n?.emailLinkRetryLoginMessage ??
        'Please enter your email again and request a new sign-in link.';
    final retryVerificationMessage =
        l10n?.emailLinkRetryVerificationMessage ??
        'Please enter your email again and request a new verification link.';
    final retryCurrentAccountMessage =
        l10n?.emailLinkRetryCurrentAccountMessage ??
        'Please enter an email again and request a new verification link for the current account.';
    final emailAlreadyInUseMessage =
        l10n?.emailLinkErrorAlreadyInUseMessage ??
        'This email is already linked to another account. Please try a different email.';
    final missingProfileTitle =
        l10n?.emailLinkErrorMissingProfileTitle ??
        'We could not find your account';
    final missingProfileMessage =
        l10n?.emailLinkErrorMissingProfileMessage ??
        'Email verification succeeded, but we could not find a completed account for this email.';
    if (error is! EmailLinkSignInException) {
      await _showEmailRecoveryScreen(
        flow: recoveryFlow,
        message: recoveryFlow == EmailLinkFlow.signInExistingUser
            ? retryLoginMessage
            : retryVerificationMessage,
      );
      return;
    }

    switch (error.reason) {
      case EmailLinkSignInFailureReason.invalidLink:
        {
          await _showEmailRecoveryScreen(
            flow: recoveryFlow,
            message: recoveryFlow == EmailLinkFlow.signInExistingUser
                ? retryLoginMessage
                : retryVerificationMessage,
          );
          return;
        }
      case EmailLinkSignInFailureReason.missingPendingEmail:
        {
          await ref.read(authServiceProvider).clearPendingEmailLinkState();
          await _showEmailRecoveryScreen(
            flow: recoveryFlow,
            message: recoveryFlow == EmailLinkFlow.signInExistingUser
                ? retryLoginMessage
                : retryVerificationMessage,
          );
          return;
        }
      case EmailLinkSignInFailureReason.missingAuthenticatedUser:
        {
          await _navigateToState(AuthFlowState.signedOut);
          return;
        }
      case EmailLinkSignInFailureReason.mismatchedAuthenticatedUser:
        {
          await _showEmailRecoveryScreen(
            flow: EmailLinkFlow.linkCurrentUser,
            message: retryCurrentAccountMessage,
            clearEmail: true,
          );
          return;
        }
      case EmailLinkSignInFailureReason.emailAlreadyInUse:
        {
          await _showEmailRecoveryScreen(
            flow: EmailLinkFlow.linkCurrentUser,
            message: emailAlreadyInUseMessage,
            clearEmail: true,
          );
          return;
        }
      case EmailLinkSignInFailureReason.missingUserProfile:
        {
          await _showEmailLinkErrorDialog(
            title: missingProfileTitle,
            message: missingProfileMessage,
          );
          await _navigateToState(AuthFlowState.signedOut);
          return;
        }
    }
  }

  @override
  void initState() {
    super.initState();
    _currentFlowState = widget.initialAuthFlowState;
    if (widget.initialAuthFlowState != null) {
      _appCheckStartupStatus = _AppCheckStartupStatus.ready;
    }
    _minimumSplashDuration = widget.initialAuthFlowState == null
        ? Future<void>.delayed(const Duration(milliseconds: 2500))
        : Future<void>.value();
    _authStateSubscription = ref.listenManual<AsyncValue<User?>>(
      authStateProvider,
      (previous, next) {
        next.when(
          data: (user) => _handleAuthStateChange(user),
          error: (error, stackTrace) {
            debugPrint('MyApp: auth state stream failed: $error');
            debugPrintStack(stackTrace: stackTrace);
          },
          loading: () {},
        );
      },
      fireImmediately: true,
    );
    _userProfileSubscription = ref.listenManual<AsyncValue<UserProfile?>>(
      currentUserProfileProvider,
      (previous, next) {
        next.when(
          data: _handleUserProfileChange,
          error: (error, stackTrace) {
            debugPrint('MyApp: user profile stream failed: $error');
            debugPrintStack(stackTrace: stackTrace);
          },
          loading: () {},
        );
      },
      fireImmediately: true,
    );
    // runtime config 의 aiInfo 키 셋 기준으로 로컬 캐시된 AI 중 모르는 uid 정리.
    _runtimeConfigSubscription = ref
        .listenManual<AsyncValue<AppRuntimeConfig?>>(appRuntimeConfigProvider, (
          previous,
          next,
        ) {
          final config = next.asData?.value;
          if (config == null) return;
          unawaited(
            ref
                .read(userProfileServiceProvider)
                .pruneStaleAiInfo(config.aiInfo.keys.toSet()),
          );
          // 공개 일기 인덱스 캐시 — drift 비어있을 때만 1 회 Firestore fetch.
          // app_config 읽기는 isSignedIn 룰이라 인증 직후가 안전한 timing.
          unawaited(ref.read(publicJournalIndexServiceProvider).ensureCached());
          // 본인/AI 가 아닌 other 작성자의 visibleUntil 지난 entry 일괄 삭제.
          // 동일 인증 timing 활용.
          final selfUid = ref.read(authStateProvider).asData?.value?.uid;
          if (selfUid != null && selfUid.isNotEmpty) {
            unawaited(
              ref
                  .read(otherJournalLocalCacheServiceProvider)
                  .deleteExpiredOthers(selfUid: selfUid),
            );
          }
        }, fireImmediately: true);

    final appLinkService = ref.read(appLinkServiceProvider);
    _appLinkSubscription = appLinkService.uriLinkStream().listen(
      _handleIncomingLink,
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('MyApp: app link stream failed: $error');
        debugPrintStack(stackTrace: stackTrace);
      },
    );
    _fcmService = ref.read(fcmServiceProvider);
    // UserSessionService 의 authStateChanges 구독이 시작되도록 즉시 instantiate.
    ref.read(userSessionServiceProvider);
    if (widget.initialAuthFlowState != null) {
      unawaited(_handleInitialLink());
      unawaited(_ensureFcmServiceStarted());
    } else {
      unawaited(_bootstrapAppStartup());
    }
  }

  @override
  void dispose() {
    _authStateSubscription?.close();
    _userProfileSubscription?.close();
    _runtimeConfigSubscription?.close();
    _appLinkSubscription?.cancel();
    unawaited(_fcmService?.dispose());
    super.dispose();
  }

  Future<void> _handleAuthStateChange(User? user) async {
    debugPrint('MyApp: auth state changed uid=${user?.uid}');
    if (!_didReceiveInitialAuthState) {
      _didReceiveInitialAuthState = true;
      if (!_didResolveInitialNavigation) {
        return;
      }
      return;
    }

    if (ref.read(authAutoNavigationHoldProvider)) {
      debugPrint('MyApp: auth state navigation is temporarily held');
      return;
    }

    try {
      final nextState = await ref
          .read(appFlowServiceProvider)
          .resolveInitialFlowState();
      debugPrint('MyApp: auth state nextState=$nextState');
      if (!mounted) return;
      final navigator = _navigatorKey.currentState;
      if (navigator == null) return;

      navigator.pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) =>
              ref.read(appFlowServiceProvider).buildDestination(nextState),
        ),
        (route) => false,
      );
    } catch (error, stackTrace) {
      debugPrint('MyApp: auth state handling failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _handleUserProfileChange(UserProfile? profile) async {
    final uid = ref.read(authServiceProvider).currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      _didReceiveInitialUserProfile = false;
      _lastObservedUserProfileExists = null;
      _lastObservedUserStatus = null;
      return;
    }

    debugPrint(
      'MyApp: user profile changed exists=${profile != null} uid=$uid',
    );
    if (profile != null) {
      debugPrint(
        'MyApp: profile snapshot status=${profile.status.name} isAnonymous=${profile.isAnonymous} emailVerified=${profile.emailVerified} streakBalance=${profile.streakBalance}',
      );
    }
    if (!_didReceiveInitialUserProfile) {
      _didReceiveInitialUserProfile = true;
      _lastObservedUserProfileExists = profile != null;
      _lastObservedUserStatus = profile?.status;
      if (!_didResolveInitialNavigation) {
        return;
      }
      return;
    }

    final profileExists = profile != null;
    final statusChanged = _lastObservedUserStatus != profile?.status;
    if (_lastObservedUserProfileExists == profileExists && !statusChanged) {
      return;
    }
    _lastObservedUserProfileExists = profileExists;
    _lastObservedUserStatus = profile?.status;

    if (ref.read(authAutoNavigationHoldProvider)) {
      debugPrint('MyApp: profile-driven navigation is temporarily held');
      return;
    }

    if (profile?.status == UserStatus.deletionRequested) {
      debugPrint(
        'MyApp: profile status deletionRequested, routing recovery path isAnonymous=${profile?.isAnonymous}',
      );
      await _navigateToState(AuthFlowState.accountRecovery);
      return;
    }

    final nextState = profileExists
        ? switch (profile.status) {
            UserStatus.active => AuthFlowState.signedIn,
            UserStatus.blocked => AuthFlowState.blocked,
            UserStatus.deletionRequested => AuthFlowState.accountRecovery,
          }
        : AuthFlowState.signedOut;
    debugPrint(
      'MyApp: profile-driven nextState=$nextState (status=${profile?.status.name})',
    );

    if (profileExists) {
      try {
        await ref
            .read(userSessionServiceProvider)
            .ensureCurrentSession(uid: uid);
      } catch (error, stackTrace) {
        debugPrint('MyApp: ensure current session failed: $error');
        debugPrintStack(stackTrace: stackTrace);
      }
    }

    await _navigateToState(nextState);
  }

  Future<void> _resolveInitialNavigationDuringSplash() async {
    if (_didResolveInitialNavigation || widget.initialAuthFlowState != null) {
      return;
    }
    if (_isResolvingInitialNavigation) {
      return;
    }

    _isResolvingInitialNavigation = true;
    try {
      debugPrint('MyApp: resolving initial navigation during splash');
      final nextStateFuture = ref
          .read(appFlowServiceProvider)
          .resolveInitialFlowState();
      await _minimumSplashDuration;
      final nextState = await nextStateFuture;
      if (!mounted || _didResolveInitialNavigation) {
        return;
      }
      _didResolveInitialNavigation = true;
      if (_initialNavigationError != null) {
        setState(() {
          _initialNavigationError = null;
        });
      }
      debugPrint(
        'MyApp: initial splash navigation resolved nextState=$nextState',
      );
      int? restoredTabIndex;
      if (nextState == AuthFlowState.signedIn) {
        try {
          final prefs = await SharedPreferences.getInstance();
          restoredTabIndex = prefs.getInt(kLastVisitedTabIndexPrefKey);
        } catch (error) {
          debugPrint('MyApp: failed to read last tab index: $error');
        }
      }
      await _navigateToState(nextState, initialTabIndex: restoredTabIndex);
      await _ensureFcmServiceStarted();
    } catch (error, stackTrace) {
      debugPrint('MyApp: initial splash navigation failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted || _didResolveInitialNavigation) {
        return;
      }
      setState(() {
        _initialNavigationError = error;
      });
      await _ensureFcmServiceStarted();
    } finally {
      _isResolvingInitialNavigation = false;
    }
  }

  Future<void> _retryInitialNavigationFromErrorScreen() async {
    if (_isRetryingInitialNavigation || _isResolvingInitialNavigation) {
      return;
    }
    setState(() {
      _isRetryingInitialNavigation = true;
      _initialNavigationError = null;
    });
    try {
      await _resolveInitialNavigationDuringSplash();
    } finally {
      if (mounted) {
        setState(() {
          _isRetryingInitialNavigation = false;
        });
      }
    }
  }

  Future<void> _bootstrapAppStartup() async {
    final activated = await _attemptAppCheckActivation();
    if (!activated) {
      final retried = await _attemptAppCheckActivation();
      if (!retried) {
        if (!mounted) {
          return;
        }
        setState(() {
          _appCheckStartupStatus = _AppCheckStartupStatus.failed;
        });
        return;
      }
    }

    if (!mounted) {
      return;
    }
    setState(() {
      _appCheckStartupStatus = _AppCheckStartupStatus.ready;
    });
    unawaited(_handleInitialLink());
    unawaited(_resolveInitialNavigationDuringSplash());
  }

  Future<bool> _attemptAppCheckActivation({
    bool forceRefreshToken = false,
  }) async {
    try {
      debugPrint(
        'MyApp: activating App Check forceRefreshToken=$forceRefreshToken',
      );
      await FirebaseAppCheck.instance.activate(
        providerAndroid: const AndroidPlayIntegrityProvider(),
        providerApple: const AppleAppAttestProvider(),
      );
      final token = await FirebaseAppCheck.instance.getToken(forceRefreshToken);
      debugPrint('MyApp: App Check token fetched=${token != null}');
      return true;
    } catch (error, stackTrace) {
      debugPrint('MyApp: App Check activation failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      return false;
    }
  }

  Future<void> _retryAppCheckFromFailureScreen() async {
    if (_isRetryingAppCheck) {
      return;
    }

    setState(() {
      _isRetryingAppCheck = true;
    });

    final succeeded = await _attemptAppCheckActivation(forceRefreshToken: true);
    if (!mounted) {
      return;
    }

    setState(() {
      _isRetryingAppCheck = false;
      _appCheckStartupStatus = succeeded
          ? _AppCheckStartupStatus.ready
          : _AppCheckStartupStatus.failed;
    });

    if (succeeded) {
      unawaited(_handleInitialLink());
      unawaited(_resolveInitialNavigationDuringSplash());
    }
  }

  Future<void> _handleInitialLink() async {
    if (_didProcessInitialLink) return;
    _didProcessInitialLink = true;

    try {
      final initialUri = await ref.read(appLinkServiceProvider).getInitialUri();
      if (initialUri == null) {
        return;
      }
      await _handleIncomingLink(initialUri);
    } catch (error, stackTrace) {
      debugPrint('MyApp: initial app link handling failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _handleIncomingLink(Uri uri) async {
    final link = uri.toString();
    final authService = ref.read(authServiceProvider);
    debugPrint('MyApp: incoming link received=$link');
    if (!authService.isEmailSignInLink(link)) {
      if (uri.path == '/finishSignIn') {
        await _handleEmailLinkCompletionFailure(
          const EmailLinkSignInException(
            EmailLinkSignInFailureReason.invalidLink,
          ),
        );
      }
      return;
    }

    EmailLinkFlow? pendingFlow;
    try {
      pendingFlow = await authService.getPendingEmailLinkFlow();
      final pendingEmail = await authService.getPendingEmailLinkAddress();
      ref.read(authAutoNavigationHoldProvider.notifier).state = true;
      if (pendingFlow == EmailLinkFlow.linkCurrentUser) {
        final reloadedUser = await authService.reloadCurrentUser();
        if (reloadedUser != null && reloadedUser.emailVerified) {
          await authService.clearPendingEmailLinkState();
          await _syncCurrentUserAuthFieldsWithRetry();
          _popToRootRoute();
          ref.read(authAutoNavigationHoldProvider.notifier).state = false;
          await _navigateToState(AuthFlowState.signedIn, initialTabIndex: 2);
          return;
        }
      }
      await _showEmailLinkProcessingRoute(
        flow: pendingFlow,
        email: pendingEmail,
      );
      await authService.completeEmailLinkSignIn(emailLink: link);

      if (pendingFlow == EmailLinkFlow.signInExistingUser) {
        final profile = await ref
            .read(userProfileServiceProvider)
            .getCurrentUserProfile();
        final privateProfile = await ref
            .read(userProfileServiceProvider)
            .getCurrentPrivateProfile();
        final currentUser = authService.currentUser;
        if (profile == null ||
            privateProfile == null ||
            currentUser == null ||
            !_isValidExistingEmailLoginPrivateProfile(
              privateProfile: privateProfile,
              currentUser: currentUser,
            )) {
          await authService.deleteCurrentUser();
          await authService.signOut();
          throw const EmailLinkSignInException(
            EmailLinkSignInFailureReason.missingUserProfile,
          );
        }
        final user = authService.currentUser;
        if (user != null) {
          await ref
              .read(userSessionServiceProvider)
              .ensureCurrentSession(uid: user.uid);
        }
        final nextState = await ref
            .read(appFlowServiceProvider)
            .resolveInitialFlowState();
        debugPrint(
          'MyApp: email sign-in completion resolved nextState=$nextState',
        );
        _popToRootRoute();
        ref.read(authAutoNavigationHoldProvider.notifier).state = false;
        await _navigateToState(nextState);
        return;
      }

      await _syncCurrentUserAuthFieldsWithRetry();
      final nextState = await ref
          .read(appFlowServiceProvider)
          .resolveInitialFlowState();
      _popToRootRoute();
      ref.read(authAutoNavigationHoldProvider.notifier).state = false;
      await _navigateToState(nextState, initialTabIndex: 2);
    } catch (error, stackTrace) {
      debugPrint('MyApp: email link completion failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      await _handleEmailLinkCompletionFailure(error, pendingFlow: pendingFlow);
    }
  }

  bool _isValidExistingEmailLoginPrivateProfile({
    required UserPrivateProfile privateProfile,
    required User currentUser,
  }) {
    final email = privateProfile.email?.trim();
    final authEmail = currentUser.email?.trim();
    return privateProfile.providerId?.isNotEmpty == true &&
        email != null &&
        email.isNotEmpty &&
        authEmail != null &&
        authEmail.isNotEmpty &&
        email == authEmail &&
        privateProfile.emailVerified &&
        !privateProfile.isAnonymous;
  }

  Future<void> _ensureFcmServiceStarted() async {
    if (_didStartFcmService) return;
    _didStartFcmService = true;
    try {
      debugPrint('MyApp: starting FCM service');
      await _fcmService?.start();
      debugPrint('MyApp: FCM service started');
    } catch (error, stackTrace) {
      debugPrint('MyApp: FCM service start failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Widget _buildRootChildForState(
    AuthFlowState flowState, {
    required int tabIndex,
  }) {
    if (flowState == AuthFlowState.signedIn) {
      return KeyedSubtree(
        key: ValueKey<String>('signedIn-$tabIndex'),
        child: AppShell(initialIndex: tabIndex),
      );
    }

    return KeyedSubtree(
      key: ValueKey<String>('flow-${flowState.name}'),
      child: ref.read(appFlowServiceProvider).buildDestination(flowState),
    );
  }

  Future<void> _navigateToState(
    AuthFlowState nextState, {
    int? initialTabIndex,
  }) async {
    if (!mounted) return;
    final nextTabIndex = nextState == AuthFlowState.signedIn
        ? (initialTabIndex ?? 0)
        : 0;
    if (_currentFlowState == nextState &&
        (nextState != AuthFlowState.signedIn ||
            _currentTabIndex == nextTabIndex)) {
      return;
    }

    setState(() {
      _rootOpacity = 0.1;
    });

    await Future<void>.delayed(const Duration(milliseconds: 200));

    if (!mounted) return;

    setState(() {
      _rootOpacity = 1;
      _currentFlowState = nextState;
      _currentTabIndex = nextTabIndex;
    });
  }

  Widget _buildCurrentRootChild() {
    if (_appCheckStartupStatus == _AppCheckStartupStatus.failed) {
      return KeyedSubtree(
        key: const ValueKey<String>('app-check-error'),
        child: _AppCheckErrorScreen(
          isRetrying: _isRetryingAppCheck,
          retryCooldown: _appCheckRetryCooldown,
          onRetry: _retryAppCheckFromFailureScreen,
        ),
      );
    }

    if (_initialNavigationError != null && !_didResolveInitialNavigation) {
      return KeyedSubtree(
        key: const ValueKey<String>('initial-navigation-error'),
        child: _InitialNavigationErrorScreen(
          isRetrying: _isRetryingInitialNavigation,
          error: _initialNavigationError!,
          onRetry: _retryInitialNavigationFromErrorScreen,
        ),
      );
    }

    // 강제 업데이트 — 인증된 사용자라면 다른 모든 화면 위로 덮음.
    // 평소에도 runtime config 가 변경되면 즉시 force update 로 전환됨.
    final updateStatus = ref.watch(appUpdateStatusProvider);
    if (updateStatus == AppUpdateStatus.required) {
      return const KeyedSubtree(
        key: ValueKey<String>('force-update'),
        child: ForceUpdateScreen(),
      );
    }

    final currentFlowState = _currentFlowState;
    if (currentFlowState == null) {
      return const KeyedSubtree(
        key: ValueKey<String>('splash'),
        child: SplashScreen(),
      );
    }

    // 인증된 사용자: runtime config 가 아직 로딩 중이면 splash 유지 (자동로그인
    // 유저가 곧바로 main 으로 들어가버리고 force update 가 뒤늦게 덮는 flash 방지).
    final authUser = ref.watch(authStateProvider).asData?.value;
    if (authUser != null) {
      final configAsync = ref.watch(appRuntimeConfigProvider);
      final buildAsync = ref.watch(currentBuildNumberProvider);
      if (configAsync.isLoading || buildAsync.isLoading) {
        return const KeyedSubtree(
          key: ValueKey<String>('runtime-loading'),
          child: SplashScreen(),
        );
      }
      // 에러 / null doc 은 fail-open — 평소대로 진행. 다음 emit 으로 자가 복구.
    }

    return _buildRootChildForState(
      currentFlowState,
      tabIndex: _currentTabIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: MyApp.designSize,
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MaterialApp(
          navigatorKey: _navigatorKey,
          onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(platform: widget.platform),
          locale: widget.locale,
          localizationsDelegates: [
            AppLocalizations.delegate,
            CountryLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('en'), Locale('ko')],
          builder: (context, child) => Stack(
            children: [
              child ?? const SizedBox.shrink(),
              const DewIapProgressOverlay(),
            ],
          ),
          home: ColoredBox(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: AnimatedOpacity(
              opacity: _rootOpacity,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
              child: _buildCurrentRootChild(),
            ),
          ),
        );
      },
    );
  }
}

enum _AppCheckStartupStatus { pending, ready, failed }

class _InitialNavigationErrorScreen extends StatelessWidget {
  const _InitialNavigationErrorScreen({
    required this.isRetrying,
    required this.error,
    required this.onRetry,
  });

  final bool isRetrying;
  final Object error;
  final Future<void> Function() onRetry;

  String _title(BuildContext context) {
    final l10n = context.l10n;
    return error is DeviceTimeMismatchException
        ? l10n.initErrorDeviceTimeMismatchTitle
        : l10n.initErrorGenericTitle;
  }

  String _message(BuildContext context) {
    final l10n = context.l10n;
    return error is DeviceTimeMismatchException
        ? l10n.initErrorDeviceTimeMismatchMessage
        : l10n.initErrorGenericMessage;
  }

  String _retryLabel(BuildContext context) {
    return isRetrying
        ? context.l10n.initErrorRetrying
        : context.l10n.retryButton;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF3E8),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.sync_problem_rounded,
                      color: const Color(0xFFB85E3B),
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    _title(context),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _message(context),
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: AppColors.mutedText,
                      height: 1.7,
                    ),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: isRetrying ? null : () => unawaited(onRetry()),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: Text(_retryLabel(context)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AppCheckErrorScreen extends StatefulWidget {
  const _AppCheckErrorScreen({
    required this.isRetrying,
    required this.retryCooldown,
    required this.onRetry,
  });

  final bool isRetrying;
  final Duration retryCooldown;
  final Future<void> Function() onRetry;

  @override
  State<_AppCheckErrorScreen> createState() => _AppCheckErrorScreenState();
}

class _AppCheckErrorScreenState extends State<_AppCheckErrorScreen> {
  Timer? _countdownTimer;
  late int _remainingSeconds;

  bool get _canRetry => _remainingSeconds == 0 && !widget.isRetrying;

  String get _title => context.l10n.appCheckErrorTitle;

  String get _message => context.l10n.appCheckErrorMessage;

  String get _retryLabel => widget.isRetrying
      ? context.l10n.appCheckRetryingLabel
      : context.l10n.appCheckRetryLabel;

  String get _countdownLabel =>
      context.l10n.appCheckRetryCountdown(_remainingSeconds);

  @override
  void initState() {
    super.initState();
    _startCooldown();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _startCooldown() {
    _countdownTimer?.cancel();
    _remainingSeconds = widget.retryCooldown.inSeconds;
    if (_remainingSeconds == 0) {
      return;
    }
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        setState(() {
          _remainingSeconds = 0;
        });
        return;
      }
      setState(() {
        _remainingSeconds -= 1;
      });
    });
    setState(() {});
  }

  Future<void> _handleRetry() async {
    if (!_canRetry) {
      return;
    }
    await widget.onRetry();
    if (!mounted) {
      return;
    }
    _startCooldown();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.surfaceSoft, AppColors.background],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(24.w, 32, 24.w, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Spacer(),
                Container(
                  width: 84.w,
                  height: 84.w,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFE7DE),
                    borderRadius: BorderRadius.circular(28.r),
                  ),
                  child: Icon(
                    Icons.wifi_tethering_error_rounded,
                    size: 38.sp,
                    color: AppColors.primaryStrong,
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  _title,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  _message,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.mutedText,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  _countdownLabel,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.primaryStrong,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _canRetry ? _handleRetry : null,
                    child: Text(_retryLabel),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
