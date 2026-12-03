import 'package:cloud_firestore/cloud_firestore.dart';

class UserPublicProfile {
  const UserPublicProfile({
    required this.uid,
    required this.nickname,
    required this.countryCode,
    required this.photoPath,
    this.bio,
    this.bioUs,
    this.bioJp,
    this.bioKr,
    // AI 계정 전용 — 일반 계정은 user_private 의 journalWrittenCount 사용.
    this.journalWrittenCount = 0,
    this.isAI = false,
    this.aiStyle,
    this.lastJournalWrittenAt,
    this.createdAt,
    this.updatedAt,
  });

  final String uid;
  final String nickname;
  final String countryCode;
  final String? photoPath;
  final String? bio;
  // 언어별 자기소개 (현재 AI 계정에 주로 채워짐, 일반 계정은 null 가능).
  // viewer 의 언어/국가에 따라 bio 와 함께 선택하여 표시.
  final String? bioUs;
  final String? bioJp;
  final String? bioKr;

  /// AI 계정만 의미 있음 (users/{aiUid}.journalWrittenCount). 일반 계정은
  /// user_private 으로 옮겨졌으므로 여기선 항상 0.
  final int journalWrittenCount;
  final bool isAI;
  final String? aiStyle;

  /// AI 계정 전용 — 마지막으로 AI 가 일기 작성한 server timestamp.
  final DateTime? lastJournalWrittenAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory UserPublicProfile.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data() ?? <String, dynamic>{};
    return UserPublicProfile(
      uid: data['uid'] as String? ?? document.id,
      nickname: data['nickname'] as String? ?? '',
      countryCode: data['countryCode'] as String? ?? '',
      photoPath: data['photoPath'] as String?,
      bio: data['bio'] as String?,
      bioUs: data['bio_US'] as String?,
      bioJp: data['bio_JP'] as String?,
      bioKr: data['bio_KR'] as String?,
      journalWrittenCount: (data['journalWrittenCount'] as num?)?.toInt() ?? 0,
      isAI: data['isAI'] == true,
      aiStyle: data['aiStyle'] as String?,
      lastJournalWrittenAt: (data['lastJournalWrittenAt'] as Timestamp?)
          ?.toDate(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestoreMap() {
    return {
      'uid': uid,
      'nickname': nickname,
      'countryCode': countryCode,
      'photoPath': photoPath,
      'bio': bio,
      if (bioUs != null) 'bio_US': bioUs,
      if (bioJp != null) 'bio_JP': bioJp,
      if (bioKr != null) 'bio_KR': bioKr,
      // AI 계정만 의미 있음.
      if (isAI) 'journalWrittenCount': journalWrittenCount,
      if (isAI) 'isAI': true,
      if (aiStyle != null && aiStyle!.isNotEmpty) 'aiStyle': aiStyle,
      'updatedAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  /// JSON-encodable map for SharedPreferences caching. Dates as ISO strings.
  Map<String, dynamic> toLocalJson() {
    return {
      'uid': uid,
      'nickname': nickname,
      'countryCode': countryCode,
      'photoPath': photoPath,
      'bio': bio,
      'bio_US': bioUs,
      'bio_JP': bioJp,
      'bio_KR': bioKr,
      'journalWrittenCount': journalWrittenCount,
      'isAI': isAI,
      'aiStyle': aiStyle,
      'lastJournalWrittenAt': lastJournalWrittenAt?.toIso8601String(),
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  factory UserPublicProfile.fromLocalJson(Map<String, dynamic> json) {
    return UserPublicProfile(
      uid: json['uid'] as String? ?? '',
      nickname: json['nickname'] as String? ?? '',
      countryCode: json['countryCode'] as String? ?? '',
      photoPath: json['photoPath'] as String?,
      bio: json['bio'] as String?,
      bioUs: json['bio_US'] as String?,
      bioJp: json['bio_JP'] as String?,
      bioKr: json['bio_KR'] as String?,
      journalWrittenCount: (json['journalWrittenCount'] as num?)?.toInt() ?? 0,
      isAI: json['isAI'] == true,
      aiStyle: json['aiStyle'] as String?,
      lastJournalWrittenAt: json['lastJournalWrittenAt'] is String
          ? DateTime.tryParse(json['lastJournalWrittenAt'] as String)
          : null,
      createdAt: json['createdAt'] is String
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
      updatedAt: json['updatedAt'] is String
          ? DateTime.tryParse(json['updatedAt'] as String)
          : null,
    );
  }
}
