import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_paths.dart';

enum LegalDocumentType { termsOfService, privacyPolicy }

abstract class LegalDocumentService {
  Future<String?> getDocumentUrl({
    required LegalDocumentType type,
    required String languageCode,
  });
}

class FirestoreLegalDocumentService implements LegalDocumentService {
  FirestoreLegalDocumentService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  @override
  Future<String?> getDocumentUrl({
    required LegalDocumentType type,
    required String languageCode,
  }) async {
    final snapshot = await FirestorePaths.appConfig(
      _firestore,
    ).doc('legal_documents').get();
    if (!snapshot.exists) {
      return null;
    }

    final data = snapshot.data() ?? <String, dynamic>{};
    final key = switch (type) {
      LegalDocumentType.termsOfService => 'termsOfServiceUrls',
      LegalDocumentType.privacyPolicy => 'privacyPolicyUrls',
    };

    final urls = data[key];
    if (urls is! Map) {
      return null;
    }

    final normalizedLanguageCode = languageCode.trim().toLowerCase();
    final resolvedUrl = urls[normalizedLanguageCode];
    if (resolvedUrl is String && resolvedUrl.trim().isNotEmpty) {
      return resolvedUrl.trim();
    }

    final fallbackUrl = urls['en'];
    if (fallbackUrl is String && fallbackUrl.trim().isNotEmpty) {
      return fallbackUrl.trim();
    }

    return null;
  }
}
