import 'package:cloud_firestore/cloud_firestore.dart';

import 'auth_service.dart';
import 'firestore_paths.dart';

abstract class ReportService {
  Future<void> reportJournalEntry({
    required String entryId,
    required String reason,
  });

  Future<void> reportComment({
    required String entryId,
    required String commentId,
    required String reason,
  });
}

class FirestoreReportService implements ReportService {
  FirestoreReportService({
    required AuthService authService,
    FirebaseFirestore? firestore,
  }) : _authService = authService,
       _firestore = firestore ?? FirebaseFirestore.instance;

  final AuthService _authService;
  final FirebaseFirestore _firestore;

  @override
  Future<void> reportJournalEntry({
    required String entryId,
    required String reason,
  }) async {
    final user = _authService.currentUser;
    if (user == null) {
      throw StateError('No authenticated user.');
    }

    final trimmedReason = reason.trim();
    if (trimmedReason.isEmpty) {
      throw ArgumentError('Report reason must not be empty.');
    }

    final reportRef = FirestorePaths.reports(_firestore).doc();
    final entryRef = FirestorePaths.publicJournalEntries(
      _firestore,
    ).doc(entryId);

    await _firestore.runTransaction((transaction) async {
      final entrySnapshot = await transaction.get(entryRef);
      if (!entrySnapshot.exists) {
        throw StateError('Journal entry does not exist.');
      }

      transaction.set(reportRef, {
        'reportId': reportRef.id,
        'reporterUid': user.uid,
        'targetType': 'journal_entry',
        'targetEntryId': entryId,
        'targetCommentId': null,
        'reason': trimmedReason,
        'status': 'submitted',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> reportComment({
    required String entryId,
    required String commentId,
    required String reason,
  }) async {
    final user = _authService.currentUser;
    if (user == null) {
      throw StateError('No authenticated user.');
    }

    final trimmedReason = reason.trim();
    if (trimmedReason.isEmpty) {
      throw ArgumentError('Report reason must not be empty.');
    }

    final reportRef = FirestorePaths.reports(_firestore).doc();
    final entryRef = FirestorePaths.publicJournalEntries(
      _firestore,
    ).doc(entryId);
    final commentRef = FirestorePaths.publicJournalComments(
      _firestore,
    ).doc(commentId);

    await _firestore.runTransaction((transaction) async {
      final entrySnapshot = await transaction.get(entryRef);
      if (!entrySnapshot.exists) {
        throw StateError('Journal entry does not exist.');
      }

      final commentSnapshot = await transaction.get(commentRef);
      if (!commentSnapshot.exists) {
        throw StateError('Comment does not exist.');
      }
      if ((commentSnapshot.data()?['entryId'] as String?) != entryId) {
        throw StateError('Comment does not belong to this journal entry.');
      }

      transaction.set(reportRef, {
        'reportId': reportRef.id,
        'reporterUid': user.uid,
        'targetType': 'comment',
        'targetEntryId': entryId,
        'targetCommentId': commentId,
        'reason': trimmedReason,
        'status': 'submitted',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
