import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../db/app_database.dart';
import '../../l10n/app_date_formatter.dart';
import '../../l10n/l10n.dart';
import '../../models/journal_entry.dart';
import '../../providers/app_providers.dart';
import '../../widgets/styled_read_only_text_field.dart';

/// AI 계정의 기기 캐시 일지 (write-through 로 쌓인 것) 를 카드 형태로
/// 좌우 스와이프하며 볼 수 있는 화면. 달력/dew 연장 등은 제외.
class AiJournalEntriesScreen extends ConsumerStatefulWidget {
  const AiJournalEntriesScreen({
    super.key,
    required this.aiUid,
    required this.aiNickname,
  });

  final String aiUid;
  final String aiNickname;

  @override
  ConsumerState<AiJournalEntriesScreen> createState() =>
      _AiJournalEntriesScreenState();
}

class _AiJournalEntriesScreenState
    extends ConsumerState<AiJournalEntriesScreen> {
  // 이 횟수까지는 헤더 축소 없이 그대로 유지.
  static const int _entrySwipeThreshold = 3;
  // threshold 초과 후 헤더가 완전히 숨기까지의 추가 스와이프 횟수.
  static const int _maxEntrySwipesForHeader = 5;
  static const int _initialLoadCount = 3;
  late PageController _pageController;
  // journal_dates 의 모든 날짜 (year/month/day desc). 초기 로드 후 변하지 않음.
  List<AiJournalDateRow> _dateRows = const <AiJournalDateRow>[];
  // 지금까지 entry 로 해석 성공한 것들 (최신 → 과거 순).
  List<JournalEntry> _entries = const <JournalEntry>[];
  // _dateRows 중 어디까지 entry 시도했는지 — null 반환 행은 skip 하면서 진행.
  int _nextDateRowIndex = 0;
  bool _loading = true;
  bool _loadingMore = false;
  int _entrySwipeCount = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.9);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadInitial());
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    // 1. journal_dates 캐시 보장 — 빔 → 전체 fetch, runtime.aiInfo 의
    //    journalDatesUpdatedAt 이 로컬 max cachedAt 보다 새로우면 → 현재 연도
    //    부분 갱신. 신호 없으면 부분 갱신 skip.
    // NOTE: `.read(...).asData` 로 순간값을 잡으면 앱 부팅 직후 첫 진입 시
    //       runtime 스트림 첫 emit 전이라 null 이 될 수 있음 → 무효화 실패.
    //       `.future` 로 첫 값 대기 후 사용.
    final runtime = await ref.read(appRuntimeConfigProvider.future);
    final serverJournalDatesUpdatedAt =
        runtime?.aiInfo[widget.aiUid]?.journalDatesUpdatedAt;
    await ref
        .read(userProfileServiceProvider)
        .ensureAiJournalDatesCached(
          widget.aiUid,
          serverJournalDatesUpdatedAt: serverJournalDatesUpdatedAt,
        );

    // 2. drift 에서 모든 날짜 row 조회 (year/month/day desc).
    final dateRows = await ref
        .read(appDatabaseProvider)
        .aiJournalDatesDao
        .findByAi(widget.aiUid);
    _dateRows = dateRows;

    // 3. 최신 _initialLoadCount 개 까지 entry 미리 load.
    final loaded = await _resolveEntries(needCount: _initialLoadCount);
    if (!mounted) return;
    setState(() {
      _entries = loaded;
      _loading = false;
    });
  }

  /// 현재 `_nextDateRowIndex` 부터 시작해서, 누적 `needCount` 개의 entry 를
  /// 모을 때까지 (또는 dateRows 가 끝날 때까지) 시도. 호출 후 `_entries`
  /// 길이는 최대 (기존 + needCount) 까지 증가 가능.
  Future<List<JournalEntry>> _resolveEntries({required int needCount}) async {
    final cache = ref.read(aiJournalLocalCacheServiceProvider);
    final journalService = ref.read(journalServiceProvider);
    final result = List<JournalEntry>.from(_entries);
    var added = 0;
    var idx = _nextDateRowIndex;
    while (added < needCount && idx < _dateRows.length) {
      final row = _dateRows[idx];
      idx++;
      final entryId = JournalEntry.buildId(
        uid: widget.aiUid,
        writtenAt: DateTime(row.year, row.month, row.day),
      );
      JournalEntry? entry = await cache.getEntry(
        aiUid: widget.aiUid,
        entryId: entryId,
      );
      // 캐시된 entry 의 updatedAt 보다 서버 dateRow.entryUpdatedAt 이 새로우면
      // 서버 쪽에서 수정됐다는 뜻 → 캐시 무효화 후 재fetch.
      // row.entryUpdatedAt 은 ensureAiJournalDatesCached 가 방금 journal_dates
      // 를 재fetch 했다면 서버 최신값. (현재 연도 이외는 사각지대 — 참고:
      // _fetchAndCacheCurrentYearAiJournalDates 주석.)
      final stale =
          entry != null &&
          (entry.updatedAt == null ||
              entry.updatedAt!.isBefore(row.entryUpdatedAt));
      debugPrint(
        '_resolveEntries: entryId=$entryId cached=${entry != null} '
        'cached.updatedAt=${entry?.updatedAt} row.entryUpdatedAt=${row.entryUpdatedAt} stale=$stale',
      );
      if (entry == null || stale) {
        debugPrint('_resolveEntries: fetching from Firestore entryId=$entryId');
        entry = await journalService.fetchAndCacheAiEntry(
          aiUid: widget.aiUid,
          entryId: entryId,
        );
      }
      if (entry != null) {
        result.add(entry);
        added++;
      }
    }
    _nextDateRowIndex = idx;
    return result;
  }

  Future<void> _maybeLoadMore(int currentIndex) async {
    if (_loadingMore) return;
    if (_nextDateRowIndex >= _dateRows.length) return;
    // 마지막에서 가까울 때만 fetch — buffer 1.
    if (currentIndex < _entries.length - 1) return;
    _loadingMore = true;
    final loaded = await _resolveEntries(needCount: 1);
    if (!mounted) {
      _loadingMore = false;
      return;
    }
    setState(() {
      _entries = loaded;
      _loadingMore = false;
    });
  }

  void _resetHeaderCollapse() {
    if (_entrySwipeCount == 0) return;
    setState(() => _entrySwipeCount = 0);
  }

  @override
  Widget build(BuildContext context) {
    // threshold 까지는 0 유지, 그 이후 _maxEntrySwipesForHeader 회 동안 1까지 증가.
    final effectiveSwipes = (_entrySwipeCount - _entrySwipeThreshold).clamp(
      0,
      _maxEntrySwipesForHeader,
    );
    final headerProgress = effectiveSwipes / _maxEntrySwipesForHeader;
    const headerDuration = Duration(milliseconds: 220);
    const headerCurve = Curves.easeOutCubic;

    return Scaffold(
      backgroundColor: const Color(0xFFF5EFE4),
      body: Stack(
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 24),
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
                              backgroundColor: const Color(0xFFF5EFE4),
                              surfaceTintColor: const Color(0xFFF5EFE4),
                              centerTitle: true,
                              title: GestureDetector(
                                onTap: _resetHeaderCollapse,
                                child: Text(
                                  context.l10n.aiJournalEntriesTitle(
                                    widget.aiNickname,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: _loading
                        ? const Center(child: CircularProgressIndicator())
                        : _entries.isEmpty
                        ? Padding(
                            padding: EdgeInsets.symmetric(horizontal: 30.w),
                            child: Align(
                              alignment: Alignment.topLeft,
                              child: Text(
                                context.l10n.localJournalEmptyMessage,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: const Color(0xFF707789)),
                              ),
                            ),
                          )
                        : PageView.builder(
                            controller: _pageController,
                            reverse: true,
                            onPageChanged: (index) {
                              if (_entrySwipeCount <
                                  _entrySwipeThreshold +
                                      _maxEntrySwipesForHeader) {
                                setState(() => _entrySwipeCount++);
                              }
                              unawaited(_maybeLoadMore(index));
                            },
                            itemCount: _entries.length,
                            itemBuilder: (context, index) {
                              final entry = _entries[index];
                              return AnimatedBuilder(
                                animation: _pageController,
                                builder: (context, child) {
                                  final page = _pageController.hasClients
                                      ? (_pageController.page ??
                                            _pageController.initialPage
                                                .toDouble())
                                      : _pageController.initialPage.toDouble();
                                  final distance = (page - index).abs().clamp(
                                    0.0,
                                    1.0,
                                  );
                                  final scale = 1 - (distance * 0.14);
                                  final opacity = 1 - (distance * 0.5);
                                  final blurSigma = distance * 2.6;
                                  final direction = index > page ? -1.0 : 1.0;
                                  final overlapOffset =
                                      direction * (distance * -26.w);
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
                                child: GestureDetector(
                                  onTap: _resetHeaderCollapse,
                                  child: _AiEntryCard(
                                    dayLabel: context.dateFormatter
                                        .formatMonthDayWeekdayTime(
                                          entry.writtenAt,
                                        ),
                                    entry: entry,
                                    index: _entries.length - index,
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
          // 헤더가 축소된 상태에서 상단 좁은 띠를 끌어내리면 헤더 복귀.
          if (headerProgress > 0)
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: SizedBox(
                height: MediaQuery.of(context).padding.top + 40,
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
}

class _AiEntryCard extends StatefulWidget {
  const _AiEntryCard({
    required this.dayLabel,
    required this.entry,
    required this.index,
  });

  final String dayLabel;
  final JournalEntry entry;
  final int index;

  @override
  State<_AiEntryCard> createState() => _AiEntryCardState();
}

class _AiEntryCardState extends State<_AiEntryCard> {
  final ScrollController _scrollController = ScrollController();
  // 스크롤 가능 + 하단 아니면 페이드 표시.
  bool _showFade = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_updateFade);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateFade());
  }

  @override
  void dispose() {
    _scrollController.removeListener(_updateFade);
    _scrollController.dispose();
    super.dispose();
  }

  void _updateFade() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    final next = position.pixels < position.maxScrollExtent;
    if (next != _showFade) {
      setState(() => _showFade = next);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: EdgeInsets.fromLTRB(14.w, 24, 14.w, 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F0E4),
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: const Color(0xFFD8C8B3)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A8A7450),
            blurRadius: 12,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.dayLabel,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: const Color(0xFF715E47),
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Container(
            width: double.infinity,
            height: 1,
            color: const Color(0xFFB39B7D),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: NotificationListener<ScrollMetricsNotification>(
              onNotification: (_) {
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => _updateFade(),
                );
                return false;
              },
              child: ShaderMask(
                shaderCallback: (bounds) {
                  return LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.0, 0.85, 1.0],
                    colors: _showFade
                        ? const [Colors.black, Colors.black, Colors.transparent]
                        : const [Colors.black, Colors.black, Colors.black],
                  ).createShader(bounds);
                },
                blendMode: BlendMode.dstIn,
                child: SingleChildScrollView(
                  controller: _scrollController,
                  child: StyledReadOnlyTextField(
                    text: widget.entry.content,
                    styleRanges: widget.entry.contentStyleRanges,
                    maxLines: null,
                    fillColor: const Color(0xFFF7F0E4),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      height: 1.85,
                      color: const Color(0xFF3E3428),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
