// import 'package:cloud_firestore/cloud_firestore.dart';

// import 'auth_service.dart';
// import 'firestore_paths.dart';
// import 'journal_iap_service.dart';

// abstract class SupportInquiryService {
//   Future<void> createIapPurchaseRecoveryFailedInquiry(
//     PendingJournalIapPurchase purchase,
//   );
// }

// class FirestoreSupportInquiryService implements SupportInquiryService {
//   FirestoreSupportInquiryService({
//     required AuthService authService,
//     FirebaseFirestore? firestore,
//   }) : _authService = authService,
//        _firestore = firestore ?? FirebaseFirestore.instance;

//   final AuthService _authService;
//   final FirebaseFirestore _firestore;

//   @override
//   Future<void> createIapPurchaseRecoveryFailedInquiry(
//     PendingJournalIapPurchase purchase,
//   ) async {
//     final user = _authService.currentUser;
//     if (user == null) return;

//     final inquiryRef = FirestorePaths.supportInquiries(_firestore)
//         .doc(purchase.entryId);

//     if (!purchase.supportInquiryCreated) {
//       await inquiryRef.set({
//         'inquiryId': inquiryRef.id,
//         'uid': user.uid,
//         'type': 'iap_purchase_recovery_failed',
//         'status': 'submitted',
//         'entryId': purchase.entryId,
//         'productId': purchase.productId,
//         'purchaseId': purchase.purchaseId,
//         'source': purchase.source,
//         'errorCode': purchase.lastErrorCode,
//         'retryCount': 0,
//         'startedAt': Timestamp.fromDate(purchase.startedAt),
//         'lastFailedAt': purchase.lastFailedAt == null
//             ? null
//             : Timestamp.fromDate(purchase.lastFailedAt!),
//         'createdAt': FieldValue.serverTimestamp(),
//         'updatedAt': FieldValue.serverTimestamp(),
//       });
//     } else {
//       await inquiryRef.update({
//         'retryCount': FieldValue.increment(1),
//         'errorCode': purchase.lastErrorCode,
//         'lastFailedAt': purchase.lastFailedAt == null
//             ? null
//             : Timestamp.fromDate(purchase.lastFailedAt!),
//         'updatedAt': FieldValue.serverTimestamp(),
//       });
//     }
//   }
// }
