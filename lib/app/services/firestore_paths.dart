import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class FirestorePaths {
  FirestorePaths._();

  static String _withDebugPrefix(String base) {
    return kDebugMode ? 'zDebug_$base' : base;
  }

  static String get usersCollection => _withDebugPrefix('users');
  static String get userPrivateCollection => _withDebugPrefix('user_private');

  static String get publicJournalEntriesCollection =>
      _withDebugPrefix('public_journal_entries');
  static String get publicJournalCommentsCollection =>
      _withDebugPrefix('public_journal_comments');
  static String get reactionsCollection => _withDebugPrefix('reactions');
  // 사용자별 하위 컬렉션. 디버그/프로덕션 구분은 상위 컬렉션에서 처리.
  static String get archiveJournalEntriesCollection =>
      'archive_journal_entries';

  static String get sessionsCollection => 'sessions';
  static String get fcmsCollection => 'fcms';
  static String get inviteCodesCollection => _withDebugPrefix('invite_codes');
  static String get inviteHistoriesCollection =>
      _withDebugPrefix('invite_histories');
  static String get accountEventsCollection =>
      _withDebugPrefix('account_events');
  static String get appConfigCollection => 'app_config';
  // app_config 컬렉션 내부 doc id. 컬렉션 자체는 debug/prod 공유 —
  // 특정 doc 만 debug prefix 로 분리 (CF 도 동일 규칙으로 write).
  static String get publicJournalIndexesDocId =>
      _withDebugPrefix('public_journal_indexes');
  static String get reportsCollection => _withDebugPrefix('reports');
  static String get supportInquiriesCollection =>
      _withDebugPrefix('support_inquiries');
  static String get inviteRequestsCollection =>
      _withDebugPrefix('invite_requests');
  static String get userDewCollection => _withDebugPrefix('user_dew');

  static CollectionReference<Map<String, dynamic>> users(
    FirebaseFirestore firestore,
  ) => firestore.collection(usersCollection);

  static CollectionReference<Map<String, dynamic>> userPrivate(
    FirebaseFirestore firestore,
  ) => firestore.collection(userPrivateCollection);

  static CollectionReference<Map<String, dynamic>> publicJournalEntries(
    FirebaseFirestore firestore,
  ) => firestore.collection(publicJournalEntriesCollection);

  static CollectionReference<Map<String, dynamic>> publicJournalComments(
    FirebaseFirestore firestore,
  ) => firestore.collection(publicJournalCommentsCollection);

  static CollectionReference<Map<String, dynamic>> reactions(
    FirebaseFirestore firestore,
  ) => firestore.collection(reactionsCollection);

  /// reactions/{reactionId} 의 composite ID 규칙.
  static String reactionDocId({required String entryId, required String uid}) =>
      '${entryId}_$uid';

  // AI 계정 일지: users/{uid}/archive_journal_entries
  // 일반 계정 일지: user_private/{uid}/archive_journal_entries
  static CollectionReference<Map<String, dynamic>> archiveJournalEntries(
    FirebaseFirestore firestore, {
    required String uid,
    required bool isAi,
  }) {
    final parent = isAi ? users(firestore) : userPrivate(firestore);
    return parent.doc(uid).collection(archiveJournalEntriesCollection);
  }

  static CollectionReference<Map<String, dynamic>> sessions(
    FirebaseFirestore firestore, {
    required String uid,
  }) => userPrivate(firestore).doc(uid).collection(sessionsCollection);

  static CollectionReference<Map<String, dynamic>> fcms(
    FirebaseFirestore firestore, {
    required String uid,
  }) => userPrivate(firestore).doc(uid).collection(fcmsCollection);

  static CollectionReference<Map<String, dynamic>> inviteCodes(
    FirebaseFirestore firestore,
  ) => firestore.collection(inviteCodesCollection);

  static CollectionReference<Map<String, dynamic>> inviteHistories(
    FirebaseFirestore firestore,
  ) => firestore.collection(inviteHistoriesCollection);

  static CollectionReference<Map<String, dynamic>> accountEvents(
    FirebaseFirestore firestore,
  ) => firestore.collection(accountEventsCollection);

  static CollectionReference<Map<String, dynamic>> appConfig(
    FirebaseFirestore firestore,
  ) => firestore.collection(appConfigCollection);

  static CollectionReference<Map<String, dynamic>> reports(
    FirebaseFirestore firestore,
  ) => firestore.collection(reportsCollection);

  static CollectionReference<Map<String, dynamic>> supportInquiries(
    FirebaseFirestore firestore,
  ) => firestore.collection(supportInquiriesCollection);

  static CollectionReference<Map<String, dynamic>> inviteRequests(
    FirebaseFirestore firestore,
  ) => firestore.collection(inviteRequestsCollection);

  static CollectionReference<Map<String, dynamic>> userDew(
    FirebaseFirestore firestore,
  ) => firestore.collection(userDewCollection);
}
