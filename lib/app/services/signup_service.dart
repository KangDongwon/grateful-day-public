import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';

import '../db/app_database.dart';
import '../models/user_profile.dart';
import 'auth_service.dart';
import 'image_upload_service.dart';
import 'invite_code_service.dart';

class ProfileDocumentSaveException implements Exception {
  const ProfileDocumentSaveException({this.cause});

  final Object? cause;

  @override
  String toString() {
    return 'ProfileDocumentSaveException(cause: $cause)';
  }
}

abstract class SignupService {
  Future<void> completeProfile({
    required String inviteCode,
    required String nickname,
    required String countryCode,
    File? profileImage,
    ValueChanged<double>? onImageUploadProgress,
  });
}

class FirebaseSignupService implements SignupService {
  FirebaseSignupService({
    required AuthService authService,
    required ImageUploadService imageUploadService,
    required InviteCodeService inviteCodeService,
    required AppDatabase appDatabase,
  }) : _authService = authService,
       _imageUploadService = imageUploadService,
       _inviteCodeService = inviteCodeService,
       _db = appDatabase;

  final AuthService _authService;
  final ImageUploadService _imageUploadService;
  final InviteCodeService _inviteCodeService;
  final AppDatabase _db;

  @override
  Future<void> completeProfile({
    required String inviteCode,
    required String nickname,
    required String countryCode,
    File? profileImage,
    ValueChanged<double>? onImageUploadProgress,
  }) async {
    debugPrint(
      'SignupService.completeProfile: start nickname=$nickname countryCode=$countryCode',
    );
    final user = _authService.currentUser;
    if (user == null) {
      debugPrint('SignupService.completeProfile: no auth user');
      throw StateError('No authenticated user.');
    }

    final photoPath = profileImage == null
        ? null
        : await _uploadProfileImage(
            userId: user.uid,
            imageFile: profileImage,
            onProgress: onImageUploadProgress,
          );
    final profile = UserProfile.forCurrentUser(
      user: user,
      nickname: nickname,
      countryCode: countryCode,
      photoPath: photoPath,
      emailVerified: user.emailVerified,
    );

    try {
      await _inviteCodeService.completeSignup(
        user: user,
        profile: profile,
        inviteCode: inviteCode,
      );
    } catch (error, stackTrace) {
      debugPrint(
        'SignupService.completeProfile: signup completion failed: $error',
      );
      debugPrintStack(stackTrace: stackTrace);
      throw ProfileDocumentSaveException(cause: error);
    }
    debugPrint('SignupService.completeProfile: write success uid=${user.uid}');

    // 가입 성공 시 로컬 DB 에 프로필 미리 넣어둠. createdAt/updatedAt 의 서버
    // 타임스탬프는 모르므로 now 로 채우고, 이후 fetch 시 정확한 값으로 덮어씀.
    try {
      final now = DateTime.now();
      await _db.profilesDao.upsert(
        ProfilesCompanion(
          uid: Value(profile.uid),
          nickname: Value(profile.nickname),
          countryCode: Value(profile.countryCode),
          photoPath: Value(profile.photoPath),
          bio: Value(profile.bio),
          isAi: const Value(false),
          aiStyle: const Value(null),
          journalWrittenCount: const Value(0),
          createdAt: Value(now),
          updatedAt: Value(now),
          cachedAt: Value(now),
        ),
      );
    } catch (error, stackTrace) {
      // 로컬 캐시 쓰기 실패는 회원가입 자체를 막지 않음.
      debugPrint(
        'SignupService.completeProfile: local cache write failed: $error',
      );
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<String> _uploadProfileImage({
    required String userId,
    required File imageFile,
    ValueChanged<double>? onProgress,
  }) async {
    debugPrint(
      'SignupService.completeProfile: delegating profile image upload for user=$userId',
    );
    return _imageUploadService.uploadProfileImage(
      userId: userId,
      imageFile: imageFile,
      onProgress: onProgress,
    );
  }
}
