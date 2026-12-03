import 'package:cloud_firestore/cloud_firestore.dart';

enum InviteCodeStatus { active, used, expired, invalidated }

enum InviteCodeUsageType { signup, reactivation, privilegeRestore }

class InviteCode {
  const InviteCode({
    required this.inviteCodeId,
    required this.code,
    required this.creatorUid,
    required this.createdAt,
    required this.expiresAt,
    required this.status,
    this.usedByUid,
    this.usedAt,
    this.usageType,
  });

  final String inviteCodeId;
  final String code;
  final String creatorUid;
  final DateTime createdAt;
  final DateTime expiresAt;
  final InviteCodeStatus status;
  final String? usedByUid;
  final DateTime? usedAt;
  final InviteCodeUsageType? usageType;

  String get id => inviteCodeId;

  factory InviteCode.fromMap(Map<String, dynamic> data, {String? documentId}) {
    final usageTypeValue = data['usageType'] as String?;
    final createdAtValue = data['createdAt'];
    final expiresAtValue = data['expiresAt'];
    final usedAtValue = data['usedAt'];

    return InviteCode(
      inviteCodeId:
          data['inviteCodeId'] as String? ??
          documentId ??
          data['code'] as String? ??
          '',
      code: data['code'] as String? ?? documentId ?? '',
      creatorUid: data['creatorUid'] as String? ?? '',
      createdAt: _dateTimeFromValue(createdAtValue) ?? DateTime.now(),
      expiresAt: _dateTimeFromValue(expiresAtValue) ?? DateTime.now(),
      status: InviteCodeStatus.values.firstWhere(
        (value) => value.name == data['status'],
        orElse: () => InviteCodeStatus.invalidated,
      ),
      usedByUid: data['usedByUid'] as String?,
      usedAt: _dateTimeFromValue(usedAtValue),
      usageType: usageTypeValue == null
          ? null
          : InviteCodeUsageType.values.firstWhere(
              (value) => value.name == usageTypeValue,
              orElse: () => InviteCodeUsageType.signup,
            ),
    );
  }

  factory InviteCode.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    return InviteCode.fromMap(
      doc.data() ?? <String, dynamic>{},
      documentId: doc.id,
    );
  }

  static DateTime? _dateTimeFromValue(Object? value) {
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}
