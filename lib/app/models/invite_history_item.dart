import 'package:cloud_firestore/cloud_firestore.dart';

class InviteHistoryItem {
  const InviteHistoryItem({
    required this.historyId,
    required this.type,
    required this.inviteCode,
    required this.sourceUid,
    required this.targetUid,
    required this.createdAt,
    required this.targetStatus,
  });

  final String historyId;
  final String type;
  final String inviteCode;
  final String sourceUid;
  final String targetUid;
  final DateTime createdAt;
  final String targetStatus;

  String get id => historyId;

  factory InviteHistoryItem.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return InviteHistoryItem(
      historyId: data['historyId'] as String? ?? doc.id,
      type: data['type'] as String? ?? '',
      inviteCode: data['inviteCode'] as String? ?? '',
      sourceUid: data['sourceUid'] as String? ?? '',
      targetUid: data['targetUid'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      targetStatus: data['targetStatus'] as String? ?? 'active',
    );
  }
}
