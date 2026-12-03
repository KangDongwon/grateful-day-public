import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';

import 'auth_service.dart';
import 'cf_callable.dart';
import 'firestore_paths.dart';
import 'gratitude_sharing_service.dart';
import 'self_journal_local_cache_service.dart';

abstract class AccountManagementService {
  Future<bool> hasVisiblePublicJournalEntries();
  Future<void> requestCurrentAccountDeletion();
  Future<void> restoreCurrentDeletedAccount();
}

class AccountDeletionException implements Exception {
  const AccountDeletionException(this.code);

  final String code;

  @override
  String toString() => 'AccountDeletionException(code: $code)';
}

class FirebaseAccountManagementService implements AccountManagementService {
  FirebaseAccountManagementService({
    required AuthService authService,
    required GratitudeSharingService gratitudeSharingService,
    required SelfJournalLocalCacheService journalLocalCacheService,
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
  }) : _authService = authService,
       _gratitudeSharingService = gratitudeSharingService,
       _journalLocalCacheService = journalLocalCacheService,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _functions =
           functions ??
           FirebaseFunctions.instanceFor(region: 'asia-northeast3');

  final AuthService _authService;
  final GratitudeSharingService _gratitudeSharingService;
  final SelfJournalLocalCacheService _journalLocalCacheService;
  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;

  @override
  Future<bool> hasVisiblePublicJournalEntries() async {
    final user = _authService.currentUser;
    if (user == null) {
      throw StateError('No authenticated user.');
    }

    final snapshot = await FirestorePaths.publicJournalEntries(_firestore)
        .where('authUid', isEqualTo: user.uid)
        .where(
          'visibleUntil',
          isGreaterThan: Timestamp.fromDate(DateTime.now()),
        )
        .limit(1)
        .get();
    return snapshot.docs.isNotEmpty;
  }

  @override
  Future<void> requestCurrentAccountDeletion() async {
    final user = _authService.currentUser;
    if (user == null) {
      throw StateError('No authenticated user.');
    }

    try {
      await _functions.callableWithDebugFlag('requestAccountDeletion').call();
    } on FirebaseFunctionsException catch (error) {
      final details = error.details;
      final code = details is Map<String, dynamic>
          ? details['code'] as String?
          : null;
      throw AccountDeletionException(code ?? error.code);
    }

    await _journalLocalCacheService.clearCurrentUserCache();
    try {
      await _gratitudeSharingService.clearPresenceSession();
    } catch (_) {
      // Best-effort cleanup: account deletion should still complete sign-out.
    }
    await _authService.signOut();
  }

  @override
  Future<void> restoreCurrentDeletedAccount() async {
    final user = _authService.currentUser;
    if (user == null) {
      throw StateError('No authenticated user.');
    }

    try {
      debugPrint(
        'AccountManagementService.restoreCurrentDeletedAccount: calling restoreRequestedAccount uid=${user.uid} useDebugCollections=$kDebugMode',
      );
      final result = await _functions
          .callableWithDebugFlag('restoreRequestedAccount')
          .call();
      debugPrint(
        'AccountManagementService.restoreCurrentDeletedAccount: success data=${result.data}',
      );
    } on FirebaseFunctionsException catch (error) {
      final details = error.details;
      debugPrint(
        'AccountManagementService.restoreCurrentDeletedAccount: FirebaseFunctionsException code=${error.code} message=${error.message} details=$details',
      );
      final code = details is Map<String, dynamic>
          ? details['code'] as String?
          : null;
      throw AccountDeletionException(code ?? error.code);
    } catch (error, stackTrace) {
      debugPrint(
        'AccountManagementService.restoreCurrentDeletedAccount: unexpected error=$error',
      );
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }
}
