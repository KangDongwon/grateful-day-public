import 'dart:ui' as ui;
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gratefulday/app/widgets/ai_badge.dart';

import '../../config/app_feature_flags.dart';
import '../../db/app_database.dart';
import '../../l10n/app_date_formatter.dart';
import '../../l10n/country_display.dart';
import '../../l10n/l10n.dart';
import '../../models/journal_entry.dart';
import '../../models/journal_reaction.dart';
import '../../models/journal_text_style_range.dart';
import '../../models/user_profile.dart';
import '../../providers/app_providers.dart';
import '../../services/gratitude_sharing_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ai_face_avatar.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/app_loading_overlay.dart';
import '../../widgets/app_network_image.dart';
import '../../widgets/platform_more_icon.dart';
import '../../widgets/report_bottom_sheet.dart';
import '../../widgets/styled_read_only_text_field.dart';
import 'public_profile_screen.dart';

// 화면 내부 위젯/엔트리 모델은 gratitude_sharing/ 하위에 part-of 로 분리.
// _GratitudeSharingScreenState 의 인덱스/페이지네이션 로직만 이 파일에 둠.
part 'gratitude_sharing/_entry_content_preview.dart';
part 'gratitude_sharing/_entry_feed_state.dart';
part 'gratitude_sharing/_guide_content_preview.dart';
part 'gratitude_sharing/_home_empty_state.dart';
part 'gratitude_sharing/_marquee_text.dart';
part 'gratitude_sharing/_mind_reaction_button.dart';
part 'gratitude_sharing/_presence_banner.dart';
part 'gratitude_sharing/_profile_avatar.dart';
part 'gratitude_sharing/_reading_cue.dart';
part 'gratitude_sharing/_sharing_card_frame.dart';
part 'gratitude_sharing/_sharing_entry_page.dart';
part 'gratitude_sharing/_sharing_guide_page.dart';
part 'gratitude_sharing/_sharing_page_item.dart';

class GratitudeSharingScreen extends ConsumerStatefulWidget {
  const GratitudeSharingScreen({super.key, this.isActive = true});

  // AppShell IndexedStack 하위라 initState 는 한 번만 돌아 TTL refresh 가
  // 앱 최초 진입 후로는 안 걸림. 탭 재활성화 시 ensureCached 재호출용 신호.
  final bool isActive;

  @override
  ConsumerState<GratitudeSharingScreen> createState() =>
      _GratitudeSharingScreenState();
}

class _GratitudeSharingScreenState
    extends ConsumerState<GratitudeSharingScreen> {
  static const _minReadingCueMs = 500;
  static const _maxReadingCueMs = 20000;
  static const _maxReadingCueLength = 500;

  final _EntryFeedState _allEntriesState = _EntryFeedState();
  final Set<String> _viewedPageIdsToday = <String>{};
  final Set<String> _viewedGuideIds = <String>{};
  late PageController _pageController;
  // 인덱스 snapshot — 첫 load 시 잡고 페이지네이션에 사용. 이후 drift watch
  // emit 이 들어오면 갱신.
  List<PublicJournalIndexRow> _indexRows = const <PublicJournalIndexRow>[];
  int _nextIndexCursor = 0;
  ProviderSubscription<AsyncValue<List<PublicJournalIndexRow>>>?
  _indexSubscription;
  Timer? _readingCueUnlockTimer;
  Timer? _nicknameRotationTimer;
  int _nicknameRotationIndex = 0;
  int _currentPageIndex = 0;
  // 첫 페치 시점의 entry 수 — 5개 미만이면 그 끝에 anchor 로 가이드 카드 1개
  // 고정 (entry 수 적을 때 끝 파워온 느낌 완화). 이후 추가 페치되어도 이 anchor
  // 는 이동 안 함 (가이드 위치 안정화). restore 경로는 firstFetch = pos+1 이
  // 보통 5 이상이라 anchor 자연 스킵 — 표준 5-step 간격이 이미 가이드 위치를
  // 채워주므로 문제 없음.
  int? _firstFetchEntryCount;
  // 세션마다 가이드 카드 순서 셔플. State lifetime 안에서는 안정.
  List<int>? _guideOrder;
  int _readingCueSeed = 1;
  String? _readingCuePageId;
  bool _isReadingCueLocked = false;
  String? _presenceStartedUid;
  // 카드를 넘긴 누적 횟수. threshold 초과 후 _maxEntrySwipesForHeader 회까지 단계적 축소.
  int _entrySwipeCount = 0;
  // 이 횟수까지는 헤더 축소 없이 그대로 유지.
  static const int _entrySwipeThreshold = 3;
  // threshold 초과 후 헤더가 완전히 숨기까지의 추가 스와이프 횟수.
  static const int _maxEntrySwipesForHeader = 5;
  // jumpToPage / animateToPage 등 프로그램에 의한 페이지 변경 동안 true.
  // 사용자가 직접 스와이프 한 게 아니므로 _entrySwipeCount 증가 시키지 않음.
  bool _isProgrammaticPageChange = false;

  void _resetHeaderCollapse() {
    if (_entrySwipeCount == 0) return;
    setState(() => _entrySwipeCount = 0);
  }

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.89);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_loadViewedToday());
      unawaited(_loadInitial());
    });
    // 다른 접속자 nickname 5초마다 rotation — fetch 없이 다양한 이름 노출.
    _nicknameRotationTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) return;
      setState(() => _nicknameRotationIndex++);
    });
    // drift publicJournalIndexes watch — 본인 작성/외부 변경 모두 reactive 반영.
    _indexSubscription = ref
        .listenManual<AsyncValue<List<PublicJournalIndexRow>>>(
          publicJournalIndexStreamProvider,
          (previous, next) {
            final newRows = next.asData?.value;
            if (newRows == null) return;
            unawaited(_onIndexStreamChanged(newRows));
          },
        );
  }

  @override
  void didUpdateWidget(covariant GratitudeSharingScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 비활성 → 활성 전이 시 ensureCached 재호출 — TTL 안이면 자체적으로 skip.
    // TTL 만료 시 fetch + replaceAll → drift watch 가 emit → _onIndexStreamChanged
    // 가 UI 반영. 로딩 UI flash 없이 자연 갱신.
    if (!oldWidget.isActive && widget.isActive) {
      unawaited(ref.read(publicJournalIndexServiceProvider).ensureCached());
    }
  }

  @override
  void dispose() {
    _indexSubscription?.close();
    _readingCueUnlockTimer?.cancel();
    _nicknameRotationTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadViewedToday() async {
    final service = ref.read(viewedEntriesServiceProvider);
    final viewed = await service.loadViewedToday();
    final guides = await service.loadViewedGuides();
    final mindLeftToday = await service.hasLeftMindToday();
    if (!mounted) return;
    setState(() {
      _viewedPageIdsToday
        ..clear()
        ..addAll(viewed);
      _viewedGuideIds
        ..clear()
        ..addAll(guides);
    });
    if (mindLeftToday) {
      ref.read(hasLeftMindTodayProvider.notifier).state = true;
    }
  }

  Future<void> _loadInitial() async {
    final entryState = _allEntriesState;
    final isFirstLoad = !entryState.hasLoaded;
    debugPrint(
      'GratitudeSharingScreen._loadInitial: start isFirstLoad=$isFirstLoad',
    );
    setState(() {
      entryState.isInitialLoading = isFirstLoad;
      entryState.loadError = null;
      if (isFirstLoad) {
        entryState.reset();
      }
      _indexRows = const <PublicJournalIndexRow>[];
      _nextIndexCursor = 0;
    });

    try {
      // ensureCached 가 끝나야 drift 가 병합된 새 인덱스 상태가 됨 — race 방지.
      await ref.read(publicJournalIndexServiceProvider).ensureCached();
      if (!mounted) return;
      final indexRows = await ref.read(publicJournalIndexStreamProvider.future);
      if (!mounted) return;
      _indexRows = indexRows;
      _nextIndexCursor = 0;

      // 복원: lastViewedEntryId 가 있고 _indexRows 안에 있으면 그 위치까지
      // 벌크로 미리 로드해서 history 채우고 jumpToPage.
      final lastViewedEntryId = await ref
          .read(lastViewedPublicEntryServiceProvider)
          .load();
      var jumpTo = 0;
      List<JournalEntry> initialEntries;
      if (lastViewedEntryId != null) {
        final pos = _indexRows.indexWhere(
          (r) => r.entryId == lastViewedEntryId,
        );
        if (pos >= 0) {
          final restoreSlice = _indexRows.sublist(0, pos + 1);
          final restored = await ref
              .read(journalServiceProvider)
              .fetchPublicEntriesCachedFirst(
                entryIds: restoreSlice
                    .map((r) => r.entryId)
                    .toList(growable: false),
              );
          initialEntries = restored.whereType<JournalEntry>().toList(
            growable: false,
          );
          _nextIndexCursor = pos + 1;
          jumpTo = initialEntries.length - 1;
          if (jumpTo < 0) jumpTo = 0;
        } else {
          initialEntries = await _resolveNextIndexBatch();
        }
      } else {
        initialEntries = await _resolveNextIndexBatch();
      }
      if (!mounted) return;
      setState(() {
        entryState.entries
          ..clear()
          ..addAll(initialEntries);
        entryState.hasMore = _nextIndexCursor < _indexRows.length;
        entryState.hasLoaded = true;
      });
      debugPrint(
        'GratitudeSharingScreen._loadInitial: success entries=${initialEntries.length} total=${_indexRows.length} hasMore=${entryState.hasMore} jumpTo=$jumpTo',
      );
      // 마지막 본 위치로 복귀 (없으면 0).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_pageController.hasClients) return;
        final items = _orderedEntryItems(_allEntriesState.entries);
        final clamped = jumpTo.clamp(0, items.length - 1);
        _isProgrammaticPageChange = true;
        _pageController.jumpToPage(clamped);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _isProgrammaticPageChange = false;
        });
        if (_currentPageIndex != clamped) {
          setState(() => _currentPageIndex = clamped);
        }
      });
    } catch (error) {
      debugPrint(
        'GratitudeSharingScreen._loadInitial: failed to load feed: $error',
      );
      if (!mounted) return;
      setState(() {
        entryState.loadError = error;
      });
    } finally {
      if (mounted) {
        setState(() {
          entryState.isInitialLoading = false;
        });
      }
    }
  }

  /// 인덱스 snapshot 의 _nextIndexCursor 위치부터 entryId 들을 훑어 visibleUntil
  /// 지난 row 는 건너뛰고 최대 publicJournalFeedPageSize 개를 캐시 우선으로 resolve. 만료 skip 은
  /// 커서 진전엔 포함됨. Future.wait 가 reject 되면 (네트워크 에러 등) 커서를
  /// 진전시키지 않고 예외 그대로 전파 — 같은 배치 재시도 가능.
  Future<List<JournalEntry>> _resolveNextIndexBatch() async {
    if (_nextIndexCursor >= _indexRows.length) {
      return const <JournalEntry>[];
    }
    final now = DateTime.now();
    final selected = <PublicJournalIndexRow>[];
    var consumed = 0;
    while (selected.length < AppFeatureFlags.publicJournalFeedPageSize &&
        _nextIndexCursor + consumed < _indexRows.length) {
      final row = _indexRows[_nextIndexCursor + consumed];
      consumed++;
      final vu = row.visibleUntil;
      if (vu != null && !vu.isAfter(now)) {
        // 인덱스 상에선 만료 — fetch 건너뜀 (drift 인덱스 자체는 손 안 댐).
        continue;
      }
      selected.add(row);
    }
    if (selected.isEmpty) {
      // 살아있는 row 0 개여도 커서는 진전.
      _nextIndexCursor += consumed;
      return const <JournalEntry>[];
    }
    final service = ref.read(journalServiceProvider);
    final results = await Future.wait(
      selected.map(
        (row) => service.fetchPublicEntryCachedFirst(entryId: row.entryId),
      ),
    );
    // 성공한 경우에만 커서 진전 (만료 skip 분 포함).
    _nextIndexCursor += consumed;
    return results.whereType<JournalEntry>().toList(growable: false);
  }

  /// drift 인덱스 watch emit 처리 — _loadInitial 가 끝난 뒤부터 적용.
  /// added: entries 앞에 prepend (본인 작성/연장 등 즉시 보임).
  /// removed: entries 에서 제거.
  /// changed: 같은 entryId 의 updatedAt 이 더 신선해진 경우 (본인 수정 / AI
  /// 갱신 등). cached-first 로 다시 resolve 후 entries 안에서 swap.
  Future<void> _onIndexStreamChanged(
    List<PublicJournalIndexRow> newRows,
  ) async {
    if (!mounted) return;
    final entryState = _allEntriesState;
    if (!entryState.hasLoaded) return;

    final oldRowsById = <String, PublicJournalIndexRow>{
      for (final r in _indexRows) r.entryId: r,
    };
    final newRowsById = <String, PublicJournalIndexRow>{
      for (final r in newRows) r.entryId: r,
    };
    final loadedIds = entryState.entries.map((e) => e.id).toSet();

    final addedIds = newRows
        .where(
          (r) =>
              !oldRowsById.containsKey(r.entryId) &&
              !loadedIds.contains(r.entryId),
        )
        .map((r) => r.entryId)
        .toList(growable: false);
    final removedIds = entryState.entries
        .where((e) => !newRowsById.containsKey(e.id))
        .map((e) => e.id)
        .toList(growable: false);
    final changedIds = newRows
        .where((r) {
          if (!loadedIds.contains(r.entryId)) return false;
          final old = oldRowsById[r.entryId];
          if (old == null) return false;
          final newAt = r.updatedAt;
          if (newAt == null) return false;
          final oldAt = old.updatedAt;
          if (oldAt == null) return true;
          return newAt.isAfter(oldAt);
        })
        .map((r) => r.entryId)
        .toList(growable: false);

    // snapshot 먼저 갱신 — 이후 _loadMore 가 최신 인덱스 기준.
    _indexRows = newRows;
    // hasMore 도 재계산. _indexRows 가 커졌는데 이전 초기 로드 시점의
    // `hasMore=false` 가 남아있으면 _loadMore 가 첫 줄에서 return 해버림
    // → 새로 들어온 entry 가 영원히 로드 안 되는 버그.
    entryState.hasMore = _nextIndexCursor < _indexRows.length;

    if (addedIds.isEmpty && removedIds.isEmpty && changedIds.isEmpty) return;

    final journalService = ref.read(journalServiceProvider);

    List<JournalEntry> newEntries = const <JournalEntry>[];
    if (addedIds.isNotEmpty) {
      try {
        final resolved = await journalService.fetchPublicEntriesCachedFirst(
          entryIds: addedIds,
        );
        if (!mounted) return;
        newEntries = resolved.whereType<JournalEntry>().toList(growable: false);
      } catch (error, stackTrace) {
        debugPrint(
          'GratitudeSharingScreen._onIndexStreamChanged: bulk resolve failed: $error',
        );
        debugPrintStack(stackTrace: stackTrace);
      }
    }

    final changedById = <String, JournalEntry>{};
    if (changedIds.isNotEmpty) {
      try {
        final resolved = await journalService.fetchPublicEntriesCachedFirst(
          entryIds: changedIds,
        );
        if (!mounted) return;
        for (final e in resolved) {
          if (e != null) changedById[e.id] = e;
        }
      } catch (error, stackTrace) {
        debugPrint(
          'GratitudeSharingScreen._onIndexStreamChanged: changed resolve failed: $error',
        );
        debugPrintStack(stackTrace: stackTrace);
      }
    }

    // 새로 들어온 entry 를 self/other 로 분리.
    // self (본인 작성) → drift 가 이미 mid-position 으로 넣었음. in-memory
    //   entries 리스트에도 현재 보는 위치 (_currentPageIndex) 바로 뒤에 삽입.
    // other (bulk refresh 등) → 별도 삽입 안 함. drift 인덱스에는 이미 정렬돼
    //   들어갔고 _loadMore 커서 진전 시 자연스레 로드. 사용자가 끝 근처면
    //   아래에서 자동 loadMore 트리거.
    final currentUid = ref.read(authStateProvider).asData?.value?.uid;
    final selfNew = <JournalEntry>[];
    for (final e in newEntries) {
      if (currentUid != null && e.authUid == currentUid) {
        selfNew.add(e);
      }
    }

    final removedSet = removedIds.toSet();
    setState(() {
      if (removedSet.isNotEmpty) {
        entryState.entries.removeWhere((e) => removedSet.contains(e.id));
      }
      if (changedById.isNotEmpty) {
        for (var i = 0; i < entryState.entries.length; i++) {
          final replacement = changedById[entryState.entries[i].id];
          if (replacement != null) entryState.entries[i] = replacement;
        }
      }
      if (selfNew.isNotEmpty) {
        final insertAt = (_currentPageIndex + 1).clamp(
          0,
          entryState.entries.length,
        );
        entryState.entries.insertAll(insertAt, selfNew);
      }
    });

    // drift 인덱스에 아직 로드 안 한 항목이 있고, 사용자가 끝에서 3장 안이면
    // 미리 fetch 해 놓음 (스와이프 없이도 새 카드 자연 노출). 조건 미달이면
    // 다음 forward 스와이프 때 기존 threshold 규칙이 처리.
    if (_nextIndexCursor < _indexRows.length) {
      final items = _orderedEntryItems(entryState.entries);
      if (_currentPageIndex >= items.length - 3) {
        unawaited(_loadMore());
      }
    }
  }

  Duration _readingCueDurationForLength(int contentLength) {
    final normalizedLength = contentLength.clamp(0, _maxReadingCueLength);
    final ratio = normalizedLength / _maxReadingCueLength;
    final durationMs =
        _minReadingCueMs +
        ((_maxReadingCueMs - _minReadingCueMs) * ratio).round();
    return Duration(milliseconds: durationMs);
  }

  int _contentLengthForPageItem(_SharingPageItem item) {
    return item.isGuide
        ? (item.guideBody ?? '').characters.length
        : item.content.characters.length;
  }

  void _activateVisiblePage(List<_SharingPageItem> items, int index) {
    if (index < 0 || index >= items.length) {
      return;
    }
    final item = items[index];
    final pageId = item.entryId;
    final isGuide = item.isGuide;
    final viewedSet = isGuide ? _viewedGuideIds : _viewedPageIdsToday;
    final shouldAnimate = viewedSet.add(pageId);
    if (shouldAnimate) {
      final service = ref.read(viewedEntriesServiceProvider);
      unawaited(
        isGuide ? service.markGuideViewed(pageId) : service.markViewed(pageId),
      );
    }
    _readingCueUnlockTimer?.cancel();
    setState(() {
      _currentPageIndex = index;
      _readingCuePageId = shouldAnimate ? pageId : null;
      _isReadingCueLocked = shouldAnimate;
      if (shouldAnimate) {
        _readingCueSeed += 1;
      }
    });
    if (!shouldAnimate) {
      return;
    }
    _readingCueUnlockTimer = Timer(
      _readingCueDurationForLength(_contentLengthForPageItem(items[index])),
      () {
        if (!mounted || _readingCuePageId != pageId) {
          return;
        }
        setState(() {
          _isReadingCueLocked = false;
        });
      },
    );
  }

  Future<void> _loadMore({bool advanceAfterLoad = false}) async {
    final entryState = _allEntriesState;
    if (entryState.isLoadingMore || !entryState.hasMore) return;

    setState(() {
      entryState.isLoadingMore = true;
    });

    try {
      final newEntries = await _resolveNextIndexBatch();
      if (!mounted) return;
      final existingIds = entryState.entries.map((entry) => entry.id).toSet();
      final unique = newEntries
          .where((entry) => !existingIds.contains(entry.id))
          .toList(growable: false);
      setState(() {
        entryState.entries.addAll(unique);
        entryState.hasMore = _nextIndexCursor < _indexRows.length;
      });
      if (advanceAfterLoad && unique.isNotEmpty) {
        // bounce 트리거로 더 받은 뒤엔 사용자가 마지막 카드에 갇혀있으니,
        // 새로 들어온 첫 항목으로 자동 진행.
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (!mounted || !_pageController.hasClients) return;
          final items = _orderedEntryItems(entryState.entries);
          final nextIndex = (_currentPageIndex + 1).clamp(0, items.length - 1);
          if (nextIndex != _currentPageIndex) {
            _isProgrammaticPageChange = true;
            await _pageController.animateToPage(
              nextIndex,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
            );
            _isProgrammaticPageChange = false;
          }
        });
      }
    } catch (error, stackTrace) {
      debugPrint(
        'GratitudeSharingScreen._loadMore: failed to load more feed: $error',
      );
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      showAppSnackBar(
        context,
        message: context.l10n.homeLoadFailed,
        tone: AppSnackBarTone.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          entryState.isLoadingMore = false;
        });
      }
    }
  }

  List<_SharingPageItem> _orderedEntryItems(List<JournalEntry> entries) {
    // entries 는 이미 페치/append 시 의도된 순서대로 들어있다고 가정.
    // writtenAt 정렬이나 today entry 강제 prepend 는 하지 않음.
    if (entries.isNotEmpty) {
      _firstFetchEntryCount ??= entries.length;
    }
    final entryItems = entries
        .map((entry) => _SharingPageItem.fromEntry(entry))
        .toList(growable: true);

    return _interleaveGuideCards(entryItems);
  }

  List<_SharingPageItem> _interleaveGuideCards(
    List<_SharingPageItem> entryItems,
  ) {
    if (entryItems.isEmpty) {
      return entryItems;
    }

    final guideCards = _sharingGuideCards(context);
    if (guideCards.isEmpty) {
      return entryItems;
    }
    _guideOrder ??= (List<int>.generate(guideCards.length, (i) => i)
      ..shuffle(Random()));

    // 가이드를 entry "다음에" 끼울 entry 인덱스 모음.
    final guideAfterIndices = <int>{};

    // 첫 페치가 5개 미만이면 그 끝에 anchor 1개 고정 — 이후 페치되어도 이 위치 유지.
    final firstFetch = _firstFetchEntryCount;
    final anchorIndex =
        (firstFetch != null &&
            firstFetch < 5 &&
            firstFetch <= entryItems.length)
        ? firstFetch - 1
        : null;
    if (anchorIndex != null) {
      guideAfterIndices.add(anchorIndex);
    }

    // anchor 이후부터 5개 단위로 가이드 삽입 (anchor 가 없으면 0번 entry 부터).
    final countingStart = (anchorIndex ?? -1) + 1;
    for (var i = countingStart + 4; i < entryItems.length; i += 5) {
      guideAfterIndices.add(i);
    }

    final items = <_SharingPageItem>[];
    var guideIndex = 0;
    for (var i = 0; i < entryItems.length; i++) {
      items.add(entryItems[i]);
      if (guideAfterIndices.contains(i)) {
        final order = _guideOrder!;
        items.add(guideCards[order[guideIndex % order.length]]);
        guideIndex += 1;
      }
    }
    return items;
  }

  List<_SharingPageItem> _sharingGuideCards(BuildContext context) {
    return [
      _SharingPageItem.fromGuide(
        title: context.l10n.homeGuideCardOneTitle,
        message: context.l10n.homeGuideCardOneMessage,
        body: context.l10n.homeGuideCardOneBody,
      ),
      _SharingPageItem.fromGuide(
        title: context.l10n.homeGuideCardTwoTitle,
        message: context.l10n.homeGuideCardTwoMessage,
        body: context.l10n.homeGuideCardTwoBody,
      ),
      _SharingPageItem.fromGuide(
        title: context.l10n.homeGuideCardThreeTitle,
        message: context.l10n.homeGuideCardThreeMessage,
        body: context.l10n.homeGuideCardThreeBody,
      ),
      _SharingPageItem.fromGuide(
        title: context.l10n.homeGuideCardFourTitle,
        message: context.l10n.homeGuideCardFourMessage,
        body: context.l10n.homeGuideCardFourBody,
      ),
    ];
  }

  Future<void> _ensurePresence(UserProfile? profile) async {
    if (profile == null || _presenceStartedUid == profile.uid) {
      return;
    }
    _presenceStartedUid = profile.uid;
    try {
      await ref
          .read(gratitudeSharingServiceProvider)
          .ensurePresenceSession(profile: profile);
    } catch (error, stackTrace) {
      debugPrint('GratitudeSharingScreen._ensurePresence: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  @override
  Widget build(BuildContext context) {
    final entryState = _allEntriesState;

    final currentUserProfile = ref
        .watch(currentUserProfileProvider)
        .asData
        ?.value;
    final totalPresenceCount =
        ref.watch(presenceCountProvider).asData?.value ?? 1;
    final recentSessions =
        ref.watch(recentSessionsProvider).asData?.value ??
        const <PresenceSessionInfo>[];
    final currentUid = currentUserProfile?.uid;
    final otherSessions = currentUid == null
        ? recentSessions
        : recentSessions
              .where((s) => s.uid != currentUid)
              .toList(growable: false);
    // sessions 가 비어있으면 좀비 count 가능성 → solo 로 판단.
    final otherCount = otherSessions.isEmpty
        ? 0
        : (totalPresenceCount - 1).clamp(0, 999999);
    final rotatedNickname = otherSessions.isEmpty
        ? null
        : otherSessions[_nicknameRotationIndex % otherSessions.length].nickname;
    final isPair = otherCount == 1;
    final isGroup = otherCount >= 2;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_ensurePresence(currentUserProfile));
    });

    final items = _orderedEntryItems(entryState.entries);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || items.isEmpty) {
        return;
      }
      final visibleIndex = _currentPageIndex.clamp(0, items.length - 1);
      final visiblePageId = items[visibleIndex].entryId;
      if (_readingCuePageId == visiblePageId ||
          _viewedPageIdsToday.contains(visiblePageId) ||
          _viewedGuideIds.contains(visiblePageId)) {
        return;
      }
      _activateVisiblePage(items, visibleIndex);
    });

    // 헤더 축소/페이드/블러 진행도 (0=완전 노출, 1=완전 숨김).
    // threshold 까지는 0 유지, 그 이후 _maxEntrySwipesForHeader 회 동안 1까지 증가.
    final effectiveSwipes = (_entrySwipeCount - _entrySwipeThreshold).clamp(
      0,
      _maxEntrySwipesForHeader,
    );
    final headerProgress = effectiveSwipes / _maxEntrySwipesForHeader;
    const headerDuration = Duration(milliseconds: 220);
    const headerCurve = Curves.easeOutCubic;

    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                ClipRect(
                  child: AnimatedContainer(
                    duration: headerDuration,
                    curve: headerCurve,
                    height: kToolbarHeight * (1 - headerProgress),
                    child: AnimatedOpacity(
                      duration: headerDuration,
                      curve: headerCurve,
                      opacity: (1 - headerProgress).clamp(0.0, 1.0),
                      child: OverflowBox(
                        minHeight: 0,
                        maxHeight: kToolbarHeight,
                        alignment: Alignment.topCenter,
                        child: TweenAnimationBuilder<double>(
                          duration: headerDuration,
                          curve: headerCurve,
                          tween: Tween<double>(
                            begin: 0,
                            end: headerProgress * 8,
                          ),
                          builder: (context, sigma, child) {
                            final scaled = Transform.scale(
                              scale: (1 - headerProgress).clamp(0.0, 1.0),
                              alignment: Alignment.topCenter,
                              child: child,
                            );
                            if (sigma <= 0.01) return scaled;
                            return ImageFiltered(
                              imageFilter: ui.ImageFilter.blur(
                                sigmaX: sigma,
                                sigmaY: sigma,
                              ),
                              child: scaled,
                            );
                          },
                          child: AppBar(
                            centerTitle: true,
                            title: GestureDetector(
                              onTap: _resetHeaderCollapse,
                              child: Text(context.l10n.homeTitle),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(left: 24.w, right: 24.w, top: 10.w),
                  child: _PresenceBanner(
                    message: isGroup
                        ? ((rotatedNickname?.isNotEmpty ?? false)
                              ? context.l10n.homePresenceGroup(rotatedNickname!)
                              : context.l10n.homePresenceGroupFallback)
                        : isPair
                        ? ((rotatedNickname?.isNotEmpty ?? false)
                              ? context.l10n.homePresenceCompanion(
                                  rotatedNickname!,
                                )
                              : context.l10n.homePresenceCompanionFallback)
                        : context.l10n.homePresenceSolo(
                            currentUserProfile?.nickname ??
                                context.l10n.homePresenceFallbackNickname,
                          ),
                  ),
                ),
                Expanded(
                  child: _buildEntryPager(
                    context,
                    entryState: entryState,
                    items: items,
                  ),
                ),
              ],
            ),
          ),
          // 헤더가 일부라도 축소된 상태에서, 화면 상단 좁은 띠를 아래로 끌면 헤더 복귀.
          if (headerProgress > 0)
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: SizedBox(
                height: MediaQuery.of(context).padding.top + 24,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onVerticalDragUpdate: (details) {
                    if (details.delta.dy > 6) _resetHeaderCollapse();
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEntryPager(
    BuildContext context, {
    required _EntryFeedState entryState,
    required List<_SharingPageItem> items,
  }) {
    if (!entryState.hasLoaded && entryState.loadError == null) {
      return const Center(child: AppLoadingIndicator(showProgressLabel: false));
    }

    if (entryState.loadError != null && items.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(context.l10n.homeLoadFailed, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _loadInitial,
                child: Text(context.l10n.retryButton),
              ),
            ],
          ),
        ),
      );
    }

    if (items.isEmpty) {
      return SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16.w, 16, 16.w, 16),
        child: Align(
          alignment: Alignment.topCenter,
          child: _HomeEmptyState(
            title: context.l10n.homeEmptyTitle,
            message: context.l10n.homeEmptyMessage,
            rotatingHints: <String>[
              context.l10n.homeEmptyHintOne,
              context.l10n.homeEmptyHintTwo,
              context.l10n.homeEmptyHintThree,
              context.l10n.homeEmptyHintFour,
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: NotificationListener<OverscrollNotification>(
            // 마지막 페이지에서 trailing overscroll (더 끌기) 발생 시 더 로드.
            // 끝까지 swipe 한 상태로 onPageChanged 가 더 안 울리는 케이스를 보완.
            // bounce 트리거의 경우 새로 받은 첫 항목으로 자동 진행.
            onNotification: (notification) {
              if (notification.overscroll > 0 &&
                  _allEntriesState.hasMore &&
                  !_allEntriesState.isLoadingMore) {
                unawaited(_loadMore(advanceAfterLoad: true));
              }
              return false;
            },
            child: PageView.builder(
              controller: _pageController,
              clipBehavior: Clip.none,
              physics: _isReadingCueLocked
                  ? const NeverScrollableScrollPhysics()
                  : const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
              itemCount: items.length,
              onPageChanged: (index) {
                final prev = _currentPageIndex;
                _activateVisiblePage(items, index);
                // 오른쪽 스와이프 (앞으로 진행) 일 때만 lastViewed 저장. 가이드
                // 카드는 entryId 없으니 skip → 직전 entry 그대로 유지.
                if (index > prev && index < items.length) {
                  final item = items[index];
                  if (!item.isGuide && item.entryId.isNotEmpty) {
                    unawaited(
                      ref
                          .read(lastViewedPublicEntryServiceProvider)
                          .save(item.entryId),
                    );
                  }
                }
                if (index >= items.length - 3) {
                  unawaited(_loadMore());
                }
                if (!_isProgrammaticPageChange &&
                    _entrySwipeCount <
                        _entrySwipeThreshold + _maxEntrySwipesForHeader) {
                  setState(() => _entrySwipeCount++);
                }
              },
              itemBuilder: (context, index) {
                final item = items[index];
                return AnimatedBuilder(
                  animation: _pageController,
                  builder: (context, child) {
                    double page = _currentPageIndex.toDouble();
                    if (_pageController.hasClients) {
                      final currentPage = _pageController.page;
                      if (currentPage != null) {
                        page = currentPage;
                      }
                    }

                    final distance = (page - index).abs().clamp(0.0, 1.0);
                    final scale = 1 - (distance * 0.14);
                    final opacity = 1 - (distance * 0.5);
                    final blurSigma = distance * 2.6;
                    final direction = index > page ? -1.0 : 1.0;
                    final overlapOffset = direction * (distance * 26.w);

                    return Transform.translate(
                      offset: Offset(overlapOffset, 0),
                      child: Transform.scale(
                        scale: scale.clamp(0.9, 1.0),
                        alignment: Alignment.center,
                        child: Opacity(
                          opacity: opacity.clamp(0.0, 1.0),
                          child: ImageFiltered(
                            imageFilter: ui.ImageFilter.blur(
                              sigmaX: blurSigma,
                              sigmaY: blurSigma,
                            ),
                            child: child,
                          ),
                        ),
                      ),
                    );
                  },
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: item.isGuide
                        ? _SharingGuidePage(
                            item: item,
                            showReadingCue: item.entryId == _readingCuePageId,
                            readingCueSeed: _readingCueSeed,
                            contentLength: _contentLengthForPageItem(item),
                          )
                        : _SharingEntryPage(
                            item: item,
                            showReadingCue: item.entryId == _readingCuePageId,
                            readingCueSeed: _readingCueSeed,
                            contentLength: _contentLengthForPageItem(item),
                            isActive: _currentPageIndex == index,
                          ),
                  ),
                );
              },
            ),
          ),
        ),
        if (entryState.isLoadingMore)
          const Padding(
            padding: EdgeInsets.only(bottom: 14),
            child: AppLoadingIndicator(showProgressLabel: false),
          ),
      ],
    );
  }
}
