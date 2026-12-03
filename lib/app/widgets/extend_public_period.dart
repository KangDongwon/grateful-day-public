import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../l10n/l10n.dart';
import '../models/journal_entry.dart';
import '../providers/app_providers.dart';
import '../screens/main/dew_screen.dart';
import '../services/dew_iap_service.dart';
import 'app_feedback.dart';

/// 공개기간 연장 진입점. 보유 이슬 잔액 따라 분기:
/// - 잔액 없음/0 → DewScreen 으로 이동
/// - 잔액 있음 → 연장 바텀시트 노출 → 콜러블 호출로 연장 처리
///
/// [entry] — 대상 일지. 호출부의 판단(서버에 있다/없다)이 어긋날 수 있어
///   바텀시트는 항상 entry 전체를 들고 있다가 필요 시 republish 로 전환한다.
/// [initiallyRepublish] — 호출 시점의 추정. true 면 처음부터 republish 모드.
///   `journal_entry_not_found` 응답 시 사용자 확인을 거쳐 republish 로 전환됨.
void showExtendPublicPeriodFlow(
  BuildContext context, {
  required int? dewBalance,
  required JournalEntry entry,
  bool initiallyRepublish = false,
}) {
  if (dewBalance == null || dewBalance <= 0) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const DewScreen()));
    return;
  }

  // 호출한 화면(푸시된 라우트)의 ScaffoldMessenger 와 호출 화면의 BuildContext
  // 를 미리 캡처. 바텀시트 안에서 resolve 하면 messenger 가 AppShell 쪽으로
  // 잡히거나, showDialog 시 ScaffoldMessenger.context 가 Navigator 위쪽이라
  // 에러가 나는 문제가 있음.
  final messenger = ScaffoldMessenger.of(context);
  final outerContext = context;

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ExtendPublicPeriodBottomSheet(
      dewBalance: dewBalance,
      entry: entry,
      initiallyRepublish: initiallyRepublish,
      messenger: messenger,
      outerContext: outerContext,
    ),
  );
}

class _ExtendPublicPeriodBottomSheet extends ConsumerStatefulWidget {
  const _ExtendPublicPeriodBottomSheet({
    required this.dewBalance,
    required this.entry,
    required this.initiallyRepublish,
    required this.messenger,
    required this.outerContext,
  });

  final int dewBalance;
  final JournalEntry entry;
  // 호출 시점의 republish 의도(클라가 추측한 값).
  final bool initiallyRepublish;
  final ScaffoldMessengerState messenger;
  // 바텀시트가 닫힌 뒤 팝업/다이얼로그를 띄울 때 사용할, Navigator 가 살아있는
  // 호출 화면의 BuildContext.
  final BuildContext outerContext;

  @override
  ConsumerState<_ExtendPublicPeriodBottomSheet> createState() =>
      _ExtendPublicPeriodBottomSheetState();
}

class _ExtendPublicPeriodBottomSheetState
    extends ConsumerState<_ExtendPublicPeriodBottomSheet> {
  static const int _dewCostPerDay = 2;

  int _selectedDays = 1;
  bool _isSubmitting = false;
  // 현재 호출 시 republish payload 를 같이 보낼지. 호출 결과/사용자 확인에
  // 따라 토글됨.
  late bool _useRepublish = widget.initiallyRepublish;

  int get _requiredDew => _selectedDays * _dewCostPerDay;
  bool get _hasEnoughDew => _requiredDew <= widget.dewBalance;

  /// 콜러블 호출 + 결과 처리. _useRepublish 가 true 면 entry 본문 payload 도
  /// 함께 전송. 실패 시 일부 에러는 분기 처리 (특히 journal_entry_not_found).
  Future<void> _submit() async {
    final selectedDays = _selectedDays;
    final entry = widget.entry;
    final messenger = widget.messenger;
    final outerContext = widget.outerContext;
    final l10n = context.l10n;
    final successMessage = l10n.extendPublicSuccess(selectedDays);
    final failureTitle = l10n.extendPublicFailed;
    final confirmLabel = l10n.confirmButton;
    setState(() => _isSubmitting = true);
    try {
      final result = await ref
          .read(dewIapServiceProvider)
          .extendJournalVisibility(
            entryId: entry.id,
            days: selectedDays,
            republishEntry: _useRepublish ? entry : null,
          );
      // 서버 결과(visibleUntil) + shouldArchive=true 로 기기 캐시 patch.
      final newVisibleUntil = result.visibleUntil;
      if (newVisibleUntil != null) {
        unawaited(
          ref
              .read(selfJournalLocalCacheServiceProvider)
              .updateEntryVisibility(
                entryId: entry.id,
                visibleUntil: newVisibleUntil,
                shouldArchive: true,
              ),
        );
        // 서버 CF 가 public_journal_indexes 에 이미 upsert 했으니, 다음 refresh
        // 기다리지 않고 로컬 인덱스에도 즉시 반영. 연장 · republish 두 케이스
        // 다 처리 — 서비스 안에서 분기.
        unawaited(
          ref
              .read(journalServiceProvider)
              .applyLocalIndexAfterDewExtend(
                entryId: entry.id,
                contentLength: entry.contentLength,
                visibleUntil: newVisibleUntil,
              ),
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      messenger.showSnackBar(SnackBar(content: Text(successMessage)));
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      String? detailCode;
      String? errorMessage;
      if (error is DewIapException) {
        detailCode = error.code;
      } else if (error is FirebaseFunctionsException) {
        final details = error.details;
        if (details is Map && details['code'] is String) {
          detailCode = details['code'] as String;
        }
        detailCode ??= error.code;
        errorMessage = error.message;
      }
      // case 4 분기: 클라가 republish 모드로 호출했는데 서버에 이미 있음.
      // 로컬 캐시가 stale → 서버에서 가져와 갱신 + 안내 후 바텀시트 닫음.
      // 사용자가 다시 카드 탭하면 최신 캐시로 알맞은 모드(extend)로 호출됨.
      if (_useRepublish && detailCode == 'republish_entry_exists') {
        await ref
            .read(journalServiceProvider)
            .syncEntryToLocalCache(entryId: entry.id);
        if (!mounted) return;
        Navigator.of(context).pop();
        if (!outerContext.mounted) return;
        await showAppMessageDialog(
          outerContext,
          title: failureTitle,
          message: '[republish_entry_exists] 기기 정보가 오래됐어요. 다시 시도해주세요.',
          confirmLabel: confirmLabel,
        );
        return;
      }
      // case 3 분기: 클라가 extend 모드로 호출했는데 서버에 없음.
      // 사용자 확인 후 기기 데이터로 republish 재시도.
      if (!_useRepublish && detailCode == 'journal_entry_not_found') {
        if (!outerContext.mounted) return;
        final ageDays = DateTime.now().difference(entry.writtenAt).inDays;
        if (ageDays < 2) {
          // republish 자체가 불가능한 너무 최근 일지.
          await showAppMessageDialog(
            outerContext,
            title: failureTitle,
            message:
                '[journal_entry_not_found] 서버에 일지가 없는데, 이 일지는 너무 최근이라 다시 공개할 수 없어요.',
            confirmLabel: confirmLabel,
          );
          return;
        }
        final confirmed = await showDialog<bool>(
          context: outerContext,
          builder: (dialogContext) {
            return AlertDialog(
              title: const Text('기기에 저장된 일지로 다시 공개하시겠어요?'),
              content: const Text(
                '서버에서 이 일지를 찾지 못했어요. 기기에 저장된 내용을 다시 공개하면 이슬이 차감되고 새 게시물로 등록돼요.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('취소'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: const Text('다시 공개'),
                ),
              ],
            );
          },
        );
        if (confirmed == true && mounted) {
          setState(() => _useRepublish = true);
          await _submit();
        }
        return;
      }
      final extraInfo = [
        if (detailCode != null) '[$detailCode]',
        if (errorMessage != null && errorMessage.isNotEmpty) errorMessage,
      ].join(' ');
      if (!outerContext.mounted) return;
      await showAppMessageDialog(
        outerContext,
        title: failureTitle,
        message: extraInfo.isEmpty ? failureTitle : extraInfo,
        confirmLabel: confirmLabel,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final costColor = _hasEnoughDew
        ? const Color(0xFF2F6C90)
        : const Color(0xFFD14343);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      padding: EdgeInsets.fromLTRB(20.w, 10, 20.w, 24),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 18),
                decoration: BoxDecoration(
                  color: const Color(0xFFD8D8D8),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              context.l10n.extendPublicTitle,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              context.l10n.extendPublicDescription,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: const Color(0xFF715E47),
                height: 1.45,
              ),
            ),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(16.w, 16, 16.w, 16),
              decoration: BoxDecoration(
                color: const Color(0xFFEEF6FB),
                borderRadius: BorderRadius.circular(16.r),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: const Icon(
                          Icons.more_time_rounded,
                          color: Color(0xFF2F6C90),
                          size: 22,
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.l10n.extendPublicDaysLabel,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: const Color(0xFF3D5A6B)),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              context.l10n.extendPublicDayCount(_selectedDays),
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    color: const Color(0xFF2F6C90),
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      _DayStepperButton(
                        icon: Icons.remove_rounded,
                        enabled: _selectedDays > 1 && !_isSubmitting,
                        onPressed: () => setState(() => _selectedDays--),
                      ),
                      const SizedBox(width: 8),
                      _DayStepperButton(
                        icon: Icons.add_rounded,
                        enabled: !_isSubmitting,
                        onPressed: () => setState(() => _selectedDays++),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Text(
                        context.l10n.extendPublicBalance(widget.dewBalance),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: const Color(0xFF3D5A6B),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        context.l10n.extendPublicRequired(_requiredDew),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: costColor,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _isSubmitting
                  ? null
                  : () {
                      if (_hasEnoughDew) {
                        unawaited(_submit());
                        return;
                      }
                      final navigator = Navigator.of(context);
                      navigator.pop();
                      navigator.push(
                        MaterialPageRoute<void>(
                          builder: (_) => const DewScreen(),
                        ),
                      );
                    },
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                backgroundColor: const Color(0xFF3D8FB9),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.r),
                ),
              ),
              child: Text(
                _isSubmitting
                    ? context.l10n.extendPublicLoading
                    : _hasEnoughDew
                    ? context.l10n.extendPublicConfirm(_selectedDays)
                    : context.l10n.extendPublicBuyAndConfirm(_selectedDays),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayStepperButton extends StatelessWidget {
  const _DayStepperButton({
    required this.icon,
    required this.enabled,
    required this.onPressed,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: enabled ? onPressed : null,
      icon: Icon(icon, size: 20),
      style: IconButton.styleFrom(
        foregroundColor: const Color(0xFF2F6C90),
        disabledForegroundColor: const Color(0xFF9BA9B0),
        backgroundColor: Colors.white,
        disabledBackgroundColor: Colors.white.withValues(alpha: 0.65),
        minimumSize: const Size(36, 36),
        padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10.r),
        ),
      ),
    );
  }
}
