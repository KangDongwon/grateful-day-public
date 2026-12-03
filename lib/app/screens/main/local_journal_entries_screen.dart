import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';

import '../../date_time_ext.dart';
import '../../l10n/app_date_formatter.dart';
import '../../l10n/l10n.dart';
import '../../models/journal_entry.dart';
import '../../providers/app_providers.dart';
import '../../widgets/extend_public_period.dart';
import '../../widgets/journal_entry_diff_text.dart';
import '../../widgets/styled_read_only_text_field.dart';

class LocalJournalEntriesScreen extends ConsumerStatefulWidget {
  const LocalJournalEntriesScreen({
    super.key,
    this.initialEntry,
    this.initialCalendarExpanded = true,
  });

  /// 진입 시 보여줄 entry. null 이면 가장 최근 작성 월/일이 기준.
  final JournalEntry? initialEntry;
  final bool initialCalendarExpanded;

  @override
  ConsumerState<LocalJournalEntriesScreen> createState() =>
      _LocalJournalEntriesScreenState();
}

class _LocalJournalEntriesScreenState
    extends ConsumerState<LocalJournalEntriesScreen> {
  late PageController _pageController;
  late PageController _entryContentPageController;
  // 현재 화면이 보고 있는 월. provider key 로 사용 — 변경 시 entry 윈도우 재페치.
  late DateTime _currentMonth;
  DateTime? _selectedDay;
  Map<String, Set<int>> _writtenCalendar = const <String, Set<int>>{};
  bool _isCalendarExpanded = true;
  bool _isAnimatingToPage = false;
  // 달력이 접힌 상태에서 일지 카드를 이전/다음으로 넘긴 누적 횟수.
  int _entrySwipeCount = 0;
  // 이 횟수까지는 헤더 축소 없이 그대로 유지.
  static const int _entrySwipeThreshold = 3;
  // threshold 초과 후 헤더가 완전히 숨기까지의 추가 스와이프 횟수.
  static const int _maxEntrySwipesForHeader = 5;
  // provider 가 emit 한 데이터로 build 안 ref.listen 콜백에서 동기화.
  List<JournalEntry> _entries = const <JournalEntry>[];
  List<DateTime> _entryDays = const <DateTime>[];
  List<DateTime> _months = const <DateTime>[];
  int _currentMonthIndex = 0;
  // ref.listen 은 subscription 등록 이후 변화만 fire. 다른 화면
  // (WriteNotebookScreen 등) 이 provider 를 이미 캐시해뒀으면 이 화면은 emit
  // 을 못 받아 무한 로딩됨. build 최초 1회 ref.read 로 현재값 hydrate.
  bool _didHydrateMonths = false;
  DateTime? _hydratedEntriesMonth;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialEntry;
    final now = DateTime.now();
    _currentMonth = initial != null
        ? DateTime(initial.writtenAt.year, initial.writtenAt.month)
        : DateTime(now.year, now.month);
    _selectedDay = initial != null ? _dayStart(initial.writtenAt) : null;
    _isCalendarExpanded = widget.initialCalendarExpanded;
    _pageController = PageController();
    _entryContentPageController = PageController(viewportFraction: 0.9);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadWrittenCalendar();
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _entryContentPageController.dispose();
    super.dispose();
  }

  List<DateTime> _buildEntryDays(List<JournalEntry> entries) {
    final seen = <String>{};
    final days = <DateTime>[];
    for (final entry in entries) {
      final day = _dayStart(entry.writtenAt);
      final key =
          '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
      if (seen.add(key)) {
        days.add(day);
      }
    }
    return days;
  }

  DateTime _dayStart(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  bool _isSameMonth(DateTime left, DateTime right) {
    return left.year == right.year && left.month == right.month;
  }

  DateTime? _lastWrittenDayInMonth(DateTime month) {
    for (final entry in _entries) {
      if (_isSameMonth(entry.writtenAt, month)) {
        return _dayStart(entry.writtenAt);
      }
    }
    return null;
  }

  List<JournalEntry> _entriesForDay(DateTime? day) {
    if (day == null) {
      return const <JournalEntry>[];
    }
    return _entries
        .where((entry) => entry.writtenAt.isSameLocalDay(day))
        .toList(growable: false);
  }

  bool _monthContainsSelectedDay(DateTime month) {
    final selectedDay = _selectedDay;
    if (selectedDay == null) {
      return false;
    }
    return _isSameMonth(month, selectedDay);
  }

  int _dayPageIndex(DateTime day) {
    return _entryDays.indexWhere((entryDay) => entryDay.isSameLocalDay(day));
  }

  Future<void> _selectDay(DateTime day, {bool animateContent = true}) async {
    final normalizedDay = _dayStart(day);
    final nextMonthIndex = _months.indexWhere(
      (month) => _isSameMonth(month, normalizedDay),
    );
    final nextContentIndex = _dayPageIndex(normalizedDay);

    if (!mounted) {
      return;
    }

    setState(() {
      _selectedDay = normalizedDay;
      if (nextMonthIndex >= 0) {
        _currentMonthIndex = nextMonthIndex;
      }
    });

    if (nextMonthIndex >= 0 && _pageController.hasClients) {
      final currentPage = _pageController.page?.round() ?? _currentMonthIndex;
      if (currentPage != nextMonthIndex) {
        await _pageController.animateToPage(
          nextMonthIndex,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        );
      }
    }

    if (animateContent &&
        nextContentIndex >= 0 &&
        _entryContentPageController.hasClients) {
      final currentPage =
          _entryContentPageController.page?.round() ?? nextContentIndex;
      if (currentPage != nextContentIndex) {
        _isAnimatingToPage = true;
        await _entryContentPageController.animateToPage(
          nextContentIndex,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        );
        _isAnimatingToPage = false;
      }
    }
  }

  Future<void> _loadWrittenCalendar() async {
    final writtenCalendar = await ref
        .read(selfJournalLocalCacheServiceProvider)
        .getWrittenCalendar();
    if (!mounted) {
      return;
    }
    setState(() {
      _writtenCalendar = writtenCalendar;
    });
  }

  List<String> _weekdayLabels(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final monday = DateTime.utc(2024, 1, 1);
    return List<String>.generate(7, (index) {
      final date = monday.add(Duration(days: index));
      final label = DateFormat.E(locale).format(date);
      return label;
    }, growable: false);
  }

  void _moveMonth(int delta) {
    final nextIndex = _currentMonthIndex + delta;
    if (nextIndex < 0 || nextIndex >= _months.length) {
      return;
    }
    _pageController.animateToPage(
      nextIndex,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  void _handleMonthChanged(int index) {
    if (_currentMonthIndex == index) {
      return;
    }
    final month = _months[index];
    final preservesSelectedDay = _monthContainsSelectedDay(month);
    final nextSelectedDay = preservesSelectedDay
        ? _selectedDay
        : _lastWrittenDayInMonth(month);
    setState(() {
      _currentMonthIndex = index;
      _currentMonth = month; // entriesForMonthWindowProvider key 갱신 → 재페치.
      _selectedDay = nextSelectedDay;
    });
    if (nextSelectedDay != null && !preservesSelectedDay) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _selectDay(nextSelectedDay);
      });
    }
  }

  void _calendarToggle() {
    setState(() {
      _isCalendarExpanded = !_isCalendarExpanded;
      // 달력을 다시 펼치면 헤더 축소 효과 리셋.
      if (_isCalendarExpanded) _entrySwipeCount = 0;
    });
  }

  void _resetHeaderCollapse() {
    if (_entrySwipeCount == 0) return;
    setState(() => _entrySwipeCount = 0);
  }

  @override
  Widget build(BuildContext context) {
    // 월 인덱스(전체 작성 월 목록) — 한 번 fetch 해두고 calendar PageView itemCount.
    void applyMonths(AsyncValue<List<DateTime>> value) {
      final months = value.asData?.value ?? const <DateTime>[];
      if (!mounted) return;
      final fallback = <DateTime>[_currentMonth];
      final effective = months.isEmpty ? fallback : months;
      final idx = effective.indexWhere((m) => _isSameMonth(m, _currentMonth));
      setState(() {
        _months = effective;
        _currentMonthIndex = idx >= 0 ? idx : 0;
        if (idx < 0 && effective.isNotEmpty) {
          _currentMonth = effective.first;
        }
      });
      // PageController.initialPage 는 생성 시점에 0 으로 고정되어 있음 →
      // _currentMonthIndex 가 정해진 뒤 PageView 마운트 후 jump.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_pageController.hasClients &&
            _pageController.page?.round() != _currentMonthIndex) {
          _pageController.jumpToPage(_currentMonthIndex);
        }
      });
    }

    ref.listen<AsyncValue<List<DateTime>>>(
      journalMonthsWithEntriesProvider,
      (_, next) => applyMonths(next),
    );

    // provider 가 이미 다른 화면 (예: WriteNotebookScreen) 에서 캐시된 뒤에
    // 이 화면이 push 되면 ref.listen 은 이후 변화만 fire → _months 가 계속
    // 비어 무한 로딩. 최초 1회 현재 값으로 hydrate.
    if (!_didHydrateMonths) {
      _didHydrateMonths = true;
      applyMonths(ref.read(journalMonthsWithEntriesProvider));
    }

    // 현재 월 ± 인접 non-empty 월 (최대 3개월) entry 만 로드.
    void applyEntries(AsyncValue<List<JournalEntry>> value) {
      final entries = value.asData?.value ?? const <JournalEntry>[];
      if (!mounted) return;
      final sorted = [...entries]
        ..sort((l, r) => r.writtenAt.compareTo(l.writtenAt));
      setState(() {
        _entries = sorted;
        _entryDays = _buildEntryDays(sorted);
        _selectedDay ??= sorted.isNotEmpty
            ? _dayStart(sorted.first.writtenAt)
            : null;
      });
      // 진입 시 initialEntry 의 일자에 맞춰 entry 내용 PageView 도 jump.
      final selected = _selectedDay;
      if (selected != null) {
        final targetIndex = _dayPageIndex(selected);
        if (targetIndex >= 0) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            if (_entryContentPageController.hasClients &&
                _entryContentPageController.page?.round() != targetIndex) {
              _isAnimatingToPage = true;
              _entryContentPageController.jumpToPage(targetIndex);
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _isAnimatingToPage = false;
              });
            }
          });
        }
      }
    }

    ref.listen<AsyncValue<List<JournalEntry>>>(
      entriesForMonthWindowProvider(_currentMonth),
      (_, next) => applyEntries(next),
    );

    // months 와 같은 이유로 이미 캐시된 provider 는 emit 을 못 받음.
    // family key (_currentMonth) 가 바뀔 때마다 재-hydrate.
    if (_hydratedEntriesMonth != _currentMonth) {
      _hydratedEntriesMonth = _currentMonth;
      applyEntries(ref.read(entriesForMonthWindowProvider(_currentMonth)));
    }

    if (_months.isEmpty) {
      return const Scaffold(
        backgroundColor: Color(0xFFF5EFE4),
        body: SafeArea(child: Center(child: CircularProgressIndicator())),
      );
    }
    final safeMonthIndex = _currentMonthIndex.clamp(0, _months.length - 1);
    final currentMonth = _months[safeMonthIndex];
    final selectedEntries = _entriesForDay(_selectedDay);
    final currentMonthLabel = context.dateFormatter.formatYearMonth(
      currentMonth,
    );

    // 헤더 축소/페이드 진행도 (0=완전 노출, 1=완전 숨김).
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
              padding: EdgeInsets.only(bottom: 24),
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
                                child: Text(currentMonthLabel),
                              ),
                              actions: [
                                IconButton(
                                  onPressed: _calendarToggle,
                                  icon: Icon(
                                    _isCalendarExpanded
                                        ? Icons.keyboard_arrow_up_rounded
                                        : Icons.keyboard_arrow_down_rounded,
                                  ),
                                  tooltip: _isCalendarExpanded
                                      ? context
                                            .l10n
                                            .localJournalCollapseCalendarTooltip
                                      : context
                                            .l10n
                                            .localJournalExpandCalendarTooltip,
                                ),
                                SizedBox(width: 16.w),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  ClipRect(
                    child: AnimatedAlign(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,
                      heightFactor: _isCalendarExpanded ? 1 : 0,
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 180),
                        opacity: _isCalendarExpanded ? 1 : 0,
                        child: Column(
                          children: [
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 20.w),
                              child: _CalendarCard(
                                month: currentMonth,
                                months: _months,
                                currentMonthIndex: _currentMonthIndex,
                                selectedDay: _selectedDay,
                                weekdayLabels: _weekdayLabels(context),
                                writtenCalendar: _writtenCalendar,
                                pageController: _pageController,
                                onMonthChanged: _handleMonthChanged,
                                onPreviousMonth: () => _moveMonth(-1),
                                onNextMonth: () => _moveMonth(1),
                                onDaySelected: _selectDay,
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: _selectedDay == null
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
                        : selectedEntries.isEmpty
                        ? Padding(
                            padding: EdgeInsets.symmetric(horizontal: 10.w),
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
                            controller: _entryContentPageController,
                            reverse: true,
                            onPageChanged: (index) {
                              if (_isAnimatingToPage) return;
                              if (index < 0 || index >= _entryDays.length) {
                                return;
                              }
                              _selectDay(
                                _entryDays[index],
                                animateContent: false,
                              );
                              // 달력이 접힌 상태에서 카드를 넘길 때마다 헤더 축소 단계 증가.
                              if (!_isCalendarExpanded &&
                                  _entrySwipeCount <
                                      _entrySwipeThreshold +
                                          _maxEntrySwipesForHeader) {
                                setState(() => _entrySwipeCount++);
                              }
                            },
                            itemCount: _entryDays.length,
                            itemBuilder: (context, index) {
                              final entrie = _entries[index];
                              return AnimatedBuilder(
                                animation: _entryContentPageController,
                                builder: (context, child) {
                                  final page =
                                      _entryContentPageController.hasClients
                                      ? (_entryContentPageController.page ??
                                            _entryContentPageController
                                                .initialPage
                                                .toDouble())
                                      : _entryContentPageController.initialPage
                                            .toDouble();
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
                                  onTap: () => _resetHeaderCollapse(),
                                  child: _EntryContentPage(
                                    dayLabel: context.dateFormatter
                                        .formatMonthDayWeekdayTime(
                                          entrie.writtenAt,
                                        ),
                                    entrie: entrie,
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
          // 헤더가 일부라도 축소된 상태에서, 화면 상단 좁은 띠를 아래로 끌면 헤더 복귀.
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
                    debugPrint('local Entry Header Drag: ${details.delta.dy}');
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

class _CalendarCard extends StatelessWidget {
  const _CalendarCard({
    required this.month,
    required this.months,
    required this.currentMonthIndex,
    required this.selectedDay,
    required this.weekdayLabels,
    required this.writtenCalendar,
    required this.pageController,
    required this.onMonthChanged,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onDaySelected,
  });

  final DateTime month;
  final List<DateTime> months;
  final int currentMonthIndex;
  final DateTime? selectedDay;
  final List<String> weekdayLabels;
  final Map<String, Set<int>> writtenCalendar;
  final PageController pageController;
  final ValueChanged<int> onMonthChanged;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final Future<void> Function(DateTime day) onDaySelected;

  List<DateTime> _calendarDays(DateTime month) {
    final firstDay = DateTime(month.year, month.month, 1);
    final lastDay = DateTime(month.year, month.month + 1, 0);
    final firstWeekdayOffset = (firstDay.weekday + 6) % 7;
    final startDay = firstDay.subtract(Duration(days: firstWeekdayOffset));
    final totalDays = firstWeekdayOffset + lastDay.day;
    final totalCells = totalDays <= 35 ? 35 : 42;
    return List<DateTime>.generate(
      totalCells,
      (index) => startDay.add(Duration(days: index)),
      growable: false,
    );
  }

  int _weekCount(DateTime month) {
    return _calendarDays(month).length ~/ 7;
  }

  Set<int> _writtenDaysForMonth(DateTime month) {
    final monthKey = '${month.year}${month.month.toString().padLeft(2, '0')}';
    final legacyMonthKey =
        '${month.year}-${month.month.toString().padLeft(2, '0')}';
    final result =
        writtenCalendar[monthKey] ??
        writtenCalendar[legacyMonthKey] ??
        const <int>{};
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final canGoPrevious = currentMonthIndex > 0;
    final canGoNext = currentMonthIndex < months.length - 1;
    const pagePhysics = BouncingScrollPhysics(
      parent: AlwaysScrollableScrollPhysics(),
    );
    final weekCount = _weekCount(month);
    final calendarHeight =
        ((weekCount - 1) * 48).toDouble() + ((weekCount - 1) * 4) + 10;

    return Container(
      padding: EdgeInsets.fromLTRB(12.w, 6, 12.w, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF1EADF),
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: const Color(0xFFD8CCB6)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D8F7751),
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 2.w),
            child: Row(
              children: [
                TextButton.icon(
                  onPressed: canGoPrevious ? onPreviousMonth : null,
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF7C705E),
                    disabledForegroundColor: const Color(0xFFB8AE99),
                    padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 6),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.chevron_left_rounded, size: 18),
                  label: Text(context.l10n.localJournalPreviousMonthButton),
                ),
                const Expanded(child: SizedBox.shrink()),
                TextButton.icon(
                  onPressed: canGoNext ? onNextMonth : null,
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF7C705E),
                    disabledForegroundColor: const Color(0xFFB8AE99),
                    padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 6),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                  ),
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.chevron_right_rounded, size: 18),
                  label: Text(context.l10n.localJournalNextMonthButton),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 6.w),
            child: Row(
              children: [
                for (final label in weekdayLabels)
                  Expanded(
                    child: Center(
                      child: Text(
                        label,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF7C705E),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 6.w),
            child: AnimatedSize(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: SizedBox(
                height: calendarHeight,
                child: PageView.builder(
                  controller: pageController,
                  physics: pagePhysics,
                  onPageChanged: onMonthChanged,
                  itemCount: months.length,
                  itemBuilder: (context, index) {
                    final pageMonth = months[index];
                    final pageWrittenDays = _writtenDaysForMonth(pageMonth);
                    final days = _calendarDays(pageMonth);
                    return GridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      padding: EdgeInsets.zero,
                      itemCount: days.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 7,
                            mainAxisSpacing: 4,
                            crossAxisSpacing: 4,
                          ),
                      itemBuilder: (context, dayIndex) {
                        final day = days[dayIndex];
                        final isCurrentMonth = day.month == pageMonth.month;
                        final isSelected =
                            selectedDay != null &&
                            selectedDay!.isSameLocalDay(day);
                        final now = DateTime.now();
                        final isToday =
                            isCurrentMonth && now.isSameLocalDay(day);
                        final hasEntry =
                            isCurrentMonth && pageWrittenDays.contains(day.day);

                        return _CalendarDayCell(
                          day: day,
                          isCurrentMonth: isCurrentMonth,
                          isSelected: isSelected,
                          hasEntry: hasEntry,
                          isToday: isToday,
                          onTap: hasEntry ? () => onDaySelected(day) : null,
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CalendarDayCell extends StatelessWidget {
  const _CalendarDayCell({
    required this.day,
    required this.isCurrentMonth,
    required this.isSelected,
    required this.hasEntry,
    required this.isToday,
    this.onTap,
  });

  final DateTime day;
  final bool isCurrentMonth;
  final bool isSelected;
  final bool hasEntry;
  final bool isToday;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final foregroundColor = !isCurrentMonth
        ? const Color(0xFFB8AE99)
        : isSelected
        ? Colors.white
        : hasEntry
        ? const Color(0xFF4A4136)
        : isToday
        ? const Color(0xFFB7774A)
        : const Color(0xFF7C705E);

    final backgroundColor = isSelected
        ? const Color(0xFF9D907A)
        : isToday
        ? const Color(0xFFD8B97A)
        : Colors.transparent;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12.r),
        child: Ink(
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text(
                '${day.day}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: foregroundColor,
                  fontWeight: hasEntry || isSelected
                      ? FontWeight.w700
                      : FontWeight.w500,
                ),
              ),
              if (hasEntry)
                Positioned(
                  bottom: 4,
                  child: Container(
                    width: 6.w,
                    height: 6.w,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.white
                          : const Color(0xFF9D907A),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LocalJournalEntryDetailCard extends StatelessWidget {
  const _LocalJournalEntryDetailCard({
    required this.dayLabel,
    required this.entrie,
    required this.index,
  });

  final String dayLabel;
  final JournalEntry entrie;
  final int index;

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
                dayLabel,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: const Color(0xFF715E47),
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
              Text(
                'No. $index',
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
            child: LayoutBuilder(
              builder: (context, constraints) {
                return CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      // previousContent 있으면 diff 뷰 (줄 긋기 + 새 텍스트),
                      // 없으면 일반 텍스트. 스타일 range 는 diff 뷰에서 무시.
                      child: entrie.previousContent == null
                          ? StyledReadOnlyTextField(
                              text: entrie.content,
                              styleRanges: entrie.contentStyleRanges,
                              maxLines: null,
                              fillColor: const Color(0xFFF7F0E4),
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    height: 1.85,
                                    color: const Color(0xFF3E3428),
                                  ),
                            )
                          : JournalEntryDiffText(
                              content: entrie.content,
                              previousContent: entrie.previousContent,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    height: 1.85,
                                    color: const Color(0xFF3E3428),
                                  ),
                            ),
                    ),
                    SliverToBoxAdapter(
                      child: SizedBox(height: constraints.maxHeight),
                    ),
                    SliverToBoxAdapter(child: _EntryStatusRow(entry: entrie)),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _EntryStatusRow extends ConsumerWidget {
  const _EntryStatusRow({required this.entry});

  final JournalEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dewBalance = ref.watch(currentUserDewBalanceProvider).asData?.value;
    final now = DateTime.now();
    // debugPrint('local Entry id: ${entry.id}');
    // debugPrint('local Entry visibleUntil: ${entry.visibleUntil}');
    final visibleUntil = entry.visibleUntil;
    final isPublic = visibleUntil != null && visibleUntil.isAfter(now);
    final isArchived = !isPublic && entry.shouldArchive;
    final hasStatus = isPublic || isArchived;
    // 기기에만 남은(서버 public/archive 둘 다 없는) 일지 → republish 모드.
    final isLocalOnly = !isPublic && !isArchived;

    final statusColor = const Color(0xFF715E47);
    final statusIcon = isPublic
        ? Icons.visibility_rounded
        : Icons.cloud_done_rounded;
    final statusLabel = isPublic
        ? context.l10n.localJournalStatusPublic
        : context.l10n.localJournalStatusArchived;
    final buttonLabel = isPublic
        ? context.l10n.localJournalIapExtendButton
        : context.l10n.localJournalIapShareButton;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 10),
        Container(height: 1, color: const Color(0xFFD8C8B3)),
        const SizedBox(height: 6),
        Row(
          children: [
            if (hasStatus) ...[
              Icon(statusIcon, size: 14, color: statusColor),
              const SizedBox(width: 5),
              Text(
                statusLabel,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: statusColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const Spacer(),
            TextButton(
              onPressed: dewBalance == null
                  ? null
                  : () => showExtendPublicPeriodFlow(
                      context,
                      dewBalance: dewBalance,
                      entry: entry,
                      initiallyRepublish: isLocalOnly,
                    ),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF715E47),
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
                textStyle: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w500),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(buttonLabel),
                  const SizedBox(width: 2),
                  const Icon(Icons.chevron_right_rounded, size: 14),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _EntryContentPage extends StatelessWidget {
  const _EntryContentPage({
    required this.dayLabel,
    required this.entrie,
    required this.index,
  });

  final String dayLabel;
  final JournalEntry entrie;
  final int index;

  @override
  Widget build(BuildContext context) {
    return _LocalJournalEntryDetailCard(
      dayLabel: dayLabel,
      entrie: entrie,
      index: index,
    );
  }
}
