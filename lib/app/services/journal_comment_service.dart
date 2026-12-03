import 'package:characters/characters.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/journal_comment.dart';
import '../models/journal_entry.dart';
import 'auth_service.dart';
import 'firestore_paths.dart';
import 'self_journal_local_cache_service.dart';

class JournalCommentsPage {
  const JournalCommentsPage({
    required this.comments,
    required this.hasMore,
    this.lastDocument,
  });

  final List<JournalComment> comments;
  final bool hasMore;
  final DocumentSnapshot<Map<String, dynamic>>? lastDocument;
}

/// 공개 일기의 코멘트 CRUD + 스트림. 클라 UI 는 한동안 빠져있지만 다시 붙일 때
/// 바로 사용할 수 있게 별도 서비스로 보존.
abstract class JournalCommentService {
  Future<void> addComment({
    required String entryId,
    required String content,
    String? parentCommentId,
    String? mentionTargetCommentId,
    String? mentionTargetUid,
    String? mentionTargetNickname,
  });
  Future<void> editComment({
    required String entryId,
    required String commentId,
    required String content,
  });
  Future<void> deleteComment({
    required String entryId,
    required String commentId,
  });
  Future<JournalCommentsPage> fetchPublicCommentsPage({
    required String entryId,
    DocumentSnapshot<Map<String, dynamic>>? startAfterDocument,
    int limit = 20,
  });
  Stream<List<JournalComment>> watchComments({required String entryId});
  Stream<List<JournalComment>> watchPublicComments({required String entryId});
}

class FirebaseJournalCommentService implements JournalCommentService {
  static const int _maxCommentLength = 150;

  FirebaseJournalCommentService({
    required AuthService authService,
    required SelfJournalLocalCacheService journalLocalCacheService,
    FirebaseFirestore? firestore,
  }) : _authService = authService,
       _journalLocalCacheService = journalLocalCacheService,
       _firestore = firestore ?? FirebaseFirestore.instance;

  final AuthService _authService;
  final SelfJournalLocalCacheService _journalLocalCacheService;
  final FirebaseFirestore _firestore;

  @override
  Future<void> addComment({
    required String entryId,
    required String content,
    String? parentCommentId,
    String? mentionTargetCommentId,
    String? mentionTargetUid,
    String? mentionTargetNickname,
  }) async {
    final user = _authService.currentUser;
    if (user == null) {
      throw StateError('No authenticated user.');
    }

    final trimmedContent = content.trim();
    if (trimmedContent.isEmpty) {
      throw ArgumentError('Comment content must not be empty.');
    }
    if (trimmedContent.characters.length > _maxCommentLength) {
      throw ArgumentError(
        'Comment content must be $_maxCommentLength characters or fewer.',
      );
    }

    final entryRef = FirestorePaths.publicJournalEntries(
      _firestore,
    ).doc(entryId);
    final entrySnapshot = await entryRef.get();
    if (!entrySnapshot.exists) {
      throw StateError('Journal entry does not exist.');
    }

    final entry = JournalEntry.fromFirestore(entrySnapshot);
    if (entry.visibleUntil?.isAfter(DateTime.now()) != true) {
      throw StateError('Journal entry is no longer publicly visible.');
    }

    final commentRef = FirestorePaths.publicJournalComments(_firestore).doc();
    final userSnapshot = await FirestorePaths.users(
      _firestore,
    ).doc(user.uid).get();
    final userData = userSnapshot.data() ?? <String, dynamic>{};
    final comment = JournalComment.forCurrentUser(
      user: user,
      id: commentRef.id,
      entryId: entryId,
      authorNickname: userData['nickname'] as String? ?? '',
      authorProfilePath: userData['photoPath'] as String?,
      authorCountryCode: userData['countryCode'] as String? ?? '',
      content: trimmedContent,
      parentCommentId: parentCommentId,
      mentionTargetCommentId: mentionTargetCommentId,
      mentionTargetUid: mentionTargetUid,
      mentionTargetNickname: mentionTargetNickname,
    );

    final batch = _firestore.batch();

    batch.set(commentRef, comment.toFirestoreMap(), SetOptions(merge: true));
    batch.set(
      FirestorePaths.userPrivate(_firestore).doc(user.uid),
      {
        'replyWrittenCount': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    if (parentCommentId != null && parentCommentId.trim().isNotEmpty) {
      batch.update(
        FirestorePaths.publicJournalComments(_firestore).doc(parentCommentId),
        {'replyCount': FieldValue.increment(1)},
      );
    }

    await batch.commit();
  }

  @override
  Future<void> editComment({
    required String entryId,
    required String commentId,
    required String content,
  }) async {
    final user = _authService.currentUser;
    if (user == null) {
      throw StateError('No authenticated user.');
    }

    final trimmedContent = content.trim();
    if (trimmedContent.isEmpty) {
      throw ArgumentError('Comment content must not be empty.');
    }
    if (trimmedContent.characters.length > _maxCommentLength) {
      throw ArgumentError(
        'Comment content must be $_maxCommentLength characters or fewer.',
      );
    }

    final entryRef = FirestorePaths.publicJournalEntries(
      _firestore,
    ).doc(entryId);
    final entrySnapshot = await entryRef.get();
    if (!entrySnapshot.exists) {
      throw StateError('Journal entry does not exist.');
    }

    final entry = JournalEntry.fromFirestore(entrySnapshot);
    if (entry.visibleUntil?.isAfter(DateTime.now()) != true) {
      throw StateError('Journal entry is no longer publicly visible.');
    }

    final commentRef = FirestorePaths.publicJournalComments(
      _firestore,
    ).doc(commentId);
    final commentSnapshot = await commentRef.get();
    if (!commentSnapshot.exists) {
      throw StateError('Comment does not exist.');
    }

    final comment = JournalComment.fromFirestore(commentSnapshot);
    if (comment.authUid != user.uid) {
      throw StateError('Only the author can edit this comment.');
    }
    if (comment.isDeleted) {
      throw StateError('Deleted comments cannot be edited.');
    }

    await commentRef.update({
      'content': trimmedContent,
      'isEdited': true,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> deleteComment({
    required String entryId,
    required String commentId,
  }) async {
    final user = _authService.currentUser;
    if (user == null) {
      throw StateError('No authenticated user.');
    }

    final entryRef = FirestorePaths.publicJournalEntries(
      _firestore,
    ).doc(entryId);
    final entrySnapshot = await entryRef.get();
    if (!entrySnapshot.exists) {
      throw StateError('Journal entry does not exist.');
    }

    final entry = JournalEntry.fromFirestore(entrySnapshot);
    if (entry.visibleUntil?.isAfter(DateTime.now()) != true) {
      throw StateError('Journal entry is no longer publicly visible.');
    }

    final commentRef = FirestorePaths.publicJournalComments(
      _firestore,
    ).doc(commentId);
    final commentSnapshot = await commentRef.get();
    if (!commentSnapshot.exists) {
      throw StateError('Comment does not exist.');
    }

    final comment = JournalComment.fromFirestore(commentSnapshot);
    if (comment.authUid != user.uid) {
      throw StateError('Only the author can delete this comment.');
    }
    final hasMentionReference = await _hasMentionReference(
      entryId: entryId,
      commentId: comment.id,
    );
    if (comment.replyCount > 0 || hasMentionReference) {
      await commentRef.set({
        'isDeleted': true,
        'deletedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return;
    }

    final batch = _firestore.batch();
    batch.delete(commentRef);
    batch.set(
      FirestorePaths.userPrivate(_firestore).doc(user.uid),
      {
        'replyWrittenCount': FieldValue.increment(-1),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    if (comment.parentCommentId != null &&
        comment.parentCommentId!.isNotEmpty) {
      batch.update(
        FirestorePaths.publicJournalComments(
          _firestore,
        ).doc(comment.parentCommentId),
        {'replyCount': FieldValue.increment(-1)},
      );
    }

    await batch.commit();
  }

  Future<bool> _hasMentionReference({
    required String entryId,
    required String commentId,
  }) async {
    final snapshot = await FirestorePaths.publicJournalComments(_firestore)
        .where('entryId', isEqualTo: entryId)
        .where('mentionTargetCommentId', isEqualTo: commentId)
        .limit(1)
        .get();
    return snapshot.docs.isNotEmpty;
  }

  List<QueryDocumentSnapshot<Map<String, dynamic>>> _sortCommentDocuments(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
  ) {
    final sorted = List<QueryDocumentSnapshot<Map<String, dynamic>>>.from(
      documents,
    );
    sorted.sort((left, right) {
      final leftCreatedAt =
          (left.data()['createdAt'] as Timestamp?)?.toDate() ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final rightCreatedAt =
          (right.data()['createdAt'] as Timestamp?)?.toDate() ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final timeComparison = leftCreatedAt.compareTo(rightCreatedAt);
      if (timeComparison != 0) {
        return timeComparison;
      }
      return left.id.compareTo(right.id);
    });
    return sorted;
  }

  @override
  Future<JournalCommentsPage> fetchPublicCommentsPage({
    required String entryId,
    DocumentSnapshot<Map<String, dynamic>>? startAfterDocument,
    int limit = 20,
  }) async {
    final snapshot = await _firestore
        .collection(FirestorePaths.publicJournalCommentsCollection)
        .where('entryId', isEqualTo: entryId)
        .get();
    final orderedDocs = _sortCommentDocuments(snapshot.docs);
    final startIndex = startAfterDocument == null
        ? 0
        : orderedDocs.indexWhere((doc) => doc.id == startAfterDocument.id) + 1;
    final safeStartIndex = startIndex < 0 ? 0 : startIndex;
    final pageDocs = orderedDocs.skip(safeStartIndex).take(limit).toList();
    return JournalCommentsPage(
      comments: pageDocs
          .map(JournalComment.fromFirestore)
          .toList(growable: false),
      hasMore: safeStartIndex + pageDocs.length < orderedDocs.length,
      lastDocument: pageDocs.isEmpty ? startAfterDocument : pageDocs.last,
    );
  }

  @override
  Stream<List<JournalComment>> watchComments({required String entryId}) {
    return _firestore
        .collection(FirestorePaths.publicJournalCommentsCollection)
        .where('entryId', isEqualTo: entryId)
        .snapshots()
        .asyncMap((snapshot) async {
          final comments = _sortCommentDocuments(
            snapshot.docs,
          ).map(JournalComment.fromFirestore).toList(growable: false);
          try {
            await _journalLocalCacheService.saveComments(entryId, comments);
          } catch (error, stackTrace) {
            debugPrint(
              'JournalCommentService.watchComments: local cache sync failed for $entryId: $error',
            );
            debugPrintStack(stackTrace: stackTrace);
          }
          return comments;
        });
  }

  @override
  Stream<List<JournalComment>> watchPublicComments({required String entryId}) {
    return _firestore
        .collection(FirestorePaths.publicJournalCommentsCollection)
        .where('entryId', isEqualTo: entryId)
        .snapshots()
        .map((snapshot) {
          return _sortCommentDocuments(
            snapshot.docs,
          ).map(JournalComment.fromFirestore).toList(growable: false);
        });
  }
}
