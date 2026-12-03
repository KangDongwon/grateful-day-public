import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../config/app_feature_flags.dart';
import '../../date_time_ext.dart';
import '../../l10n/app_date_formatter.dart';
import '../../l10n/l10n.dart';
import '../../models/journal_entry.dart';
import '../../models/journal_text_style_range.dart';
import '../../models/user_profile.dart';
import '../../providers/app_providers.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_content_widgets.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/app_loading_overlay.dart';
import '../../widgets/journal_entry_diff_text.dart';
import '../../widgets/selective_text_color_controller.dart';
import '../../widgets/styled_read_only_text_field.dart';
import 'gratitude_rules_screen.dart';

// 화면 내부 UI 위젯들은 write/ 하위에 part-of 로 분리. State + 비즈니스
// 로직만 이 파일에 둠.
part 'write/_bottom_scroll_fade.dart';
part 'write/_completed_action_row.dart';
part 'write/_visibility_card.dart';

class WriteScreen extends ConsumerStatefulWidget {
  const WriteScreen({super.key, this.onTodayEntryChanged});

  final ValueChanged<bool>? onTodayEntryChanged;

  @override
  ConsumerState<WriteScreen> createState() => _WriteScreenState();
}

class _WriteScreenState extends ConsumerState<WriteScreen> {
  late final SelectiveTextColorController _journalController;
  late final FocusNode _journalFocusNode;
  final ScrollController _pageScrollController = ScrollController();
  bool _isSubmitting = false;
  bool? _isVisibilityExpandedOverride;
  bool _isEditingTodayEntry = false;
  Object? _lastLoggedTodayEntryError;
  bool _atBottom = true;

  @override
  void initState() {
    super.initState();
    _journalController = SelectiveTextColorController()
      ..addListener(_handleJournalControllerChanged);
    _journalFocusNode = FocusNode();
    _pageScrollController.addListener(_handlePageScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _handlePageScroll());
  }

  @override
  void dispose() {
    _journalController.removeListener(_handleJournalControllerChanged);
    _journalController.dispose();
    _journalFocusNode.dispose();
    _pageScrollController.removeListener(_handlePageScroll);
    _pageScrollController.dispose();
    super.dispose();
  }

  void _handlePageScroll() {
    if (!_pageScrollController.hasClients) return;
    final pos = _pageScrollController.position;
    final atBottom =
        pos.maxScrollExtent <= 0 || pos.pixels >= pos.maxScrollExtent - 1;
    if (atBottom != _atBottom) {
      setState(() => _atBottom = atBottom);
    }
  }

  void _handleJournalControllerChanged() {
    if (mounted) setState(() {});
  }

  String _formatDate(BuildContext context, DateTime date) {
    return context.dateFormatter.formatMonthDayWeekday(date);
  }

  String _formatVisibilityUntil(BuildContext context, DateTime dateTime) {
    return context.dateFormatter.formatVisibilityUntil(dateTime);
  }

  bool _hasWrittenToday(UserPrivateProfile profile) {
    final lastWrittenAt = profile.lastJournalWrittenAt;
    if (lastWrittenAt == null) return false;
    return lastWrittenAt.isSameLocalDay(DateTime.now());
  }

  bool _canDeleteTodayJournal(UserPrivateProfile profile) {
    final lastDeletedAt = profile.lastJournalDeletedAt;
    if (lastDeletedAt == null) return true;
    return !lastDeletedAt.isSameLocalDay(DateTime.now());
  }

  bool _canRewriteTodayJournal(UserPrivateProfile profile) {
    final lastRewrittenAt = profile.lastJournalRewrittenAt;
    if (lastRewrittenAt == null) return true;
    return !lastRewrittenAt.isSameLocalDay(DateTime.now());
  }

  bool get _canSubmitJournal =>
      _journalController.text.trim().characters.length >=
      AppFeatureFlags.journalMinLength;

  void _showInfoSnackBar(String message) {
    if (!mounted) {
      return;
    }
    showAppSnackBar(context, message: message);
  }

  void _dismissLoadingDialog() {
    if (!mounted) return;
    Navigator.of(
      context,
      rootNavigator: true,
    ).popUntil((route) => route is! RawDialogRoute);
  }

  Future<void> _submitTodayJournal() async {
    if (_isSubmitting || !_canSubmitJournal) return;
    await _doSaveEntry();
  }

  Future<JournalEntry?> _doSaveEntry() async {
    if (_isSubmitting) return null;
    final rawContent = _journalController.text.trim();
    const maxLength = AppFeatureFlags.iapLocalSaveMaxLength;
    final trimmedContent = rawContent.characters.length > maxLength
        ? '${rawContent.characters.take(maxLength)}...'
        : rawContent;

    setState(() => _isSubmitting = true);
    unawaited(
      showAppLoadingDialog(
        context: context,
        title: context.l10n.writeSubmitButton,
        message: context.l10n.writeSubmittingMessage,
        showProgressLabel: false,
      ),
    );

    try {
      final entry = await ref
          .read(journalServiceProvider)
          .submitTodayEntry(
            content: trimmedContent,
            contentStyleRanges: _journalController
                .exportWhiteRangesForTrimmedText(),
          );
      ref
          .read(lastJournalMutationProvider.notifier)
          .state = JournalMutationEvent(
        kind: JournalMutationKind.submitted,
        entryId: entry.id,
        entry: entry,
      );
      // 캐시는 saveEntry 로 갱신됐지만 provider 는 외부 신호가 없으면 stale → 명시적 재계산.
      ref.invalidate(todayJournalProvider);
      final didCompleteFirstJournal = await ref
          .read(firstJournalTutorialServiceProvider)
          .markFirstJournalCompletedIfNeeded();
      widget.onTodayEntryChanged?.call(didCompleteFirstJournal);
      _dismissLoadingDialog();
      if (mounted) {
        _journalController.setPlainText('');
      }
      return entry;
    } catch (error, stackTrace) {
      _dismissLoadingDialog();
      debugPrint('WriteScreen submit failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return null;
      await showAppMessageDialog(
        context,
        message: context.l10n.writeSubmitFailed,
        confirmLabel: context.l10n.confirmButton,
      );
      return null;
    } finally {
      _dismissLoadingDialog();
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _updateTodayJournal() async {
    if (_isSubmitting || !_canSubmitJournal) return;
    final trimmedContent = _journalController.text.trim();

    setState(() => _isSubmitting = true);
    unawaited(
      showAppLoadingDialog(
        context: context,
        title: context.l10n.writeUpdateButton,
        message: context.l10n.writeUpdatingMessage,
        showProgressLabel: false,
      ),
    );

    try {
      final updatedEntry = await ref
          .read(journalServiceProvider)
          .updateTodayEntry(
            content: trimmedContent,
            contentStyleRanges: _journalController
                .exportWhiteRangesForTrimmedText(),
          );
      ref
          .read(lastJournalMutationProvider.notifier)
          .state = JournalMutationEvent(
        kind: JournalMutationKind.updated,
        entryId: updatedEntry.id,
        entry: updatedEntry,
      );
      ref.invalidate(todayJournalProvider);
      widget.onTodayEntryChanged?.call(false);
      _dismissLoadingDialog();
      if (mounted) {
        FocusScope.of(context).unfocus();
        setState(() {
          _isEditingTodayEntry = false;
        });
      }
    } catch (error, stackTrace) {
      _dismissLoadingDialog();
      debugPrint('WriteScreen update failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      await showAppMessageDialog(
        context,
        message: context.l10n.writeUpdateFailed,
        confirmLabel: context.l10n.confirmButton,
      );
    } finally {
      _dismissLoadingDialog();
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _startEditingTodayEntry(
    String content, {
    List<JournalTextStyleRange> contentStyleRanges =
        const <JournalTextStyleRange>[],
  }) {
    _journalController.setPlainText(
      content,
      selection: TextSelection.collapsed(offset: content.length),
    );
    _journalController.applyWhiteRanges(contentStyleRanges);
    setState(() {
      _isEditingTodayEntry = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _journalFocusNode.requestFocus();
    });
  }

  void _cancelEditingTodayEntry(
    String content, {
    List<JournalTextStyleRange> contentStyleRanges =
        const <JournalTextStyleRange>[],
  }) {
    _journalController.setPlainText(
      content,
      selection: TextSelection.collapsed(offset: content.length),
    );
    _journalController.applyWhiteRanges(contentStyleRanges);
    FocusScope.of(context).unfocus();
    setState(() {
      _isEditingTodayEntry = false;
    });
  }

  Future<void> _confirmAndDeleteTodayEntry() async {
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
            context.l10n.writeDeleteConfirmBody,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(height: 1.55),
          ),
          const SizedBox(height: 12),
          Text(
            context.l10n.writeDeleteOncePerDay,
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
      // 삭제 전 오늘 일지의 id 캡처 (이벤트에 실어 보낼 용도).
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
      widget.onTodayEntryChanged?.call(false);
      _dismissLoadingDialog();
      if (mounted) {
        _journalController.setPlainText('');
        FocusScope.of(context).unfocus();
        setState(() {
          _isEditingTodayEntry = false;
        });
      }
    } catch (error, stackTrace) {
      _dismissLoadingDialog();
      debugPrint('WriteScreen delete failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      await showAppMessageDialog(
        context,
        message: context.l10n.writeDeleteFailed,
        confirmLabel: context.l10n.confirmButton,
      );
    } finally {
      _dismissLoadingDialog();
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(currentUserPrivateProfileProvider);
    final todayEntryAsync = ref.watch(todayJournalProvider);
    final profile = profileAsync.asData?.value;
    final todayEntry = todayEntryAsync.asData?.value;
    final hasTodayEntryError = todayEntryAsync.hasError;

    if (hasTodayEntryError &&
        _lastLoggedTodayEntryError != todayEntryAsync.error) {
      _lastLoggedTodayEntryError = todayEntryAsync.error;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        debugPrint(
          'WriteScreen.build: failed to load today entry: ${todayEntryAsync.error}',
        );
        final stackTrace = todayEntryAsync.stackTrace;
        if (stackTrace != null) {
          debugPrintStack(stackTrace: stackTrace);
        }
      });
    }

    if (todayEntry != null &&
        !_journalController.matchesStyledText(
          todayEntry.content,
          todayEntry.contentStyleRanges,
        )) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_isEditingTodayEntry) return;
        _journalController.setPlainText(todayEntry.content, clearStyles: true);
        _journalController.applyWhiteRanges(todayEntry.contentStyleRanges);
      });
    }

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(context.l10n.writeTitle),
        actions: [
          Padding(
            padding: EdgeInsets.only(right: 6.w),
            child: IconButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const GratitudeRulesScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.menu_book_outlined),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          SafeArea(
            child: profileAsync.isLoading || todayEntryAsync.isLoading
                ? const Center(
                    child: AppLoadingIndicator(showProgressLabel: false),
                  )
                : profileAsync.hasError
                ? Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20.w),
                      child: Text(context.l10n.profileLoadFailed),
                    ),
                  )
                : profile == null
                ? Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20.w),
                      child: Text(context.l10n.profileEmptyMessage),
                    ),
                  )
                : Builder(
                    builder: (context) {
                      final hasWrittenToday =
                          !hasTodayEntryError &&
                          (todayEntry != null || _hasWrittenToday(profile));
                      final canDeleteTodayJournal =
                          hasWrittenToday && _canDeleteTodayJournal(profile);
                      final canRewriteTodayJournal =
                          hasWrittenToday && _canRewriteTodayJournal(profile);
                      final showCompletedCard =
                          hasWrittenToday && !_isEditingTodayEntry;
                      final isFirstJournalExperience =
                          profile.lastJournalWrittenAt == null &&
                          todayEntry == null;
                      final isVisibilityExpanded =
                          _isVisibilityExpandedOverride ??
                          isFirstJournalExperience;

                      return ListView(
                        controller: _pageScrollController,
                        padding: EdgeInsets.fromLTRB(20.w, 10, 20.w, 120),
                        children: [
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 10.w),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  hasWrittenToday
                                      ? context.l10n.writeCompletedHeadline
                                      : context.l10n.writeComposerHeadline,
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(
                                        color: AppColors.primaryStrong,
                                        fontWeight: FontWeight.w700,
                                        height: 1.35,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 2.w,
                              vertical: 4,
                            ),
                            child: hasTodayEntryError
                                ? Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 20.w,
                                      vertical: 18,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFFFFF),
                                      borderRadius: BorderRadius.circular(20.r),
                                      border: Border.all(
                                        color: const Color(0xFFD7DDD2),
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          context
                                              .l10n
                                              .writeTodayEntryLoadFailed,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyMedium
                                              ?.copyWith(
                                                height: 1.6,
                                                color: const Color(0xFF4B5563),
                                              ),
                                        ),
                                        const SizedBox(height: 16),
                                        OutlinedButton(
                                          onPressed: _isSubmitting
                                              ? null
                                              : () => ref.invalidate(
                                                  todayJournalProvider,
                                                ),
                                          child: Text(context.l10n.retryButton),
                                        ),
                                      ],
                                    ),
                                  )
                                : showCompletedCard
                                ? Container(
                                    width: double.infinity,
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 20.w,
                                      vertical: 16,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF7FAF4),
                                      borderRadius: BorderRadius.circular(20.r),
                                      border: Border.all(
                                        color: const Color(0xFFDCE5D5),
                                      ),
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              padding: EdgeInsets.symmetric(
                                                horizontal: 10.w,
                                                vertical: 6,
                                              ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFE7F1E0),
                                                borderRadius:
                                                    BorderRadius.circular(
                                                      999.r,
                                                    ),
                                              ),
                                              child: Text(
                                                context
                                                    .l10n
                                                    .writeCompletedBadge,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .labelMedium
                                                    ?.copyWith(
                                                      color: AppColors
                                                          .primaryStrong,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                              ),
                                            ),
                                            const Spacer(),
                                            Text(
                                              _formatDate(
                                                context,
                                                DateTime.now(),
                                              ),
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodyMedium
                                                  ?.copyWith(
                                                    color: AppColors.mutedText,
                                                  ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        // 오늘 일기에 수정 이력 (previousContent)
                                        // 이 있으면 diff 뷰 (줄 긋기 + 새 텍스트)
                                        // 로 표시. 없으면 일반 텍스트 (스타일
                                        // range 적용). previousContent 는 drift
                                        // 매퍼가 채워주며 작성자 본인만 보임.
                                        if (todayEntry?.previousContent != null)
                                          JournalEntryDiffText(
                                            content: todayEntry!.content,
                                            previousContent:
                                                todayEntry.previousContent,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyLarge
                                                ?.copyWith(
                                                  height: 1.7,
                                                  color: const Color(
                                                    0xFF2D3250,
                                                  ),
                                                ),
                                          )
                                        else
                                          StyledReadOnlyTextField(
                                            text:
                                                todayEntry?.content ??
                                                _journalController.text,
                                            styleRanges:
                                                todayEntry
                                                    ?.contentStyleRanges ??
                                                _journalController
                                                    .exportWhiteRanges(),
                                            maxLines: null,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyLarge
                                                ?.copyWith(
                                                  height: 1.7,
                                                  color: const Color(
                                                    0xFF2D3250,
                                                  ),
                                                ),
                                          ),
                                      ],
                                    ),
                                  )
                                : Container(
                                    width: double.infinity,
                                    constraints: const BoxConstraints(
                                      minHeight: 220,
                                    ),
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 20.w,
                                      vertical: 16,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFFFFF),
                                      borderRadius: BorderRadius.circular(16.r),
                                      border: Border.all(
                                        color: const Color(0xFFDDE2D5),
                                        width: 1.5,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.03,
                                          ),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        TextField(
                                          controller: _journalController,
                                          focusNode: _journalFocusNode,
                                          minLines: 8,
                                          maxLines: null,
                                          buildCounter:
                                              (
                                                context, {
                                                required currentLength,
                                                required isFocused,
                                                maxLength,
                                              }) {
                                                final mutedStyle =
                                                    Theme.of(context)
                                                        .textTheme
                                                        .bodySmall
                                                        ?.copyWith(
                                                          color: const Color(
                                                            0xFF707789,
                                                          ),
                                                        );
                                                final trimmedChars =
                                                    _journalController.text
                                                        .trim()
                                                        .characters
                                                        .length;
                                                final needsMore =
                                                    trimmedChars <
                                                    AppFeatureFlags
                                                        .journalMinLength;
                                                return Row(
                                                  children: [
                                                    if (needsMore)
                                                      Text(
                                                        context.l10n
                                                            .writeMinCharsHint(
                                                              AppFeatureFlags
                                                                  .journalMinLength,
                                                            ),
                                                        style: mutedStyle,
                                                      ),
                                                    const Spacer(),
                                                    Text(
                                                      '$currentLength/${AppFeatureFlags.journalDisplayMaxLength}',
                                                      style: mutedStyle,
                                                    ),
                                                  ],
                                                );
                                              },
                                          textInputAction:
                                              TextInputAction.newline,
                                          contextMenuBuilder:
                                              (
                                                BuildContext context,
                                                EditableTextState
                                                editableTextState,
                                              ) {
                                                final buttonItems =
                                                    editableTextState
                                                        .contextMenuButtonItems;
                                                if (_journalController
                                                    .hasSelection) {
                                                  buttonItems.insert(
                                                    0,
                                                    ContextMenuButtonItem(
                                                      label:
                                                          _journalController
                                                              .isSelectionFullyWhite
                                                          ? context
                                                                .l10n
                                                                .writeTextColorDefault
                                                          : context
                                                                .l10n
                                                                .writeTextColorWhite,
                                                      onPressed: () {
                                                        editableTextState
                                                            .hideToolbar();
                                                        _journalController
                                                            .toggleWhiteForSelection();
                                                      },
                                                    ),
                                                  );
                                                }
                                                return AdaptiveTextSelectionToolbar.buttonItems(
                                                  anchors: editableTextState
                                                      .contextMenuAnchors,
                                                  buttonItems: buttonItems,
                                                );
                                              },
                                          onTapOutside: (_) =>
                                              FocusScope.of(context).unfocus(),
                                          decoration: InputDecoration(
                                            border: InputBorder.none,
                                            enabledBorder: InputBorder.none,
                                            focusedBorder: InputBorder.none,
                                            hintText:
                                                context.l10n.writePlaceholder,
                                            contentPadding: EdgeInsets.zero,
                                            hintStyle: Theme.of(context)
                                                .textTheme
                                                .bodyLarge
                                                ?.copyWith(
                                                  height: 1.6,
                                                  color: const Color(
                                                    0xFF6B8A7A,
                                                  ),
                                                ),
                                          ),
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyLarge
                                              ?.copyWith(
                                                height: 1.6,
                                                color: const Color(0xFF2D3250),
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                          ),
                          if (hasWrittenToday && _isEditingTodayEntry) ...[
                            const SizedBox(height: 14),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 10.w),
                              child: Text(
                                context.l10n.writeRewriteGuide,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: AppColors.mutedText,
                                      height: 1.55,
                                    ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 24),
                          if (!showCompletedCard && !hasWrittenToday) ...[
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: _isSubmitting
                                    ? null
                                    : hasTodayEntryError
                                    ? null
                                    : !_canSubmitJournal
                                    ? null
                                    : _submitTodayJournal,
                                child: Text(context.l10n.writePrimaryButton),
                              ),
                            ),
                          ],
                          if (_isEditingTodayEntry) ...[
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: FilledButton(
                                    onPressed:
                                        _isSubmitting || !_canSubmitJournal
                                        ? null
                                        : _updateTodayJournal,
                                    child: Text(context.l10n.writeUpdateButton),
                                  ),
                                ),
                                SizedBox(width: 12.w),
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: _isSubmitting
                                        ? null
                                        : () => _cancelEditingTodayEntry(
                                            todayEntry?.content ?? '',
                                            contentStyleRanges:
                                                todayEntry
                                                    ?.contentStyleRanges ??
                                                const <JournalTextStyleRange>[],
                                          ),
                                    child: Text(
                                      context.l10n.writeDeleteCancelButton,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 20),
                          _VisibilityCard(
                            expanded: isVisibilityExpanded,
                            onToggle: () => setState(() {
                              _isVisibilityExpandedOverride =
                                  !isVisibilityExpanded;
                            }),
                            untilLabel:
                                hasWrittenToday &&
                                    todayEntry != null &&
                                    todayEntry.visibleUntil != null
                                ? context.l10n.writeVisibilityUntilSubtitle(
                                    _formatVisibilityUntil(
                                      context,
                                      todayEntry.visibleUntil!,
                                    ),
                                  )
                                : null,
                          ),
                          if (showCompletedCard) ...[
                            const SizedBox(height: 18),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 10.w),
                              child: Text(
                                context.l10n.writeRewriteGuide,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: AppColors.mutedText,
                                      height: 1.55,
                                    ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            _CompletedActionRow(
                              canRewrite: canRewriteTodayJournal,
                              canDelete: canDeleteTodayJournal,
                              isSubmitting: _isSubmitting,
                              onRewrite: () => _startEditingTodayEntry(
                                todayEntry?.content ?? _journalController.text,
                                contentStyleRanges:
                                    todayEntry?.contentStyleRanges ??
                                    _journalController.exportWhiteRanges(),
                              ),
                              onDelete: _confirmAndDeleteTodayEntry,
                              onRewriteUnavailable: () => _showInfoSnackBar(
                                context.l10n.writeRewriteUnavailableGuide,
                              ),
                              onDeleteUnavailable: () => _showInfoSnackBar(
                                context.l10n.writeDeleteUnavailableGuide,
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _BottomScrollFade(visible: !_atBottom),
          ),
        ],
      ),
    );
  }
}
