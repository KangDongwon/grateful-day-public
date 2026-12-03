import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

class ProfileImageUploadException implements Exception {
  const ProfileImageUploadException({this.cause});

  final Object? cause;

  @override
  String toString() {
    return 'ProfileImageUploadException(cause: $cause)';
  }
}

abstract class ImageUploadService {
  Future<String> uploadProfileImage({
    required String userId,
    required File imageFile,
    ValueChanged<double>? onProgress,
  });
}

class FirebaseImageUploadService implements ImageUploadService {
  FirebaseImageUploadService({FirebaseStorage? storage})
    : _storage = storage ?? FirebaseStorage.instance;

  final FirebaseStorage _storage;

  @override
  Future<String> uploadProfileImage({
    required String userId,
    required File imageFile,
    ValueChanged<double>? onProgress,
  }) async {
    final extension = imageFile.path.split('.').last.toLowerCase();
    final normalizedExtension = extension.isEmpty ? 'jpg' : extension;
    final fileName = 'profile-image.$normalizedExtension';
    final reference = _storage.ref().child('profile_images/$userId/$fileName');
    debugPrint(
      'ImageUploadService.uploadProfileImage: path=${imageFile.path} destination=${reference.fullPath}',
    );
    final metadata = SettableMetadata(
      contentType: _contentTypeForExtension(normalizedExtension),
    );
    onProgress?.call(0);
    final uploadTask = reference.putFile(imageFile, metadata);
    final subscription = uploadTask.snapshotEvents.listen(
      (snapshot) {
        final totalBytes = snapshot.totalBytes;
        if (totalBytes <= 0) return;
        onProgress?.call(snapshot.bytesTransferred / totalBytes);
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('ImageUploadService.snapshotEvents failed: $error');
        debugPrintStack(stackTrace: stackTrace);
      },
      cancelOnError: true,
    );
    try {
      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();
      onProgress?.call(1);
      debugPrint(
        'ImageUploadService.uploadProfileImage: success url=$downloadUrl',
      );
      return downloadUrl;
    } catch (error, stackTrace) {
      debugPrint('ImageUploadService.uploadProfileImage failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      throw ProfileImageUploadException(cause: error);
    } finally {
      await subscription.cancel();
    }
  }

  String _contentTypeForExtension(String extension) {
    return switch (extension) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'heic' || 'heif' => 'image/heic',
      _ => 'image/jpeg',
    };
  }
}
