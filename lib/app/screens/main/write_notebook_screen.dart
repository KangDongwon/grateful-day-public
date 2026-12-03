import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../config/app_feature_flags.dart';
import '../../date_time_ext.dart';
import '../../l10n/app_date_formatter.dart';
import '../../l10n/l10n.dart';
import '../../models/journal_entry.dart';
import '../../models/user_profile.dart';
import '../../providers/app_providers.dart';
import '../../services/journal_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_content_widgets.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/app_loading_overlay.dart';
import '../../widgets/extend_public_period.dart';
import '../../widgets/platform_more_icon.dart';
import '../../widgets/journal_entry_diff_text.dart';
import '../../widgets/styled_read_only_text_field.dart';

class WriteNotebookScreen extends ConsumerStatefulWidget {
  const WriteNotebookScreen({super.key});

  @override
  ConsumerState<WriteNotebookScreen> createState() =>
      _WriteNotebookScreenState();
}

class _WriteNotebookScreenState extends ConsumerState<WriteNotebookScreen> {
  late PageController _pageController;
  late PageController _entryContentPageController;
  // 현재 화면이 보고 있는 월. provider key 로 사용 — 변경 시 entry 윈도우 재페치.
  late DateTime _currentMonth;
  DateTime? _selectedDay;
  bool _isAnimatingToPage = false;
  // 최초 진입 시 빈 카드 (마지막 페이지) 로 착지. 최초 한 번만 필요 —
  // 이후 사용자가 스와이프한 위치를 강제로 되돌리지 않도록 성공 후엔 재시도
  // 스케줄러가 스스로 종료됨.
  bool _didLandOnBlankPage = false;
  // 현재 entry PageView 인덱스 — 앱바 버튼 노출 조건 (빈 카드 아닐 때만) 용.
  int _currentEntryPageIndex = 0;
  // 빈 카드의 composer 상태 — 앱바 "남기기" 버튼이 활성/저장 로직을 참조
  // 하려면 부모에서 소유해야 함. 부모 State 는 화면 lifetime 동안 유지되므로
  // PageView 가 빈 카드를 dispose 해도 텍스트 · focus 는 보존됨.
  late final TextEditingController _composerController;
  late final FocusNode _composerFocusNode;
  bool _isSubmitting = false;
  // 오늘 카드 수정 모드 — true 면 오늘 위치에 read-only 대신 composer 렌더
  // + 앱바 좌측 "취소", 우측 "수정하기" 로 전환.
  bool _isEditingToday = false;
  // provider 가 emit 한 데이터로 build 안 ref.listen 콜백에서 동기화.
  List<JournalEntry> _entries = const <JournalEntry>[];
  List<DateTime> _entryDays = const <DateTime>[];
  List<DateTime> _months = const <DateTime>[];
  int _currentMonthIndex = 0;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _currentMonth = DateTime(now.year, now.month);
    _pageController = PageController();
    _entryContentPageController = PageController(viewportFraction: 0.9);
    _composerController = TextEditingController();
    _composerFocusNode = FocusNode();
    // 앱바 버튼 활성 조건 재계산 위해 컨트롤러/포커스 변화 감시.
    _composerController.addListener(_handleComposerChanged);
    _composerFocusNode.addListener(_handleComposerChanged);
  }

  @override
  void dispose() {
    _pageController.dispose();
    _entryContentPageController.dispose();
    _composerController.removeListener(_handleComposerChanged);
    _composerFocusNode.removeListener(_handleComposerChanged);
    _composerController.dispose();
    _composerFocusNode.dispose();
    super.dispose();
  }

  void _handleComposerChanged() {
    if (mounted) setState(() {});
  }

  bool get _hasTodayEntry {
    final now = DateTime.now();
    return _entries.any((e) => e.writtenAt.isSameLocalDay(now));
  }

  bool _canRewriteToday(UserPrivateProfile? profile) {
    if (profile == null) return true;
    final last = profile.lastJournalRewrittenAt;
    if (last == null) return true;
    return !last.isSameLocalDay(DateTime.now());
  }

  bool _canDeleteToday(UserPrivateProfile? profile) {
    if (profile == null) return true;
    final last = profile.lastJournalDeletedAt;
    if (last == null) return true;
    return !last.isSameLocalDay(DateTime.now());
  }

  JournalEntry? get _todayEntry {
    final now = DateTime.now();
    for (final e in _entries) {
      if (e.writtenAt.isSameLocalDay(now)) return e;
    }
    return null;
  }

  void _startEditingToday(BuildContext sheetContext) {
    final entry = _todayEntry;
    if (entry == null) return;
    _composerController.text = entry.content;
    setState(() => _isEditingToday = true);
    Navigator.of(sheetContext).pop();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _composerFocusNode.requestFocus();
    });
  }

  void _cancelEditingToday() {
    _composerController.clear();
    _composerFocusNode.unfocus();
    setState(() => _isEditingToday = false);
  }

  bool get _isViewingTodayEntryCard {
    if (_entryDays.isEmpty) return false;
    if (_currentEntryPageIndex < 0 ||
        _currentEntryPageIndex >= _entryDays.length) {
      return false;
    }
    return _entryDays[_currentEntryPageIndex].isSameLocalDay(DateTime.now());
  }

  Future<void> _openTodayEntryActions() async {
    final l10n = context.l10n;
    final profile = ref.read(currentUserPrivateProfileProvider).asData?.value;
    final canRewrite = _canRewriteToday(profile);
    final canDelete = _canDeleteToday(profile);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 상단 중앙 드래그 핸들 — 다른 바텀시트 (이슬 충전 등) 와 통일.
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(top: 10, bottom: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD8D8D8),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(20.w, 4, 20.w, 12),
                child: Text(
                  l10n.writeRewriteGuide,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: AppColors.mutedText),
                ),
              ),
              ListTile(
                leading: Icon(
                  Icons.edit_outlined,
                  color: canRewrite ? null : AppColors.mutedText,
                ),
                title: Text(
                  l10n.writeDeleteAndRewriteButton,
                  style: canRewrite
                      ? null
                      : TextStyle(color: AppColors.mutedText),
                ),
                subtitle: canRewrite
                    ? null
                    : Text(
                        l10n.writeRewriteUnavailableGuide,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.mutedText,
                        ),
                      ),
                enabled: canRewrite,
                onTap: canRewrite
                    ? () => _startEditingToday(sheetContext)
                    : null,
              ),
              ListTile(
                leading: Icon(
                  Icons.delete_outline,
                  color: canDelete
                      ? AppColors.error
                      : AppColors.error.withValues(alpha: 0.4),
                ),
                title: Text(
                  l10n.writeDeleteButton,
                  style: TextStyle(
                    color: canDelete
                        ? AppColors.error
                        : AppColors.error.withValues(alpha: 0.4),
                  ),
                ),
                subtitle: canDelete
                    ? null
                    : Text(
                        l10n.writeDeleteUnavailableGuide,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.mutedText,
                        ),
                      ),
                enabled: canDelete,
                onTap: canDelete
                    ? () {
                        Navigator.of(sheetContext).pop();
                        unawaited(_confirmAndDeleteToday());
                      }
                    : null,
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  void _dismissLoadingDialog() {
    if (!mounted) return;
    Navigator.of(
      context,
      rootNavigator: true,
    ).popUntil((route) => route is! RawDialogRoute);
  }

  Future<void> _confirmAndDeleteToday() async {
    if (_isSubmitting) return;
    final l10n = context.l10n;
    final shouldDelete = await showAppConfirmDialog(
      context,
      title: l10n.writeDeleteConfirmTitle,
      cancelLabel: l10n.writeDeleteCancelButton,
      confirmLabel: l10n.writeDeleteButton,
      destructive: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.writeDeleteConfirmBody,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(height: 1.55),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.writeDeleteOncePerDay,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.primaryStrong,
              fontWeight: FontWeight.w700,
              height: 1.55,
            ),
          ),
        ],
      ),
    );

    if (shouldDelete != true) return;
    if (!mounted) return;

    setState(() => _isSubmitting = true);
    unawaited(
      showAppLoadingDialog(
        context: context,
        title: l10n.writeDeleteButton,
        message: l10n.writeDeletingMessage,
        showProgressLabel: false,
      ),
    );

    try {
      // 삭제 전 오늘 일지의 id 캡처 (이벤트에 실어 다른 화면에 알림용).
      final deletingEntryId = ref.read(todayJournalProvider).asData?.value?.id;
      await ref.read(journalServiceProvider).deleteTodayEntry();
      if (deletingEntryId != null) {
        ref
            .read(lastJournalMutationProvider.notifier)
            .state = JournalMutationEvent(
          kind: JournalMutationKind.deleted,
          entryId: deletingEntryId,
        );
      }
      ref.invalidate(todayJournalProvider);
      _dismissLoadingDialog();
    } catch (error, stackTrace) {
      _dismissLoadingDialog();
      debugPrint('WriteNotebookScreen delete failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      await showAppMessageDialog(
        context,
        message: l10n.writeDeleteFailed,
        confirmLabel: l10n.confirmButton,
      );
    } finally {
      _dismissLoadingDialog();
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _submitComposer() async {
    if (_isSubmitting) return;
    final trimmed = _composerController.text.trim();
    if (trimmed.characters.length < AppFeatureFlags.journalMinLength) return;
    final isEditing = _isEditingToday;
    final l10n = context.l10n;
    setState(() => _isSubmitting = true);
    unawaited(
      showAppLoadingDialog(
        context: context,
        title: isEditing ? l10n.writeUpdateButton : l10n.writeSubmitButton,
        message: isEditing
            ? l10n.writeUpdatingMessage
            : l10n.writeSubmittingMessage,
        showProgressLabel: false,
      ),
    );
    try {
      final service = ref.read(journalServiceProvider);
      final JournalEntry saved;
      if (isEditing) {
        saved = await service.updateTodayEntry(content: trimmed);
      } else {
        saved = await service.submitTodayEntry(content: trimmed);
      }
      debugPrint(
        'WriteNotebookScreen._submitComposer: saved id=${saved.id} '
        'writtenAt=${saved.writtenAt} — expecting drift emit next',
      );
      ref
          .read(lastJournalMutationProvider.notifier)
          .state = JournalMutationEvent(
        kind: isEditing
            ? JournalMutationKind.updated
            : JournalMutationKind.submitted,
        entryId: saved.id,
        entry: saved,
      );
      ref.invalidate(todayJournalProvider);
      _dismissLoadingDialog();
      if (!mounted) return;
      _composerController.clear();
      _composerFocusNode.unfocus();
      if (isEditing) setState(() => _isEditingToday = false);
    } on JournalAlreadySubmittedTodayException {
      _dismissLoadingDialog();
      if (!mounted) return;
      // 서버 트랜잭션 방어에 걸린 케이스 — 클라 `_hasTodayEntry` 가 어긋난
      // 상태였을 것. 사용자에게 알리고, 어긋난 로컬 state 는 drift emit 이
      // 이어서 정리해줌.
      _composerController.clear();
      _composerFocusNode.unfocus();
      await showAppMessageDialog(
        context,
        message: l10n.writeAlreadySubmittedToday,
        confirmLabel: l10n.confirmButton,
      );
    } catch (error, stackTrace) {
      _dismissLoadingDialog();
      debugPrint('WriteNotebookScreen submit failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      await showAppMessageDialog(
        context,
        message: isEditing ? l10n.writeUpdateFailed : l10n.writeSubmitFailed,
        confirmLabel: l10n.confirmButton,
      );
    } finally {
      _dismissLoadingDialog();
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  /// PageView 가 트리에 붙기 전에 postFrame 이 먼저 돌면 hasClients=false 로
  /// jump 가 무시돼 사용자가 첫 카드 (오래된 일기) 에 착지하는 race 가 있음.
  /// hasClients 잡힐 때까지 프레임 재시도. 최초 1회만 유효 — 한 번 성공하면
  /// _didLandOnBlankPage 플래그로 스스로 종료. 착지 위치는 _todaySlotIndex —
  /// 오늘 일기 있으면 오늘 카드, 없으면 빈 composer.
  void _scheduleLandOnBlankPage() {
    if (_didLandOnBlankPage) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _didLandOnBlankPage) return;
      if (!_entryContentPageController.hasClients) {
        _scheduleLandOnBlankPage();
        return;
      }
      _isAnimatingToPage = true;
      final target = _todaySlotIndex;
      _entryContentPageController.jumpToPage(target);
      setState(() => _currentEntryPageIndex = target);
      _didLandOnBlankPage = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _isAnimatingToPage = false;
      });
    });
  }

  /// 오늘 자리로 이동. 오늘 일기가 있으면 → 오늘 카드, 없으면 → 빈 composer.
  int get _todaySlotIndex =>
      _hasTodayEntry ? _entryDays.length - 1 : _entryDays.length;

  Future<void> _jumpToTodaySlot() async {
    if (!_entryContentPageController.hasClients) return;
    final targetIndex = _todaySlotIndex;
    _isAnimatingToPage = true;
    await _entryContentPageController.animateToPage(
      targetIndex,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
    if (mounted) setState(() => _currentEntryPageIndex = targetIndex);
    _isAnimatingToPage = false;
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

  @override
  Widget build(BuildContext context) {
    // 월 인덱스(전체 작성 월 목록) — 한 번 fetch 해두고 calendar PageView itemCount.
    ref.listen<AsyncValue<List<DateTime>>>(journalMonthsWithEntriesProvider, (
      _,
      next,
    ) {
      final months = next.asData?.value ?? const <DateTime>[];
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
    });

    // 현재 월 ± 인접 non-empty 월 (최대 3개월) entry 만 로드.
    ref.listen<AsyncValue<List<JournalEntry>>>(
      entriesForMonthWindowProvider(_currentMonth),
      (_, next) {
        final entries = next.asData?.value ?? const <JournalEntry>[];
        debugPrint(
          'WriteNotebookScreen.ref.listen: entries count=${entries.length} '
          'today=${entries.any((e) => e.writtenAt.isSameLocalDay(DateTime.now()))}',
        );
        if (!mounted) return;
        // 노트처럼 오래된 → 최신 순으로 넘기려면 writtenAt asc.
        final sorted = [...entries]
          ..sort((l, r) => l.writtenAt.compareTo(r.writtenAt));
        setState(() {
          _entries = sorted;
          _entryDays = _buildEntryDays(sorted);
          _selectedDay ??= sorted.isNotEmpty
              ? _dayStart(sorted.last.writtenAt)
              : null;
        });
        debugPrint(
          'WriteNotebookScreen.ref.listen: after setState _entries.length='
          '${_entries.length} _hasTodayEntry=$_hasTodayEntry',
        );
        // 최초 진입 시 빈 카드로 착지 예약. PageController.hasClients 가
        // false 면 (아직 PageView 미 attach) 다음 프레임에 재시도.
        _scheduleLandOnBlankPage();
      },
    );

    if (_months.isEmpty) {
      return const Scaffold(
        backgroundColor: Color(0xFFF7FAF4),
        body: SafeArea(child: Center(child: CircularProgressIndicator())),
      );
    }
    return Scaffold(
      backgroundColor: const Color(0xFFF7FAF4),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7FAF4),
        surfaceTintColor: const Color(0xFFF7FAF4),
        centerTitle: true,
        automaticallyImplyLeading: false,
        // 편집 중 → "취소"
        // 빈 카드 위 → 좌측 버튼 숨김 (이미 목적지)
        // 나머지 → "빈 카드로 이동" 아이콘
        leading: _isEditingToday
            ? Padding(
                padding: EdgeInsets.only(left: 8.w),
                child: IconButton(
                  onPressed: _isSubmitting ? null : _cancelEditingToday,
                  icon: const Icon(Icons.close_rounded),
                  tooltip: context.l10n.writeDeleteCancelButton,
                ),
              )
            : (_currentEntryPageIndex >= _todaySlotIndex
                  ? null
                  : Padding(
                      padding: EdgeInsets.only(left: 16.w),
                      child: IconButton(
                        onPressed: _jumpToTodaySlot,
                        icon: const Icon(Icons.edit_note_rounded),
                      ),
                    )),
        title: Text(context.l10n.writeTitle),
        actions: [
          // 편집 중 → 저장 (done) 아이콘. 좌측 close 와 대칭.
          if (_isEditingToday)
            Padding(
              padding: EdgeInsets.only(right: 8.w),
              child: Builder(
                builder: (context) {
                  final trimmed = _composerController.text.trim();
                  final original = _todayEntry?.content ?? '';
                  final canSubmit =
                      !_isSubmitting &&
                      trimmed.characters.length >=
                          AppFeatureFlags.journalMinLength &&
                      trimmed != original;
                  return IconButton(
                    onPressed: canSubmit ? _submitComposer : null,
                    icon: const Icon(Icons.done_rounded),
                    color: AppColors.primaryStrong,
                    disabledColor: const Color(0xFFB8C4BB),
                    tooltip: '수정하기',
                  );
                },
              ),
            )
          // 편집 아님 · 오늘 카드 위 → 수정/삭제 메뉴.
          else if (_isViewingTodayEntryCard)
            Padding(
              padding: EdgeInsets.only(right: 8.w),
              child: IconButton(
                onPressed: _openTodayEntryActions,
                icon: const PlatformMoreIcon(),
              ),
            ),
          // 빈 카드에 있고 · 오늘 미작성 · 최소 글자 만족 · 저장 중 아님 → 활성.
          // 오늘 이미 작성했거나 편집 중이면 버튼 자체 숨김.
          Builder(
            builder: (context) {
              final isOnBlankPage = _currentEntryPageIndex == _entryDays.length;
              if (_isEditingToday || !isOnBlankPage || _hasTodayEntry) {
                return const SizedBox.shrink();
              }
              final trimmedLen = _composerController.text
                  .trim()
                  .characters
                  .length;
              final canSubmit =
                  !_isSubmitting &&
                  trimmedLen >= AppFeatureFlags.journalMinLength;
              return Padding(
                padding: EdgeInsets.only(right: 10.w),
                child: TextButton(
                  onPressed: canSubmit ? _submitComposer : null,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primaryStrong,
                    disabledForegroundColor: const Color(0xFFB8C4BB),
                    textStyle: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('남기기'),
                      SizedBox(width: 2.w),
                      const Icon(Icons.done_rounded, size: 18),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.only(bottom: 24),
          child: Column(
            children: [
              Expanded(
                // 노트에선 entries 가 비어 있어도 blank composer 카드는 항상
                // 있어야 함 (첫 진입 · 삭제 후 등) → empty message 분기 없이
                // 바로 PageView.
                child: PageView.builder(
                  controller: _entryContentPageController,
                  onPageChanged: (index) {
                    if (_isAnimatingToPage) return;
                    setState(() => _currentEntryPageIndex = index);
                    // 마지막 index = 빈 페이지 → _selectDay 스킵.
                    if (index < 0 || index >= _entryDays.length) {
                      return;
                    }
                    _selectDay(_entryDays[index], animateContent: false);
                  },
                  itemCount: _entryDays.length + 1,
                  itemBuilder: (context, index) {
                    final isBlankPage = index == _entryDays.length;
                    return AnimatedBuilder(
                      animation: _entryContentPageController,
                      builder: (context, child) {
                        final page = _entryContentPageController.hasClients
                            ? (_entryContentPageController.page ??
                                  _entryContentPageController.initialPage
                                      .toDouble())
                            : _entryContentPageController.initialPage
                                  .toDouble();
                        final distance = (page - index).abs().clamp(0.0, 1.0);
                        final scale = 1 - (distance * 0.14);
                        final opacity = 1 - (distance * 0.5);
                        final blurSigma = distance * 2.6;
                        final direction = index > page ? -1.0 : 1.0;
                        // reverse:false 라 인접 index+1 이 오른쪽 · index-1
                        // 이 왼쪽. 양쪽을 중심으로 끌어당기려면 부호가
                        // direction * distance * +26 이어야 함 (예전 local
                        // 화면은 reverse:true 라 -26 이 맞았음).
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
                      child: isBlankPage
                          ? (_hasTodayEntry
                                ? _BlankNotebookEndPage(index: index + 1)
                                : _BlankNotebookPage(
                                    dayLabel: context.dateFormatter
                                        .formatMonthDayWeekday(DateTime.now()),
                                    index: index + 1,
                                    controller: _composerController,
                                    focusNode: _composerFocusNode,
                                  ))
                          : (_isEditingToday &&
                                    _entryDays[index].isSameLocalDay(
                                      DateTime.now(),
                                    )
                                ? _BlankNotebookPage(
                                    dayLabel: context.dateFormatter
                                        .formatMonthDayWeekday(DateTime.now()),
                                    index: index + 1,
                                    controller: _composerController,
                                    focusNode: _composerFocusNode,
                                  )
                                : _EntryContentPage(
                                    dayLabel: context.dateFormatter
                                        .formatMonthDayWeekdayTime(
                                          _entries[index].writtenAt,
                                        ),
                                    entrie: _entries[index],
                                    index: index + 1,
                                  )),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WriteNotebookEntryDetailCard extends StatelessWidget {
  const _WriteNotebookEntryDetailCard({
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
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: const Color(0xFFDDE2D5)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A2D3250),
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
                  color: const Color(0xFF2D3250),
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
              Text(
                'No. $index',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: const Color(0xFF2D3250),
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
            color: const Color(0xFFCFD6C6),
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
                              fillColor: const Color(0xFFFFFFFF),
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    height: 1.85,
                                    color: const Color(0xFF2D3250),
                                  ),
                            )
                          : JournalEntryDiffText(
                              content: entrie.content,
                              previousContent: entrie.previousContent,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    height: 1.85,
                                    color: const Color(0xFF2D3250),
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

/// 마지막 일기 다음의 빈 노트 페이지. 카드 외곽은 entry 카드와 동일하게
/// 유지하고 좌측 상단에 오늘 날짜 (월/일/요일), 우측 상단에 순번 표시.
/// 본문은 TextField — 카드 아무 곳이나 탭하면 focus 잡혀서 키보드 올라옴.
/// controller/focusNode 는 부모 State 소유 — 앱바 "남기기" 버튼이 참조해야
/// 하고, PageView 가 이 페이지를 dispose 해도 상태가 유지돼야 하기 때문.
class _BlankNotebookPage extends StatelessWidget {
  const _BlankNotebookPage({
    required this.dayLabel,
    required this.index,
    required this.controller,
    required this.focusNode,
  });

  final String dayLabel;
  final int index;
  final TextEditingController controller;
  final FocusNode focusNode;

  @override
  Widget build(BuildContext context) {
    final headerStyle = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: const Color(0xFF2D3250),
      fontWeight: FontWeight.w600,
      height: 1.4,
    );
    final bodyStyle = Theme.of(context).textTheme.bodyLarge?.copyWith(
      height: 1.6,
      color: const Color(0xFF2D3250),
    );
    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: EdgeInsets.fromLTRB(14.w, 24, 14.w, 14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: const Color(0xFFDDE2D5)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A2D3250),
            blurRadius: 12,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 상단 헤더 (날짜 · No.) 탭 → 키보드 내림. 본문 TextField 는 자체 tap
          // 으로 focus 잡혀 키보드 올라오는 게 기본 동작이라 별도 처리 불필요.
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => focusNode.unfocus(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(dayLabel, style: headerStyle),
                    Text('No. ${index}', style: headerStyle),
                  ],
                ),
                const SizedBox(height: 2),
                Container(
                  width: double.infinity,
                  height: 1,
                  color: const Color(0xFFCFD6C6),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Stack(
              children: [
                TextField(
                  controller: controller,
                  focusNode: focusNode,
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  onTapOutside: (_) => focusNode.unfocus(),
                  style: bodyStyle,
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    isCollapsed: true,
                    contentPadding: EdgeInsets.zero,
                    // writePlaceholder ("오늘 감사한 일~감사합니다") 는 여기.
                    hintText: context.l10n.writePlaceholder,
                    hintStyle: bodyStyle?.copyWith(
                      color: const Color(0xFF6B8A7A),
                    ),
                  ),
                ),
                // 감사 나눔 안내 (writeVisibilityIntro + 3 info) — 카드 하단
                // 오버레이. 텍스트가 비어있고 키보드가 내려간 (focus 없는)
                // 상태에서만 노출. IgnorePointer 로 탭은 밑의 TextField 로
                // 전달됨.
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: IgnorePointer(
                    child: ListenableBuilder(
                      listenable: Listenable.merge([controller, focusNode]),
                      builder: (context, _) {
                        final shouldShow =
                            controller.text.isEmpty && !focusNode.hasFocus;
                        if (!shouldShow) return const SizedBox.shrink();
                        return _BlankNotebookVisibilityHint(
                          baseStyle: bodyStyle,
                        );
                      },
                    ),
                  ),
                ),
                // 좌측 하단 최소 글자 안내 — focus 있고 trim 후 최소치 미달일 때.
                Positioned(
                  left: 0,
                  bottom: 0,
                  child: IgnorePointer(
                    child: ListenableBuilder(
                      listenable: Listenable.merge([controller, focusNode]),
                      builder: (context, _) {
                        final trimmedLen = controller.text
                            .trim()
                            .characters
                            .length;
                        final needsMore =
                            trimmedLen < AppFeatureFlags.journalMinLength;
                        if (!focusNode.hasFocus || !needsMore) {
                          return const SizedBox.shrink();
                        }
                        return Text(
                          context.l10n.writeMinCharsHint(
                            AppFeatureFlags.journalMinLength,
                          ),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: const Color(0xFF6B8A7A)),
                        );
                      },
                    ),
                  ),
                ),
                // 우측 하단 글자수 카운터 — focus 잡혔거나 입력된 텍스트가
                // 있으면 노출. (완전 초기 상태 = 빈 카드 + focus off 일 때만 숨김)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: IgnorePointer(
                    child: ListenableBuilder(
                      listenable: Listenable.merge([controller, focusNode]),
                      builder: (context, _) {
                        final len = controller.text.characters.length;
                        if (!focusNode.hasFocus && len == 0) {
                          return const SizedBox.shrink();
                        }
                        return Text(
                          '$len / ${AppFeatureFlags.journalDisplayMaxLength}',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: const Color(0xFF6B8A7A)),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 빈 카드 하단의 감사 나눔 안내 오버레이. writePlaceholder 는 TextField
/// 의 hintText 로 처리하고, 여기선 나머지 안내 (intro + info 3줄) 만.
/// 오늘 일기를 이미 남긴 경우 노트 끝에 붙는 최소 페이지. 우측 상단에 순번
/// 만 있고 나머지 (날짜 · divider · 힌트 · composer · 안내 · 카운터) 없음.
class _BlankNotebookEndPage extends StatelessWidget {
  const _BlankNotebookEndPage({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: EdgeInsets.fromLTRB(14.w, 24, 14.w, 14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: const Color(0xFFDDE2D5)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A2D3250),
            blurRadius: 12,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            'No. $index',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: const Color(0xFF2D3250),
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 2),
          Container(
            width: double.infinity,
            height: 1,
            color: const Color(0xFFCFD6C6),
          ),
        ],
      ),
    );
  }
}

class _BlankNotebookVisibilityHint extends StatelessWidget {
  const _BlankNotebookVisibilityHint({required this.baseStyle});

  // ignore: unused_element_parameter
  final TextStyle? baseStyle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          context.l10n.writeVisibilityIntro,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: AppColors.primaryStrong,
            fontWeight: FontWeight.w500,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 12),
        InfoLine(
          icon: Icons.schedule_outlined,
          text: context.l10n.writeDefaultVisibilitySubtitle,
        ),
        const SizedBox(height: 6),
        InfoLine(
          icon: Icons.cloud_outlined,
          text: context.l10n.writeServerDeleteInfo,
        ),
        const SizedBox(height: 6),
        InfoLine(
          icon: Icons.phone_android_outlined,
          text: context.l10n.writeLocalSaveInfo,
        ),
      ],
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

    final statusColor = const Color(0xFF2D3250);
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
        Container(height: 1, color: const Color(0xFFDDE2D5)),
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
                foregroundColor: const Color(0xFF2D3250),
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
    return _WriteNotebookEntryDetailCard(
      dayLabel: dayLabel,
      entrie: entrie,
      index: index,
    );
  }
}
