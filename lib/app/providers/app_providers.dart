import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../config/app_feature_flags.dart';
import '../db/app_database.dart';
import '../models/app_runtime_config.dart';
import '../models/journal_comment.dart';
import '../models/journal_entry.dart';
import '../models/journal_reaction.dart';
import '../models/user_profile.dart';
import '../services/app_flow_service.dart';
import '../services/app_link_service.dart';
import '../services/account_management_service.dart';
import '../services/auth_service.dart';
import '../services/firestore_paths.dart';
import '../services/fcm_service.dart';
import '../services/first_journal_tutorial_service.dart';
import '../services/gratitude_sharing_service.dart';
import '../services/image_upload_service.dart';
import '../services/invite_code_service.dart';
import '../services/invite_request_service.dart';
import '../services/ai_journal_local_cache_service.dart';
import '../services/other_journal_local_cache_service.dart';
import '../services/self_journal_local_cache_service.dart';
import '../services/journal_comment_service.dart';
import '../services/journal_service.dart';
import '../services/last_viewed_public_entry_service.dart';
import '../services/public_journal_index_service.dart';
import '../services/dew_iap_service.dart';
import '../services/legal_document_service.dart';
import '../services/report_service.dart';
import '../services/reminder_settings_service.dart';
import '../services/account_status_service.dart';
import '../services/signup_service.dart';
import '../services/user_profile_service.dart';
import '../services/user_session_service.dart';
import '../services/viewed_entries_service.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// app_config/runtime mirror — 인증 후 부팅 시 1회 subscribe, 평생 watch.
/// 인증 안 된 상태에선 null stream (rule 이 isSignedIn() 임).
final appRuntimeConfigProvider = StreamProvider<AppRuntimeConfig?>((ref) {
  final user = ref.watch(authStateProvider).asData?.value;
  if (user == null) return Stream<AppRuntimeConfig?>.value(null);
  return FirestorePaths.appConfig(FirebaseFirestore.instance)
      .doc('runtime')
      .snapshots()
      .map((doc) => doc.exists ? AppRuntimeConfig.fromDocument(doc) : null);
});

/// 앱 빌드 번호 — 부팅 1회 read.
final currentBuildNumberProvider = FutureProvider<int>((ref) async {
  final info = await PackageInfo.fromPlatform();
  return int.tryParse(info.buildNumber) ?? 0;
});

/// 앱 버전 표시용 — "1.0.0 (42)" 형식.
final currentAppVersionLabelProvider = FutureProvider<String>((ref) async {
  final info = await PackageInfo.fromPlatform();
  return info.version;
});

/// 런타임 업데이트 상태 — runtime config + build number 로 derive.
/// `unknown` = config/build 아직 unresolved (로딩/에러), `none` = 최신,
/// `recommended` = dismissible 안내, `required` = 강제 업데이트.
enum AppUpdateStatus { unknown, none, recommended, required }

final appUpdateStatusProvider = Provider<AppUpdateStatus>((ref) {
  final config = ref.watch(appRuntimeConfigProvider).asData?.value;
  final build = ref.watch(currentBuildNumberProvider).asData?.value;
  if (config == null || build == null) return AppUpdateStatus.unknown;
  if (build < config.minRequiredBuild) return AppUpdateStatus.required;
  if (build < config.recommendedBuild) return AppUpdateStatus.recommended;
  return AppUpdateStatus.none;
});

final userSessionServiceProvider = Provider<UserSessionService>((ref) {
  return FirebaseUserSessionService(
    authService: ref.watch(authServiceProvider),
  );
});

final authServiceProvider = Provider<AuthService>((ref) {
  return FirebaseAuthService();
});

final imageUploadServiceProvider = Provider<ImageUploadService>((ref) {
  return FirebaseImageUploadService();
});

final fcmServiceProvider = Provider<FcmService>((ref) {
  return FirebaseFcmService();
});

final selfJournalLocalCacheServiceProvider =
    Provider<SelfJournalLocalCacheService>((ref) {
      return DriftSelfJournalLocalCacheService(
        authService: ref.watch(authServiceProvider),
        appDatabase: ref.watch(appDatabaseProvider),
      );
    });

final aiJournalLocalCacheServiceProvider = Provider<AiJournalLocalCacheService>(
  (ref) {
    return DriftAiJournalLocalCacheService(
      appDatabase: ref.watch(appDatabaseProvider),
    );
  },
);

final otherJournalLocalCacheServiceProvider =
    Provider<OtherJournalLocalCacheService>((ref) {
      return DriftOtherJournalLocalCacheService(
        appDatabase: ref.watch(appDatabaseProvider),
      );
    });

final firstJournalTutorialServiceProvider =
    Provider<FirstJournalTutorialService>((ref) {
      return SharedPreferencesFirstJournalTutorialService(
        authService: ref.watch(authServiceProvider),
      );
    });

final signupServiceProvider = Provider<SignupService>((ref) {
  return FirebaseSignupService(
    authService: ref.watch(authServiceProvider),
    imageUploadService: ref.watch(imageUploadServiceProvider),
    inviteCodeService: ref.watch(inviteCodeServiceProvider),
    appDatabase: ref.watch(appDatabaseProvider),
  );
});

final accountManagementServiceProvider = Provider<AccountManagementService>((
  ref,
) {
  return FirebaseAccountManagementService(
    authService: ref.watch(authServiceProvider),
    gratitudeSharingService: ref.watch(gratitudeSharingServiceProvider),
    journalLocalCacheService: ref.watch(selfJournalLocalCacheServiceProvider),
  );
});

final inviteCodeServiceProvider = Provider<InviteCodeService>((ref) {
  return FirebaseInviteCodeService(authService: ref.watch(authServiceProvider));
});

final userProfileServiceProvider = Provider<UserProfileService>((ref) {
  final service = FirebaseUserProfileService(
    authService: ref.watch(authServiceProvider),
    appDatabase: ref.watch(appDatabaseProvider),
  );
  ref.onDispose(service.dispose);
  return service;
});

final journalServiceProvider = Provider<JournalService>((ref) {
  return FirebaseJournalService(
    authService: ref.watch(authServiceProvider),
    userProfileService: ref.watch(userProfileServiceProvider),
    journalLocalCacheService: ref.watch(selfJournalLocalCacheServiceProvider),
    aiJournalLocalCacheService: ref.watch(aiJournalLocalCacheServiceProvider),
    appDatabase: ref.watch(appDatabaseProvider),
    lastViewedPublicEntryService: ref.watch(
      lastViewedPublicEntryServiceProvider,
    ),
  );
});

final journalCommentServiceProvider = Provider<JournalCommentService>((ref) {
  return FirebaseJournalCommentService(
    authService: ref.watch(authServiceProvider),
    journalLocalCacheService: ref.watch(selfJournalLocalCacheServiceProvider),
  );
});

final lastViewedPublicEntryServiceProvider =
    Provider<LastViewedPublicEntryService>((ref) {
      return PrefsLastViewedPublicEntryService();
    });

final publicJournalIndexServiceProvider = Provider<PublicJournalIndexService>((
  ref,
) {
  return FirebasePublicJournalIndexService(
    appDatabase: ref.watch(appDatabaseProvider),
    lastViewedPublicEntryService: ref.watch(
      lastViewedPublicEntryServiceProvider,
    ),
  );
});

/// 공개 일기 인덱스 stream — drift watch. UI 가 reactive 하게 소비.
final publicJournalIndexStreamProvider =
    StreamProvider<List<PublicJournalIndexRow>>((ref) {
      return ref.watch(publicJournalIndexServiceProvider).watchIndex();
    });

final gratitudeSharingServiceProvider = Provider<GratitudeSharingService>((
  ref,
) {
  return FirebaseGratitudeSharingService(
    authService: ref.watch(authServiceProvider),
    appDatabase: ref.watch(appDatabaseProvider),
  );
});

final viewedEntriesServiceProvider = Provider<ViewedEntriesService>((ref) {
  return SharedPrefsViewedEntriesService();
});

final dewIapServiceProvider = Provider<DewIapService>((ref) {
  return DewIapService();
});

enum DewIapProgress { idle, confirming, waitingRetry, verifying }

class DewIapUiState {
  const DewIapUiState({this.progress = DewIapProgress.idle, this.message});

  final DewIapProgress progress;
  final String? message;

  bool get isInProgress => progress != DewIapProgress.idle;

  DewIapUiState copyWith({DewIapProgress? progress, String? message}) {
    return DewIapUiState(
      progress: progress ?? this.progress,
      message: message ?? this.message,
    );
  }

  static const idle = DewIapUiState();
}

final dewIapUiStateProvider = StateProvider<DewIapUiState>((ref) {
  return DewIapUiState.idle;
});

final dewIapProductsProvider = FutureProvider<List<ProductDetails>>((
  ref,
) async {
  final service = ref.watch(dewIapServiceProvider);
  final isAvailable = await service.isAvailable();
  if (!isAvailable) {
    debugPrint('dewIapProductsProvider: store unavailable');
    return const <ProductDetails>[];
  }
  try {
    final products = await service.queryProducts();
    debugPrint(
      'dewIapProductsProvider: loaded productIds=${products.map((value) => value.id).join(', ')}',
    );
    return products;
  } catch (error, stackTrace) {
    debugPrint('dewIapProductsProvider: load failed error=$error');
    debugPrintStack(stackTrace: stackTrace);
    rethrow;
  }
});

final reportServiceProvider = Provider<ReportService>((ref) {
  return FirestoreReportService(authService: ref.watch(authServiceProvider));
});

// final supportInquiryServiceProvider = Provider<SupportInquiryService>((ref) {
//   return FirestoreSupportInquiryService(
//     authService: ref.watch(authServiceProvider),
//   );
// });

final inviteRequestServiceProvider = Provider<InviteRequestService>((ref) {
  return FirestoreInviteRequestService(
    authService: ref.watch(authServiceProvider),
  );
});

final legalDocumentServiceProvider = Provider<LegalDocumentService>((ref) {
  return FirestoreLegalDocumentService();
});

final appFlowServiceProvider = Provider<AppFlowService>((ref) {
  return SessionBackedAppFlowService(
    authService: ref.watch(authServiceProvider),
    userSessionService: ref.watch(userSessionServiceProvider),
    accountStatusService: ref.watch(accountStatusServiceProvider),
    userProfileService: ref.watch(userProfileServiceProvider),
  );
});

final accountStatusServiceProvider = Provider<AccountStatusService>((ref) {
  return FirestoreAccountStatusService(
    authService: ref.watch(authServiceProvider),
    userProfileService: ref.watch(userProfileServiceProvider),
  );
});

final appLinkServiceProvider = Provider<AppLinkService>((ref) {
  return DefaultAppLinkService();
});

final reminderSettingsServiceProvider = Provider<ReminderSettingsService>((
  ref,
) {
  return PlatformReminderSettingsService();
});

final authAutoNavigationHoldProvider = StateProvider<bool>((ref) {
  return false;
});

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authServiceProvider).authStateChanges();
});

/// 본인 공개 프로필 — cache-first (SharedPreferences). 캐시 hit 시 Firestore
/// read 0. mutation (updateCurrentUserProfile) 시 캐시 같이 갱신되므로 별도
/// invalidate 불필요. 로그아웃 시 auth 가 prefs 키 클리어.
final currentUserPublicProfileProvider = FutureProvider<UserPublicProfile?>((
  ref,
) async {
  final authState = ref.watch(authStateProvider);
  final user = authState.asData?.value;
  if (user == null) return null;
  return ref.watch(userProfileServiceProvider).getSelfPublicProfile();
});

/// public 은 cache-first, private 은 stream — 변경 시 재결합.
final currentUserProfileProvider = StreamProvider<UserProfile?>((ref) {
  final authState = ref.watch(authStateProvider);
  final user = authState.asData?.value;
  if (user == null) {
    return Stream<UserProfile?>.value(null);
  }
  final publicAsync = ref.watch(currentUserPublicProfileProvider);
  final publicValue = publicAsync.asData?.value;
  if (publicValue == null) {
    // 로딩 중이거나 doc 없음.
    return publicAsync.isLoading
        ? const Stream<UserProfile?>.empty()
        : Stream<UserProfile?>.value(null);
  }
  return ref
      .watch(userProfileServiceProvider)
      .watchSelfPrivateProfile()
      .map(
        (private) => UserProfile(
          publicProfile: publicValue,
          privateProfile:
              private ?? UserPrivateProfile.fromDocument(null, uid: user.uid),
        ),
      );
});

/// 앱 세션 동안 캐싱 (autoDispose 아님). 한 번 get 으로 fetch 후 동일 uid 재진입 시
/// users 문서 재read 없이 cached 값 반환.
final publicProfileProvider = FutureProvider.family<UserPublicProfile?, String>(
  (ref, uid) {
    return ref.watch(userProfileServiceProvider).getPublicProfile(uid);
  },
);

/// Streams the signed-in user's dew balance (`user_dew/{uid}.balance`).
/// Returns 0 when the doc doesn't exist or no user is signed in.
final currentUserDewBalanceProvider = StreamProvider<int>((ref) {
  final user = ref.watch(authStateProvider).asData?.value;
  if (user == null) {
    return Stream<int>.value(0);
  }
  return FirestorePaths.userDew(
    FirebaseFirestore.instance,
  ).doc(user.uid).snapshots().map((snap) {
    if (!snap.exists) return 0;
    final raw = snap.data()?['balance'];
    if (raw is num) return raw.toInt();
    return 0;
  });
});

final currentUserPrivateProfileProvider = StreamProvider<UserPrivateProfile?>((
  ref,
) {
  final authState = ref.watch(authStateProvider);
  final user = authState.asData?.value;
  if (user == null) {
    return Stream<UserPrivateProfile?>.value(null);
  }
  return ref.watch(userProfileServiceProvider).watchSelfPrivateProfile();
});

enum JournalMutationKind { submitted, updated, deleted }

class JournalMutationEvent {
  const JournalMutationEvent({
    required this.kind,
    required this.entryId,
    this.entry,
  });

  final JournalMutationKind kind;
  final String entryId;
  // submitted/updated 시 갱신된 엔트리. deleted 일 땐 null.
  final JournalEntry? entry;
}

/// 오늘 일지의 최근 mutation 이벤트. write_screen 이 작성/수정/삭제 직후 세팅하고,
/// sharing 화면이 ref.listen 으로 로컬 entries 를 직접 갱신/제거하는 데 사용.
final lastJournalMutationProvider = StateProvider<JournalMutationEvent?>(
  (_) => null,
);

/// 오늘 사용자가 한 번이라도 mind 리액션을 남겼는지. true 면 sharing 카드
/// 하단의 marquee 안내를 더 이상 노출하지 않음. 디스크에 날짜 단위로 저장되어,
/// 자정이 지나면(다른 날) 다시 false 로 초기화되어 안내가 다시 노출됨.
final hasLeftMindTodayProvider = StateProvider<bool>((_) => false);

/// 오늘 일지 — cache-first. user_private 의 lastJournalWrittenAt 가 오늘이면
/// 작성된 상태, 캐시 miss 면 1회 Firestore fetch + 캐시 저장 (다중 기기 시나리오).
/// autoDispose — write_screen 떠나면 dispose, 재진입 시 재계산.
final todayJournalProvider = FutureProvider.autoDispose<JournalEntry?>((
  ref,
) async {
  final user = ref.watch(authStateProvider).asData?.value;
  if (user == null) return null;
  final privateProfile = ref
      .watch(currentUserPrivateProfileProvider)
      .asData
      ?.value;
  final today = DateTime.now();
  final todayDay = DateTime(today.year, today.month, today.day);
  final entryId = JournalEntry.buildId(uid: user.uid, writtenAt: today);
  final cache = ref.watch(selfJournalLocalCacheServiceProvider);

  // 캐시 우선.
  final cached = await cache.getEntry(entryId);
  if (cached != null) return cached;

  // 캐시 miss — user_private 의 lastJournalWrittenAt 가 오늘이면 다른 기기에서
  // 작성한 것일 수 있으므로 1회 fetch + 캐시 저장.
  final lastWrittenAt = privateProfile?.lastJournalWrittenAt;
  if (lastWrittenAt != null) {
    final lastDay = DateTime(
      lastWrittenAt.year,
      lastWrittenAt.month,
      lastWrittenAt.day,
    );
    if (lastDay == todayDay) {
      await ref
          .watch(journalServiceProvider)
          .syncEntryToLocalCache(entryId: entryId);
      return cache.getEntry(entryId);
    }
  }
  return null;
});

/// 감사방 동접 카운트 — 가벼운 broadcast (int 1개). 화면 활성 시만 구독.
final presenceCountProvider = StreamProvider.autoDispose<int>((ref) {
  return ref.watch(gratitudeSharingServiceProvider).watchPresenceCount();
});

/// 감사방 최근 접속자 10명 — 누적 변화량(|current count - baseline|) >= 10 시 재페치.
/// 그 외엔 캐시 유지. UI 는 그 안에서 rotation 표시.
final recentSessionsProvider =
    AsyncNotifierProvider.autoDispose<
      RecentSessionsNotifier,
      List<PresenceSessionInfo>
    >(RecentSessionsNotifier.new);

class RecentSessionsNotifier
    extends AutoDisposeAsyncNotifier<List<PresenceSessionInfo>> {
  int _baselineCount = 0;

  @override
  Future<List<PresenceSessionInfo>> build() async {
    ref.listen<AsyncValue<int>>(presenceCountProvider, (_, next) {
      final current = next.asData?.value;
      if (current == null) return;
      if ((current - _baselineCount).abs() >= 10) {
        _refresh();
      }
    });
    final sessions = await ref
        .read(gratitudeSharingServiceProvider)
        .fetchRecentSessions(limit: 10);
    _baselineCount = ref.read(presenceCountProvider).asData?.value ?? 0;
    return sessions;
  }

  Future<void> _refresh() async {
    final sessions = await ref
        .read(gratitudeSharingServiceProvider)
        .fetchRecentSessions(limit: 10);
    _baselineCount = ref.read(presenceCountProvider).asData?.value ?? 0;
    state = AsyncData(sessions);
  }
}

final entryReactionProvider =
    StreamProvider.family<Set<JournalReactionType>, String>((ref, entryId) {
      final user = ref.watch(authStateProvider).asData?.value;
      if (user == null) {
        return Stream<Set<JournalReactionType>>.value(
          const <JournalReactionType>{},
        );
      }
      return ref
          .watch(gratitudeSharingServiceProvider)
          .watchMyReactions(entryId: entryId);
    });

/// 프로필 화면 프리뷰용 — 월 인덱스 거슬러 누적해서 최소 3개. 전체 entry
/// JSON 스캔 없이 필요한 일자만 정확히 읽음. 한 월에 충분히 차면 그 월만
/// 로드, 부족하면 이전 월로 (빈 월 자동 건너뜀).
final latestLocalJournalEntriesProvider = StreamProvider<List<JournalEntry>>((
  ref,
) {
  return ref
      .watch(selfJournalLocalCacheServiceProvider)
      .watchEntriesAccumulatingForCount(3);
});

/// 작성된 월 목록(yyyy-MM) asc — 전체보기 화면 calendar 네비게이션 bounds 용.
/// autoDispose: 화면 진입할 때마다 최신 disk 상태 read.
final journalMonthsWithEntriesProvider =
    FutureProvider.autoDispose<List<DateTime>>((ref) async {
      return ref
          .watch(selfJournalLocalCacheServiceProvider)
          .getMonthsWithEntries();
    });

/// 본인 작성 일기 총 개수 — 쓰기 탭 (WriteScreen vs WriteNotebookScreen)
/// 분기 판정용. drift watch 라 새 entry 작성 시 자동 재 emit.
final selfEntryCountProvider = StreamProvider<int>((ref) {
  final user = ref.watch(authStateProvider).asData?.value;
  if (user == null) return Stream<int>.value(0);
  final db = ref.watch(appDatabaseProvider);
  return db.journalEntriesDao
      .watchByAuthor(user.uid)
      .map((rows) => rows.length);
});

/// 전체보기 화면용 — [month] 기준 최대 3개월(인접 non-empty 포함)의 entry.
final entriesForMonthWindowProvider = StreamProvider.autoDispose
    .family<List<JournalEntry>, DateTime>((ref, month) {
      return ref
          .watch(selfJournalLocalCacheServiceProvider)
          .watchEntriesForMonthWindow(month: month, maxMonths: 3);
    });

final localJournalCommentsProvider = StreamProvider.family
    .autoDispose<List<JournalComment>, String>((ref, entryId) {
      return ref
          .watch(selfJournalLocalCacheServiceProvider)
          .watchComments(entryId);
    });

final journalCommentsProvider = StreamProvider.family
    .autoDispose<List<JournalComment>, String>((ref, entryId) {
      return ref
          .watch(journalCommentServiceProvider)
          .watchComments(entryId: entryId);
    });

final publicJournalCommentsProvider = StreamProvider.family
    .autoDispose<List<JournalComment>, String>((ref, entryId) {
      return ref
          .watch(journalCommentServiceProvider)
          .watchPublicComments(entryId: entryId);
    });

final expiringTodayEntryProvider = StreamProvider<JournalEntry?>((ref) {
  final authState = ref.watch(authStateProvider);
  final user = authState.asData?.value;
  if (user == null) {
    return Stream<JournalEntry?>.value(null);
  }
  return ref
      .watch(journalServiceProvider)
      .watchExpiringTodayEntry(
        minContentLength: AppFeatureFlags.iapLongJournalThreshold,
      );
});
