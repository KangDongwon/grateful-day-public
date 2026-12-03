import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_session.dart';
import 'auth_service.dart';
import 'firestore_paths.dart';

abstract class UserSessionService {
  Future<String> createSession({required String uid});
  Future<String> ensureCurrentSession({required String uid});
  Future<DateTime> loadSessionServerUpdatedAt({
    required String uid,
    required String sessionId,
  });
  Future<void> clearSession({required String uid});
  Future<String?> getLocalSessionId();
  Future<void> dispose();
}

class FirebaseUserSessionService implements UserSessionService {
  FirebaseUserSessionService({
    AuthService? authService,
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance {
    if (authService != null) {
      _attachAuthListener(authService);
    }
  }

  static const _localSessionIdKey = 'current_user_session_id';
  static const _maxActiveSessions = 1;
  final FirebaseFirestore _firestore;
  StreamSubscription<dynamic>? _authSubscription;
  String? _lastKnownUid;

  void _attachAuthListener(AuthService authService) {
    _authSubscription = authService.authStateChanges().listen((user) async {
      if (user == null) {
        final lastUid = _lastKnownUid;
        if (lastUid != null && lastUid.isNotEmpty) {
          try {
            await clearSession(uid: lastUid);
          } catch (error, stackTrace) {
            debugPrint('UserSessionService: logout cleanup failed: $error');
            debugPrintStack(stackTrace: stackTrace);
          }
        }
        _lastKnownUid = null;
        return;
      }
      _lastKnownUid = user.uid;
    });
  }

  @override
  Future<void> dispose() async {
    await _authSubscription?.cancel();
    _authSubscription = null;
  }

  @override
  Future<String> createSession({required String uid}) async {
    final metadata = await _buildSessionMetadata();
    final sessionRef = FirestorePaths.sessions(_firestore, uid: uid).doc();
    final sessionId = sessionRef.id;
    final session = UserSession(
      sessionId: sessionId,
      uid: uid,
      platform: metadata.platform,
      deviceLabel: metadata.deviceLabel,
      appVersion: metadata.appVersion,
      osVersion: metadata.osVersion,
      model: metadata.model,
    );
    final preferences = await SharedPreferences.getInstance();

    debugPrint(
      'UserSessionService.createSession: writing ${FirestorePaths.userPrivateCollection}/$uid/${FirestorePaths.sessionsCollection}/$sessionId',
    );
    await sessionRef.set(session.toFirestoreMap());
    await _syncActiveSessions(uid: uid, preferredSessionId: sessionId);
    await preferences.setString(_localSessionIdKey, sessionId);
    return sessionId;
  }

  @override
  Future<String> ensureCurrentSession({required String uid}) async {
    final preferences = await SharedPreferences.getInstance();
    final localSessionId = preferences.getString(_localSessionIdKey);
    if (localSessionId != null && localSessionId.isNotEmpty) {
      debugPrint(
        'UserSessionService.ensureCurrentSession: reusing local sessionId=$localSessionId',
      );
      await _upsertSessionDocument(uid: uid, sessionId: localSessionId);
      await _syncActiveSessions(uid: uid, preferredSessionId: localSessionId);
      return localSessionId;
    }
    return createSession(uid: uid);
  }

  @override
  Future<DateTime> loadSessionServerUpdatedAt({
    required String uid,
    required String sessionId,
  }) async {
    final snapshot = await FirestorePaths.sessions(
      _firestore,
      uid: uid,
    ).doc(sessionId).get(const GetOptions(source: Source.server));
    if (!snapshot.exists) {
      throw StateError('Session document does not exist.');
    }

    final data = snapshot.data() ?? const <String, dynamic>{};
    final updatedAt = data['updatedAt'] as Timestamp?;
    final lastSeenAt = data['lastSeenAt'] as Timestamp?;
    final serverTimestamp = updatedAt ?? lastSeenAt;
    if (serverTimestamp == null) {
      throw StateError('Session document is missing server timestamp.');
    }
    return serverTimestamp.toDate();
  }

  @override
  Future<void> clearSession({required String uid}) async {
    final preferences = await SharedPreferences.getInstance();
    final localSessionId = preferences.getString(_localSessionIdKey);
    if (localSessionId == null || localSessionId.isEmpty) {
      return;
    }

    await FirestorePaths.sessions(
      _firestore,
      uid: uid,
    ).doc(localSessionId).set({
      'updatedAt': FieldValue.serverTimestamp(),
      'endedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await _syncActiveSessions(uid: uid);
    await preferences.remove(_localSessionIdKey);
  }

  @override
  Future<String?> getLocalSessionId() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getString(_localSessionIdKey);
  }

  Future<void> _upsertSessionDocument({
    required String uid,
    required String sessionId,
  }) async {
    final metadata = await _buildSessionMetadata();
    final session = UserSession(
      sessionId: sessionId,
      uid: uid,
      platform: metadata.platform,
      deviceLabel: metadata.deviceLabel,
      appVersion: metadata.appVersion,
      osVersion: metadata.osVersion,
      model: metadata.model,
    );

    await FirestorePaths.sessions(
      _firestore,
      uid: uid,
    ).doc(sessionId).set(session.toSessionUpdateMap(), SetOptions(merge: true));
  }

  Future<void> _syncActiveSessions({
    required String uid,
    String? preferredSessionId,
  }) async {
    final sessionsSnapshot = await FirestorePaths.sessions(
      _firestore,
      uid: uid,
    ).orderBy('updatedAt', descending: true).get();

    final activeSessions = sessionsSnapshot.docs
        .where((doc) => doc.data()['endedAt'] == null)
        .toList(growable: false);

    final keptSessions = activeSessions.take(_maxActiveSessions).toList();
    final overflowSessions = activeSessions.skip(_maxActiveSessions).toList();

    if (overflowSessions.isNotEmpty) {
      final batch = _firestore.batch();
      for (final doc in overflowSessions) {
        batch.set(doc.reference, {
          'updatedAt': FieldValue.serverTimestamp(),
          'endedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      await batch.commit();
    }

    final activeSessionIds = keptSessions.map((doc) => doc.id).toList();

    await FirestorePaths.userPrivate(_firestore).doc(uid).set({
      'activeSessionIds': activeSessionIds,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  String get _platformName => switch (defaultTargetPlatform) {
    TargetPlatform.iOS => 'ios',
    TargetPlatform.android => 'android',
    TargetPlatform.macOS => 'macos',
    TargetPlatform.windows => 'windows',
    TargetPlatform.linux => 'linux',
    TargetPlatform.fuchsia => 'fuchsia',
  };

  String get _deviceLabel => switch (defaultTargetPlatform) {
    TargetPlatform.iOS => 'iPhone',
    TargetPlatform.android => 'Android',
    TargetPlatform.macOS => 'Mac',
    TargetPlatform.windows => 'Windows PC',
    TargetPlatform.linux => 'Linux PC',
    TargetPlatform.fuchsia => 'Fuchsia device',
  };

  Future<_SessionMetadata> _buildSessionMetadata() async {
    final packageInfo = await PackageInfo.fromPlatform();
    final deviceInfo = DeviceInfoPlugin();
    final platform = _platformName;
    final fallbackLabel = _deviceLabel;

    if (kIsWeb) {
      return _SessionMetadata(
        platform: platform,
        deviceLabel: fallbackLabel,
        appVersion: '${packageInfo.version}+${packageInfo.buildNumber}',
        osVersion: 'web',
        model: 'Web browser',
      );
    }

    if (Platform.isIOS) {
      final iosInfo = await deviceInfo.iosInfo;
      return _SessionMetadata(
        platform: platform,
        deviceLabel: iosInfo.name,
        appVersion: '${packageInfo.version}+${packageInfo.buildNumber}',
        osVersion: '${iosInfo.systemName} ${iosInfo.systemVersion}',
        model: iosInfo.utsname.machine,
      );
    }

    if (Platform.isAndroid) {
      final androidInfo = await deviceInfo.androidInfo;
      return _SessionMetadata(
        platform: platform,
        deviceLabel: androidInfo.device,
        appVersion: '${packageInfo.version}+${packageInfo.buildNumber}',
        osVersion: 'Android ${androidInfo.version.release}',
        model: '${androidInfo.manufacturer} ${androidInfo.model}'.trim(),
      );
    }

    return _SessionMetadata(
      platform: platform,
      deviceLabel: fallbackLabel,
      appVersion: '${packageInfo.version}+${packageInfo.buildNumber}',
      osVersion: Platform.operatingSystemVersion,
      model: fallbackLabel,
    );
  }
}

class _SessionMetadata {
  const _SessionMetadata({
    required this.platform,
    required this.deviceLabel,
    required this.appVersion,
    required this.osVersion,
    required this.model,
  });

  final String platform;
  final String deviceLabel;
  final String appVersion;
  final String osVersion;
  final String model;
}
