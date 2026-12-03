import 'package:cloud_firestore/cloud_firestore.dart';

import 'auth_service.dart';
import 'firestore_paths.dart';

class InviteRequestException implements Exception {
  const InviteRequestException(this.code);

  final String code;

  @override
  String toString() => 'InviteRequestException(code: $code)';
}

abstract class InviteRequestService {
  Future<void> createInviteRequest({
    required String email,
    required String introduction,
    required String reason,
  });
}

class FirestoreInviteRequestService implements InviteRequestService {
  FirestoreInviteRequestService({
    required AuthService authService,
    FirebaseFirestore? firestore,
  }) : _authService = authService,
       _firestore = firestore ?? FirebaseFirestore.instance;

  final AuthService _authService;
  final FirebaseFirestore _firestore;

  @override
  Future<void> createInviteRequest({
    required String email,
    required String introduction,
    required String reason,
  }) async {
    final user = _authService.currentUser;
    if (user == null) {
      throw StateError('Invite request requires an authenticated user.');
    }

    final inviteRequestRef = FirestorePaths.inviteRequests(
      _firestore,
    ).doc(user.uid);
    try {
      await inviteRequestRef.set({
        'requestId': inviteRequestRef.id,
        'uid': user.uid,
        'isAnonymousUser': user.isAnonymous,
        'email': email.trim(),
        'introduction': introduction.trim(),
        'reason': reason.trim(),
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied') {
        throw const InviteRequestException('already_requested');
      }
      rethrow;
    }
  }
}
