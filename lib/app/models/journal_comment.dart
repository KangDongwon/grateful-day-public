import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class JournalComment {
  const JournalComment({
    required this.commentId, // comment document id
    required this.entryId, // journal entry id
    required this.authUid, // author auth uid
    required this.authorNickname, // author nickname snapshot
    required this.authorProfilePath, // author profile image URL snapshot
    required this.authorCountryCode, // author country code snapshot
    required this.content, // comment text
    this.parentCommentId, // parent comment id for replies
    this.mentionTargetCommentId, // directly mentioned comment id
    this.mentionTargetUid, // directly mentioned user uid
    this.mentionTargetNickname, // directly mentioned nickname snapshot
    this.isDeleted = false, // deleted state placeholder flag
    this.replyCount = 0, // reply count cache
    this.isReported = false,
    this.isEdited = false,
    this.deletedAt, // deleted time
    this.createdAt, // Firestore created time
    this.updatedAt, // Firestore updated time
  });

  final String commentId;
  final String entryId;
  final String authUid;
  final String authorNickname;
  final String? authorProfilePath;
  final String authorCountryCode;
  final String content;
  final String? parentCommentId;
  final String? mentionTargetCommentId;
  final String? mentionTargetUid;
  final String? mentionTargetNickname;
  final bool isDeleted;
  final int replyCount;
  final bool isReported;
  final bool isEdited;
  final DateTime? deletedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  String get id => commentId;

  bool get isReply =>
      parentCommentId != null && parentCommentId!.trim().isNotEmpty;
  bool get hasMention =>
      mentionTargetCommentId != null &&
      mentionTargetCommentId!.trim().isNotEmpty;

  factory JournalComment.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data() ?? <String, dynamic>{};
    return JournalComment(
      commentId:
          data['commentId'] as String? ?? data['id'] as String? ?? document.id,
      entryId: data['entryId'] as String? ?? '',
      authUid: data['authUid'] as String? ?? '',
      authorNickname: data['authorNickname'] as String? ?? '',
      authorProfilePath: data['authorProfilePath'] as String?,
      authorCountryCode: data['authorCountryCode'] as String? ?? '',
      content: data['content'] as String? ?? '',
      parentCommentId: data['parentCommentId'] as String?,
      mentionTargetCommentId: data['mentionTargetCommentId'] as String?,
      mentionTargetUid: data['mentionTargetUid'] as String?,
      mentionTargetNickname: data['mentionTargetNickname'] as String?,
      isDeleted: data['isDeleted'] as bool? ?? false,
      replyCount: (data['replyCount'] as num?)?.toInt() ?? 0,
      isReported: data['isReported'] == true,
      isEdited: data['isEdited'] as bool? ?? false,
      deletedAt: (data['deletedAt'] as Timestamp?)?.toDate(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  factory JournalComment.fromLocalMap(Map<String, dynamic> data) {
    return JournalComment(
      commentId: data['commentId'] as String? ?? data['id'] as String? ?? '',
      entryId: data['entryId'] as String? ?? '',
      authUid: '',
      authorNickname: data['authorNickname'] as String? ?? '',
      authorProfilePath: null,
      authorCountryCode: data['authorCountryCode'] as String? ?? '',
      content: data['content'] as String? ?? '',
      parentCommentId: data['parentCommentId'] as String?,
      mentionTargetCommentId: data['mentionTargetCommentId'] as String?,
      mentionTargetUid: data['mentionTargetUid'] as String?,
      mentionTargetNickname: data['mentionTargetNickname'] as String?,
      isDeleted: data['isDeleted'] as bool? ?? false,
      replyCount: (data['replyCount'] as num?)?.toInt() ?? 0,
      isReported: data['isReported'] as bool? ?? false,
      isEdited: data['isEdited'] as bool? ?? false,
      deletedAt: DateTime.tryParse(data['deletedAt'] as String? ?? ''),
      createdAt: DateTime.tryParse(data['createdAt'] as String? ?? ''),
      updatedAt: DateTime.tryParse(data['updatedAt'] as String? ?? ''),
    );
  }

  factory JournalComment.forCurrentUser({
    required User user,
    required String id,
    required String entryId,
    required String authorNickname,
    required String? authorProfilePath,
    required String authorCountryCode,
    required String content,
    String? parentCommentId,
    String? mentionTargetCommentId,
    String? mentionTargetUid,
    String? mentionTargetNickname,
  }) {
    return JournalComment(
      commentId: id,
      entryId: entryId,
      authUid: user.uid,
      authorNickname: authorNickname,
      authorProfilePath: authorProfilePath,
      authorCountryCode: authorCountryCode,
      content: content,
      parentCommentId: parentCommentId,
      mentionTargetCommentId: mentionTargetCommentId,
      mentionTargetUid: mentionTargetUid,
      mentionTargetNickname: mentionTargetNickname,
    );
  }

  Map<String, dynamic> toFirestoreMap() {
    return {
      'id': id,
      'commentId': commentId,
      'entryId': entryId,
      'authUid': authUid,
      'authorNickname': authorNickname,
      'authorProfilePath': authorProfilePath,
      'authorCountryCode': authorCountryCode,
      'content': content,
      'parentCommentId': parentCommentId,
      'mentionTargetCommentId': mentionTargetCommentId,
      'mentionTargetUid': mentionTargetUid,
      'mentionTargetNickname': mentionTargetNickname,
      'isDeleted': isDeleted,
      'replyCount': replyCount,
      'isReported': isReported,
      'isEdited': isEdited,
      'deletedAt': deletedAt == null ? null : Timestamp.fromDate(deletedAt!),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Map<String, dynamic> toFirestoreUpdateMap() {
    return {
      'content': content,
      'authorNickname': authorNickname,
      'authorProfilePath': authorProfilePath,
      'authorCountryCode': authorCountryCode,
      'parentCommentId': parentCommentId,
      'mentionTargetCommentId': mentionTargetCommentId,
      'mentionTargetUid': mentionTargetUid,
      'mentionTargetNickname': mentionTargetNickname,
      'isDeleted': isDeleted,
      'replyCount': replyCount,
      'isReported': isReported,
      'isEdited': isEdited,
      'deletedAt': deletedAt == null ? null : Timestamp.fromDate(deletedAt!),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Map<String, dynamic> toLocalMap() {
    return {
      'id': id,
      'commentId': commentId,
      'entryId': entryId,
      'authorNickname': authorNickname,
      'authorCountryCode': authorCountryCode,
      'content': content,
      'parentCommentId': parentCommentId,
      'mentionTargetCommentId': mentionTargetCommentId,
      'mentionTargetNickname': mentionTargetNickname,
      'isDeleted': isDeleted,
      'replyCount': replyCount,
      'isReported': isReported,
      'isEdited': isEdited,
      'deletedAt': deletedAt?.toIso8601String(),
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }
}
