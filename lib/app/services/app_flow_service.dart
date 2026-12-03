import 'package:flutter/material.dart';

import '../models/auth_flow_state.dart';
import '../models/user_profile.dart';
import '../screens/login_screen.dart';
import '../screens/onboarding/account_locked_screen.dart';
import '../screens/onboarding/account_recovery_screen.dart';
import '../screens/main/app_shell.dart';
import 'account_status_service.dart';
import 'auth_service.dart';
import 'user_profile_service.dart';
import 'user_session_service.dart';

class DeviceTimeMismatchException implements Exception {
  const DeviceTimeMismatchException();

  @override
  String toString() => 'DeviceTimeMismatchException()';
}

abstract class AppFlowService {
  Future<AuthFlowState> resolveInitialFlowState();
  Widget buildDestination(AuthFlowState flowState);
}

class SessionBackedAppFlowService implements AppFlowService {
  static const Duration _deviceTimeTolerance = Duration(minutes: 5);

  SessionBackedAppFlowService({
    required AuthService authService,
    required AccountStatusService accountStatusService,
    required UserProfileService userProfileService,
    UserSessionService? userSessionService,
  }) : _authService = authService,
       _accountStatusService = accountStatusService,
       _userProfileService = userProfileService,
       _userSessionService = userSessionService ?? FirebaseUserSessionService();

  final AuthService _authService;
  final AccountStatusService _accountStatusService;
  final UserProfileService _userProfileService;
  final UserSessionService _userSessionService;

  @override
  Future<AuthFlowState> resolveInitialFlowState() async {
    debugPrint('AppFlowService: resolveInitialFlowState start');
    final user = await _authService.reloadCurrentUser();
    if (user == null) {
      debugPrint('AppFlowService: no authenticated user, go signedOut');
      return AuthFlowState.signedOut;
    }

    debugPrint('AppFlowService: authenticated user uid=${user.uid}');
    debugPrint('AppFlowService: ensuring current session');
    final sessionId = await _userSessionService.ensureCurrentSession(
      uid: user.uid,
    );
    debugPrint('AppFlowService: ensured current session sessionId=$sessionId');
    debugPrint('AppFlowService: loading session server timestamp');
    final serverNow = await _userSessionService.loadSessionServerUpdatedAt(
      uid: user.uid,
      sessionId: sessionId,
    );
    debugPrint('AppFlowService: session server timestamp=$serverNow');
    debugPrint('AppFlowService: verifying device time against server');
    _verifyDeviceTimeAgainstServer(serverNow);
    debugPrint('AppFlowService: device time verification passed');

    debugPrint('AppFlowService: resolving user profile state');
    final profile = await _loadResolvedUserProfile(serverNow: serverNow);
    if (profile == null) {
      debugPrint(
        'AppFlowService: profile missing after resolution, go signedOut',
      );
      return AuthFlowState.signedOut;
    }
    debugPrint(
      'AppFlowService: resolved profile status=${profile.status.name} isAnonymous=${profile.isAnonymous} emailVerified=${profile.emailVerified} streakBalance=${profile.streakBalance}',
    );

    final nextState = switch (profile.status) {
      UserStatus.active => AuthFlowState.signedIn,
      UserStatus.blocked => AuthFlowState.blocked,
      UserStatus.deletionRequested => AuthFlowState.accountRecovery,
    };
    debugPrint('AppFlowService: resolved nextState=$nextState');
    return nextState;
  }

  void _verifyDeviceTimeAgainstServer(DateTime serverNow) {
    final difference = DateTime.now().difference(serverNow).abs();
    debugPrint(
      'AppFlowService: device/server time difference=${difference.inSeconds}s',
    );
    if (difference > _deviceTimeTolerance) {
      throw const DeviceTimeMismatchException();
    }
  }

  Future<UserProfile?> _loadResolvedUserProfile({
    required DateTime serverNow,
  }) async {
    final privateProfile = await _userProfileService.getCurrentPrivateProfile();
    final serverYesterday = _startOfDay(
      serverNow,
    ).subtract(const Duration(days: 1));
    final lastEvaluatedDay = privateProfile?.lastBalanceEvaluatedAt == null
        ? null
        : _startOfDay(privateProfile!.lastBalanceEvaluatedAt!);

    if (lastEvaluatedDay != null &&
        !lastEvaluatedDay.isBefore(serverYesterday)) {
      debugPrint(
        'AppFlowService: skipping gratitude balance evaluation lastEvaluatedDay=$lastEvaluatedDay serverYesterday=$serverYesterday',
      );
      return _userProfileService.getCurrentUserProfile();
    }

    debugPrint(
      'AppFlowService: running gratitude balance evaluation lastEvaluatedDay=$lastEvaluatedDay serverYesterday=$serverYesterday',
    );
    return _accountStatusService.evaluateCurrentUserStatus(now: serverNow);
  }

  DateTime _startOfDay(DateTime value) {
    return DateTime(value.year, value.month, value.day);
  }

  @override
  Widget buildDestination(AuthFlowState flowState) {
    return switch (flowState) {
      AuthFlowState.signedOut => LoginScreen(
        authService: _authService,
        appFlowService: this,
      ),
      AuthFlowState.blocked => const AccountLockedScreen(),
      AuthFlowState.accountRecovery => const AccountRecoveryScreen(),
      AuthFlowState.signedIn => const AppShell(),
    };
  }
}
