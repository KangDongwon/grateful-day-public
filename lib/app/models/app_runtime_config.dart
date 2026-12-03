import 'package:cloud_firestore/cloud_firestore.dart';

/// app_config/runtime mirror. 앱 부팅 시 1회 subscribe — 앱 버전 게이트 + 향후
/// 다른 글로벌 런타임 정보를 묶어 fan-out.
class AppRuntimeConfig {
  const AppRuntimeConfig({
    required this.minRequiredBuild,
    required this.recommendedBuild,
    required this.androidStoreUrl,
    required this.iosStoreUrl,
    required this.aiInfo,
  });

  /// 강제 업데이트 임계값. 현재 buildNumber < min 이면 force update.
  final int minRequiredBuild;

  /// 권장 업데이트 임계값. 현재 buildNumber < recommended 이면 dismissible 안내.
  final int recommendedBuild;
  final String androidStoreUrl;
  final String iosStoreUrl;

  /// 현재 운용 중인 AI 계정 메타데이터. 키 = aiUid. 로컬 캐시된 AI 중 이 맵에
  /// 없는 uid 는 정리 대상.
  final Map<String, AppRuntimeAiProfile> aiInfo;

  factory AppRuntimeConfig.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data() ?? const <String, dynamic>{};
    final appVersion =
        (data['appVersion'] as Map?)?.cast<String, dynamic>() ??
        const <String, dynamic>{};
    final aiInfoRaw =
        (data['aiInfo'] as Map?)?.cast<String, dynamic>() ??
        const <String, dynamic>{};
    final aiInfo = <String, AppRuntimeAiProfile>{};
    aiInfoRaw.forEach((uid, value) {
      if (value is Map) {
        final map = Map<String, dynamic>.from(value);
        aiInfo[uid] = AppRuntimeAiProfile(
          profileUpdatedAt: (map['profileUpdatedAt'] as Timestamp?)?.toDate(),
          journalDatesUpdatedAt: (map['journalDatesUpdatedAt'] as Timestamp?)
              ?.toDate(),
        );
      }
    });
    return AppRuntimeConfig(
      minRequiredBuild: (appVersion['minRequiredBuild'] as num?)?.toInt() ?? 0,
      recommendedBuild: (appVersion['recommendedBuild'] as num?)?.toInt() ?? 0,
      androidStoreUrl: appVersion['androidStoreUrl'] as String? ?? '',
      iosStoreUrl: appVersion['iosStoreUrl'] as String? ?? '',
      aiInfo: aiInfo,
    );
  }
}

class AppRuntimeAiProfile {
  const AppRuntimeAiProfile({
    this.profileUpdatedAt,
    this.journalDatesUpdatedAt,
  });

  /// users doc 갱신 신호 (nickname/bio 등 프로필 데이터).
  final DateTime? profileUpdatedAt;

  /// journal_dates 서브컬렉션 갱신 신호. 앱은 이 값으로 dates 캐시 stale 판정.
  final DateTime? journalDatesUpdatedAt;
}
