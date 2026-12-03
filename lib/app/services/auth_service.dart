import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../firebase_options.dart';
import '../screens/main/app_shell.dart' show kLastVisitedTabIndexPrefKey;

abstract class AuthService {
  Stream<User?> authStateChanges();
  User? get currentUser;
  Future<User?> reloadCurrentUser();
  Future<UserCredential> signInAnonymously();
  Future<void> sendEmailSignInLink({required String email, EmailLinkFlow flow});
  Future<EmailLinkFlow?> getPendingEmailLinkFlow();
  Future<String?> getPendingEmailLinkAddress();
  Future<void> clearPendingEmailLinkState();
  bool isEmailSignInLink(String emailLink);
  Future<UserCredential> completeEmailLinkSignIn({required String emailLink});
  Future<void> deleteCurrentUser();
  Future<void> signOut();
}

enum EmailLinkFlow { linkCurrentUser, signInExistingUser }

enum EmailLinkSignInFailureReason {
  invalidLink,
  missingPendingEmail,
  missingAuthenticatedUser,
  mismatchedAuthenticatedUser,
  emailAlreadyInUse,
  missingUserProfile,
}

class EmailLinkSignInException implements Exception {
  const EmailLinkSignInException(this.reason);

  final EmailLinkSignInFailureReason reason;

  @override
  String toString() => 'EmailLinkSignInException(reason: $reason)';
}

class FirebaseAuthService implements AuthService {
  FirebaseAuthService({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

  static const _pendingEmailKey = 'pending_sign_in_email';
  static const _pendingEmailFlowKey = 'pending_sign_in_email_flow';
  static const _pendingEmailUidKey = 'pending_sign_in_email_uid';
  final FirebaseAuth _auth;

  Future<void> _clearPendingEmailLinkState(
    SharedPreferences preferences,
  ) async {
    await preferences.remove(_pendingEmailKey);
    await preferences.remove(_pendingEmailFlowKey);
    await preferences.remove(_pendingEmailUidKey);
  }

  @override
  User? get currentUser => _auth.currentUser;

  @override
  Future<User?> reloadCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) {
      return null;
    }

    try {
      await user.reload();
      return _auth.currentUser;
    } on FirebaseAuthException catch (error, stackTrace) {
      if (error.code == 'user-not-found' ||
          error.code == 'user-token-expired' ||
          error.code == 'invalid-user-token') {
        debugPrint(
          'AuthService.reloadCurrentUser: clearing invalid session code=${error.code} uid=${user.uid}',
        );
        await signOut();
        return null;
      }
      debugPrint(
        'AuthService.reloadCurrentUser: reload failed code=${error.code} uid=${user.uid}',
      );
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  @override
  Stream<User?> authStateChanges() {
    return _auth.authStateChanges().distinct((previous, next) {
      return previous?.uid == next?.uid;
    });
  }

  @override
  Future<UserCredential> signInAnonymously() async {
    if (_auth.currentUser != null) {
      debugPrint(
        'AuthService.signInAnonymously: skipping because user is already signed in uid=${_auth.currentUser?.uid}',
      );
      throw StateError('Anonymous session already exists.');
    }
    debugPrint('AuthService.signInAnonymously: start');
    final credential = await _auth.signInAnonymously();
    final uid = credential.user?.uid;
    if (uid == null || uid.isEmpty) {
      await _auth.signOut();
      throw StateError('Signed-in user is missing a uid.');
    }
    debugPrint(
      'AuthService.signInAnonymously: success uid=${credential.user?.uid}',
    );
    return credential;
  }

  @override
  Future<void> sendEmailSignInLink({
    required String email,
    EmailLinkFlow flow = EmailLinkFlow.linkCurrentUser,
  }) async {
    final trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty) {
      throw ArgumentError('Email must not be empty.');
    }

    debugPrint(
      'AuthService.sendEmailSignInLink: sending sign-in link to $trimmedEmail',
    );

    final settings = ActionCodeSettings(
      url: 'https://${DefaultFirebaseOptions.web.authDomain}/finishSignIn',
      handleCodeInApp: true,
      androidPackageName: 'com.dongwon.gratefulday',
      androidInstallApp: true,
      iOSBundleId: DefaultFirebaseOptions.ios.iosBundleId,
    );

    await _auth.sendSignInLinkToEmail(
      email: trimmedEmail,
      actionCodeSettings: settings,
    );

    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_pendingEmailKey, trimmedEmail);
    await preferences.setString(_pendingEmailFlowKey, flow.name);
    if (flow == EmailLinkFlow.linkCurrentUser &&
        _auth.currentUser?.uid != null) {
      await preferences.setString(_pendingEmailUidKey, _auth.currentUser!.uid);
    } else {
      await preferences.remove(_pendingEmailUidKey);
    }
    debugPrint(
      'AuthService.sendEmailSignInLink: sign-in link sent to $trimmedEmail',
    );
  }

  @override
  bool isEmailSignInLink(String emailLink) {
    return _auth.isSignInWithEmailLink(emailLink);
  }

  @override
  Future<EmailLinkFlow?> getPendingEmailLinkFlow() async {
    final preferences = await SharedPreferences.getInstance();
    final flowName = preferences.getString(_pendingEmailFlowKey);
    if (flowName == null || flowName.isEmpty) {
      return null;
    }
    return EmailLinkFlow.values
        .where((value) => value.name == flowName)
        .firstOrNull;
  }

  @override
  Future<String?> getPendingEmailLinkAddress() async {
    final preferences = await SharedPreferences.getInstance();
    final email = preferences.getString(_pendingEmailKey);
    if (email == null || email.isEmpty) {
      return null;
    }
    return email;
  }

  @override
  Future<void> clearPendingEmailLinkState() async {
    final preferences = await SharedPreferences.getInstance();
    await _clearPendingEmailLinkState(preferences);
  }

  @override
  Future<UserCredential> completeEmailLinkSignIn({
    required String emailLink,
  }) async {
    if (!_auth.isSignInWithEmailLink(emailLink)) {
      throw const EmailLinkSignInException(
        EmailLinkSignInFailureReason.invalidLink,
      );
    }

    final preferences = await SharedPreferences.getInstance();
    final email = preferences.getString(_pendingEmailKey);
    if (email == null || email.isEmpty) {
      await _clearPendingEmailLinkState(preferences);
      throw const EmailLinkSignInException(
        EmailLinkSignInFailureReason.missingPendingEmail,
      );
    }

    final pendingFlow =
        EmailLinkFlow.values
            .where(
              (value) =>
                  value.name == preferences.getString(_pendingEmailFlowKey),
            )
            .firstOrNull ??
        EmailLinkFlow.linkCurrentUser;

    late final UserCredential result;
    if (pendingFlow == EmailLinkFlow.signInExistingUser) {
      result = await _auth.signInWithEmailLink(
        email: email,
        emailLink: emailLink,
      );
    } else {
      final user = _auth.currentUser;
      if (user == null) {
        throw const EmailLinkSignInException(
          EmailLinkSignInFailureReason.missingAuthenticatedUser,
        );
      }
      final pendingUid = preferences.getString(_pendingEmailUidKey);
      if (pendingUid == null || pendingUid.isEmpty || pendingUid != user.uid) {
        await _clearPendingEmailLinkState(preferences);
        throw const EmailLinkSignInException(
          EmailLinkSignInFailureReason.mismatchedAuthenticatedUser,
        );
      }

      final credential = EmailAuthProvider.credentialWithLink(
        email: email,
        emailLink: emailLink,
      );

      debugPrint(
        'AuthService.completeEmailLinkSignIn: linking email credential for uid=${user.uid}',
      );
      try {
        result = await user.linkWithCredential(credential);
      } on FirebaseAuthException catch (error) {
        if (error.code == 'credential-already-in-use' ||
            error.code == 'email-already-in-use' ||
            error.code == 'account-exists-with-different-credential') {
          throw const EmailLinkSignInException(
            EmailLinkSignInFailureReason.emailAlreadyInUse,
          );
        }
        rethrow;
      }
    }
    await _clearPendingEmailLinkState(preferences);
    await _auth.currentUser?.reload();
    return result;
  }

  @override
  Future<void> deleteCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) {
      return;
    }

    final preferences = await SharedPreferences.getInstance();
    await _clearPendingEmailLinkState(preferences);

    // fcm token / session 정리는 authStateChanges 구독자 (FcmService,
    // UserSessionService) 가 자체 처리.
    await user.delete();
  }

  @override
  Future<void> signOut() async {
    debugPrint('AuthService.signOut: signing out current user');
    final preferences = await SharedPreferences.getInstance();
    await _clearPendingEmailLinkState(preferences);
    await preferences.remove(kLastVisitedTabIndexPrefKey);
    // fcm token / session / self profile cache 정리는 authStateChanges
    // 구독자 (FcmService, UserSessionService, UserProfileService) 가 자체 처리.
    await _auth.signOut();
  }
}
