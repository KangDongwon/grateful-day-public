import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'firestore_paths.dart';

abstract class FcmService {
  Future<void> start();
  Future<void> syncCurrentToken();
  Future<void> clearCurrentToken();
  Future<void> dispose();
}

class FirebaseFcmService implements FcmService {
  FirebaseFcmService({
    FirebaseAuth? auth,
    FirebaseMessaging? messaging,
    FirebaseFirestore? firestore,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _messaging = messaging ?? FirebaseMessaging.instance,
       _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseMessaging _messaging;
  final FirebaseFirestore _firestore;

  StreamSubscription<Object?>? _authSubscription;
  StreamSubscription<String>? _tokenRefreshSubscription;
  String? _lastKnownUid;
  static const _currentFcmDocId = 'current';

  @override
  Future<void> start() async {
    await _authSubscription?.cancel();
    await _tokenRefreshSubscription?.cancel();

    _tokenRefreshSubscription = _messaging.onTokenRefresh.listen((token) {
      unawaited(_persistToken(token));
    });

    // logout 감지: user → null 이 되면 마지막 알고 있던 uid 로 token 제거.
    _authSubscription = _auth.authStateChanges().listen((user) async {
      if (user == null) {
        final lastUid = _lastKnownUid;
        if (lastUid != null && lastUid.isNotEmpty) {
          try {
            await _removePersistedToken(uid: lastUid);
          } catch (error, stackTrace) {
            debugPrint('FcmService: logout token cleanup failed: $error');
            debugPrintStack(stackTrace: stackTrace);
          }
        }
        _lastKnownUid = null;
        return;
      }
      _lastKnownUid = user.uid;
      await syncCurrentToken();
    });

    final initialUid = _auth.currentUser?.uid;
    if (initialUid != null && initialUid.isNotEmpty) {
      _lastKnownUid = initialUid;
    }
    await syncCurrentToken();
  }

  @override
  Future<void> dispose() async {
    await _authSubscription?.cancel();
    await _tokenRefreshSubscription?.cancel();
  }

  @override
  Future<void> clearCurrentToken() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      debugPrint(
        'FcmService: skip token removal because no authenticated user',
      );
      return;
    }
    await _removePersistedToken(uid: uid);
  }

  @override
  Future<void> syncCurrentToken() async {
    try {
      final token = await _messaging.getToken();
      if (token == null || token.isEmpty) {
        debugPrint('FcmService: token unavailable');
        return;
      }
      await _persistToken(token);
    } catch (error, stackTrace) {
      debugPrint('FcmService: failed to sync token: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _persistToken(String token) async {
    final user = _auth.currentUser;
    if (user == null) {
      debugPrint('FcmService: skip token save because no authenticated user');
      return;
    }

    debugPrint('FcmService: saving token for uid=${user.uid}');
    await FirestorePaths.fcms(
      _firestore,
      uid: user.uid,
    ).doc(_currentFcmDocId).set({
      'fcmId': _currentFcmDocId,
      'token': token,
      'pushEnabled': true,
      'platform': defaultTargetPlatform.name,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> _removePersistedToken({required String uid}) async {
    try {
      final token = await _messaging.getToken();
      if (token == null || token.isEmpty) {
        return;
      }
      debugPrint('FcmService: removing token for uid=$uid');
      await FirestorePaths.fcms(
        _firestore,
        uid: uid,
      ).doc(_currentFcmDocId).delete();
    } catch (error, stackTrace) {
      debugPrint('FcmService: failed to remove token: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }
}
