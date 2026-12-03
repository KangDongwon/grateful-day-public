import 'package:cloud_firestore/cloud_firestore.dart';

class UserSession {
  const UserSession({
    required this.sessionId,
    required this.uid,
    required this.platform,
    required this.deviceLabel,
    required this.appVersion,
    required this.osVersion,
    required this.model,
    this.startedAt,
    this.lastSeenAt,
    this.endedAt,
  });

  final String sessionId;
  final String uid;
  final String platform;
  final String deviceLabel;
  final String appVersion;
  final String osVersion;
  final String model;
  final DateTime? startedAt;
  final DateTime? lastSeenAt;
  final DateTime? endedAt;

  DateTime? get createdAt => startedAt;
  DateTime? get updatedAt => lastSeenAt;

  Map<String, dynamic> toFirestoreMap() {
    return {
      'sessionId': sessionId,
      'uid': uid,
      'platform': platform,
      'deviceLabel': deviceLabel,
      'appVersion': appVersion,
      'osVersion': osVersion,
      'model': model,
      'startedAt': startedAt == null
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(startedAt!),
      'lastSeenAt': lastSeenAt == null
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(lastSeenAt!),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'endedAt': endedAt != null ? Timestamp.fromDate(endedAt!) : null,
    };
  }

  Map<String, dynamic> toSessionUpdateMap() {
    return {
      'sessionId': sessionId,
      'uid': uid,
      'platform': platform,
      'deviceLabel': deviceLabel,
      'appVersion': appVersion,
      'osVersion': osVersion,
      'model': model,
      'lastSeenAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
