import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gratefulday/app/widgets/ai_badge.dart';

import '../../l10n/app_supported_locale.dart';
import '../../l10n/country_display.dart';
import '../../l10n/l10n.dart';
import '../../models/user_public_profile.dart';
import '../../providers/app_providers.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ai_face_avatar.dart';
import '../../widgets/app_loading_overlay.dart';
import '../../widgets/app_network_image.dart';
import 'ai_journal_entries_screen.dart';

class PublicProfileScreen extends ConsumerStatefulWidget {
  const PublicProfileScreen({super.key, required this.uid});

  final String uid;

  @override
  ConsumerState<PublicProfileScreen> createState() =>
      _PublicProfileScreenState();
}

class _PublicProfileScreenState extends ConsumerState<PublicProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshAiProfileIfStale();
    });
  }

  Future<void> _refreshAiProfileIfStale() async {
    // runtime config 의 aiInfo[uid] 가 있어야 AI — profileUpdatedAt 비교.
    final runtime = ref.read(appRuntimeConfigProvider).asData?.value;
    final aiInfo = runtime?.aiInfo[widget.uid];
    final serverUpdatedAt = aiInfo?.profileUpdatedAt;
    if (serverUpdatedAt == null) return;
    final refreshed = await ref
        .read(userProfileServiceProvider)
        .refreshAiProfileIfStale(
          aiUid: widget.uid,
          serverUpdatedAt: serverUpdatedAt,
        );
    if (!mounted || !refreshed) return;
    // drift 갱신됐으니 Riverpod 의 in-memory provider 도 invalidate → rebuild.
    ref.invalidate(publicProfileProvider(widget.uid));
  }

  @override
  Widget build(BuildContext context) {
    final ref = this.ref;
    final profileAsync = ref.watch(publicProfileProvider(widget.uid));

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(context.l10n.publicProfileTitle),
      ),
      body: SafeArea(
        child: profileAsync.when(
          loading: () => const Center(
            child: AppLoadingIndicator(showProgressLabel: false),
          ),
          error: (error, stackTrace) => Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 24.w),
              child: Text(
                context.l10n.profileLoadFailed,
                textAlign: TextAlign.center,
              ),
            ),
          ),
          data: (profile) {
            if (profile == null) {
              return Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24.w),
                  child: Text(
                    context.l10n.profileEmptyMessage,
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }
            return _PublicProfileBody(profile: profile);
          },
        ),
      ),
    );
  }
}

class _PublicProfileBody extends ConsumerStatefulWidget {
  const _PublicProfileBody({required this.profile});

  final UserPublicProfile profile;

  @override
  ConsumerState<_PublicProfileBody> createState() => _PublicProfileBodyState();
}

class _PublicProfileBodyState extends ConsumerState<_PublicProfileBody> {
  final ScrollController _bioScrollController = ScrollController();
  // 스크롤 가능하고 하단이 아닐 때만 페이드 표시.
  bool _showBioFade = false;

  @override
  void initState() {
    super.initState();
    _bioScrollController.addListener(_updateBioFade);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateBioFade());
  }

  @override
  void dispose() {
    _bioScrollController.removeListener(_updateBioFade);
    _bioScrollController.dispose();
    super.dispose();
  }

  void _updateBioFade() {
    if (!_bioScrollController.hasClients) return;
    final position = _bioScrollController.position;
    final next = position.pixels < position.maxScrollExtent;
    if (next != _showBioFade) {
      setState(() => _showBioFade = next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    final displayInitial = profile.nickname.isNotEmpty
        ? profile.nickname.characters.first
        : '?';
    // 'WORLD' sentinel 이면 viewer 국가/앱 로케일 기준으로 폴백.
    // effectiveCountryCode 참고.
    final displayCode = effectiveCountryCode(
      context,
      profile.countryCode,
      viewerCountryCode: ref
          .watch(currentUserProfileProvider)
          .asData
          ?.value
          ?.countryCode,
    );
    final countryLabel = displayCode == null
        ? null
        : localizedCountryLabel(context, displayCode, includeFlagEmoji: true);
    // 앱 locale 에 맞는 언어별 bio 우선, 비어있으면 기본 bio 폴백.
    final localizedBio = pickByLocale(
      context,
      en: profile.bioUs,
      ko: profile.bioKr,
    );
    final bioText = (localizedBio?.trim().isNotEmpty ?? false)
        ? localizedBio!.trim()
        : profile.bio?.trim();
    final hasBio = bioText != null && bioText.isNotEmpty;

    return Column(
      children: [
        const SizedBox(height: 12),
        Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.w),
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(20.w, 20, 20.w, 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24.r),
                border: Border.all(color: AppColors.outline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      profile.isAI && parseAiStyle(profile.aiStyle) != null
                          ? AiFaceAvatar(
                              size: 88.r,
                              style: parseAiStyle(profile.aiStyle)!,
                            )
                          : profile.photoPath != null &&
                                profile.photoPath!.isNotEmpty
                          ? AppNetworkImage(
                              imagePath: profile.photoPath!,
                              width: 88.r,
                              height: 88.r,
                              isCircular: true,
                              errorChild: CircleAvatar(
                                radius: 44.r,
                                backgroundColor: AppColors.avatarBackground,
                                child: Text(
                                  displayInitial,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium
                                      ?.copyWith(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ),
                            )
                          : CircleAvatar(
                              radius: 44.r,
                              backgroundColor: AppColors.avatarBackground,
                              child: Text(
                                displayInitial,
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 1.w,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  profile.nickname,
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                if (profile.isAI) AiBadge(fontSize: 14.sp),
                              ],
                            ),
                            if (countryLabel != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                countryLabel,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyLarge
                                    ?.copyWith(color: AppColors.mutedText),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        context.l10n.profileBioLabel,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (profile.isAI)
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => AiJournalEntriesScreen(
                                  aiUid: profile.uid,
                                  aiNickname: profile.nickname,
                                ),
                              ),
                            );
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFF715E47),
                            padding: EdgeInsets.zero,
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            visualDensity: VisualDensity.compact,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(context.l10n.profileViewAiJournalsButton),
                              const SizedBox(width: 2),
                              const Icon(Icons.chevron_right_rounded, size: 16),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Flexible(
                    child: NotificationListener<ScrollMetricsNotification>(
                      onNotification: (_) {
                        WidgetsBinding.instance.addPostFrameCallback(
                          (_) => _updateBioFade(),
                        );
                        return false;
                      },
                      child: ShaderMask(
                        shaderCallback: (bounds) {
                          return LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: const [0.0, 0.85, 1.0],
                            colors: _showBioFade
                                ? const [
                                    Colors.black,
                                    Colors.black,
                                    Colors.transparent,
                                  ]
                                : const [
                                    Colors.black,
                                    Colors.black,
                                    Colors.black,
                                  ],
                          ).createShader(bounds);
                        },
                        blendMode: BlendMode.dstIn,
                        child: SingleChildScrollView(
                          controller: _bioScrollController,
                          child: Text(
                            hasBio ? bioText : context.l10n.profileBioEmpty,
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(
                                  color: hasBio
                                      ? AppColors.textPrimary
                                      : AppColors.mutedText,
                                  height: 1.5,
                                ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
