import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../l10n/l10n.dart';
import '../providers/app_providers.dart';
import '../theme/app_theme.dart';
import 'app_feedback.dart';

enum ReportReason { spam, abuse, sexual, violence, falseInfo, other }

String _reasonLabel(BuildContext context, ReportReason reason) {
  final l10n = context.l10n;
  return switch (reason) {
    ReportReason.spam => l10n.reportReasonSpam,
    ReportReason.abuse => l10n.reportReasonAbuse,
    ReportReason.sexual => l10n.reportReasonSexual,
    ReportReason.violence => l10n.reportReasonViolence,
    ReportReason.falseInfo => l10n.reportReasonFalseInfo,
    ReportReason.other => l10n.reportReasonOther,
  };
}

/// Opens the overflow menu (view profile / report) for a journal entry.
/// "View profile" closes the sheet and runs [onViewProfile]. "Report" lets the
/// user pick a reason and confirm; once confirmed the sheet closes immediately
/// and a full-screen progress overlay covers the report submission.
/// Sentinel returned from the sheet when the user taps the disabled "report"
/// row on their own entry. The caller shows a toast and skips submission.
const String _ownEntryReportAttempt = '__own_entry_report_attempt__';

Future<void> showReportBottomSheet({
  required BuildContext context,
  required WidgetRef ref,
  required String entryId,
  required VoidCallback onViewProfile,
  bool isOwnEntry = false,
}) async {
  final result = await showModalBottomSheet<Object?>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ReportBottomSheet(
      onViewProfile: onViewProfile,
      isOwnEntry: isOwnEntry,
    ),
  );
  if (!context.mounted) return;
  if (result == _ownEntryReportAttempt) {
    showAppSnackBar(
      context,
      message: context.l10n.reportOwnEntryBlockedMessage,
      tone: AppSnackBarTone.warning,
    );
    return;
  }
  final reason = result is ReportReason ? result : null;
  if (reason == null) return;

  try {
    debugPrint(
      'showReportBottomSheet: submitting report entryId=$entryId reason=${reason.name}',
    );
    await ref
        .read(reportServiceProvider)
        .reportJournalEntry(entryId: entryId, reason: reason.name);
    debugPrint(
      'showReportBottomSheet: report submitted entryId=$entryId reason=${reason.name}',
    );
    if (context.mounted) {
      showAppSnackBar(
        context,
        message: context.l10n.reportSubmittedMessage,
        tone: AppSnackBarTone.success,
      );
    }
  } catch (error) {
    debugPrint('showReportBottomSheet: report failed entryId=$entryId $error');
    if (context.mounted) {
      showAppSnackBar(
        context,
        message: context.l10n.reportFailedMessage,
        tone: AppSnackBarTone.error,
      );
    }
  }
}

class _ReportBottomSheet extends StatefulWidget {
  const _ReportBottomSheet({
    required this.onViewProfile,
    required this.isOwnEntry,
  });

  final VoidCallback onViewProfile;
  final bool isOwnEntry;

  @override
  State<_ReportBottomSheet> createState() => _ReportBottomSheetState();
}

class _ReportBottomSheetState extends State<_ReportBottomSheet> {
  bool _showReasons = false;

  void _viewProfile() {
    Navigator.of(context).pop();
    widget.onViewProfile();
  }

  Future<void> _selectReason(ReportReason reason) async {
    final confirmed = await showAppConfirmDialog(
      context,
      title: context.l10n.reportConfirmTitle,
      content: Text(
        context.l10n.reportConfirmMessage,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: AppColors.textPrimary,
          height: 1.5,
        ),
      ),
      cancelLabel: context.l10n.reportConfirmCancel,
      confirmLabel: context.l10n.reportActionLabel,
      destructive: true,
    );
    debugPrint(
      'ReportBottomSheet._selectReason: confirm result=$confirmed reason=${reason.name}',
    );
    if (confirmed != true || !mounted) return;
    // Close the sheet immediately; the caller shows a full-screen progress
    // overlay and performs the actual submission.
    Navigator.of(context).pop(reason);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      padding: EdgeInsets.fromLTRB(
        20.w,
        12,
        20.w,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFD1D5DB),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: _showReasons
                ? _ReasonList(
                    key: const ValueKey('reasons'),
                    onSelected: _selectReason,
                  )
                : _ReportMenu(
                    key: const ValueKey('menu'),
                    onViewProfile: _viewProfile,
                    isOwnEntry: widget.isOwnEntry,
                    onReport: widget.isOwnEntry
                        ? () =>
                              Navigator.of(context).pop(_ownEntryReportAttempt)
                        : () => setState(() => _showReasons = true),
                  ),
          ),
        ],
      ),
    );
  }
}

class _ReportMenu extends StatelessWidget {
  const _ReportMenu({
    super.key,
    required this.onViewProfile,
    required this.onReport,
    required this.isOwnEntry,
  });

  final VoidCallback onViewProfile;
  final VoidCallback onReport;
  final bool isOwnEntry;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _MenuRow(
          icon: Icons.person_outline,
          label: context.l10n.profileViewLabel,
          color: AppColors.textPrimary,
          onTap: onViewProfile,
        ),
        _MenuRow(
          icon: Icons.flag_outlined,
          label: context.l10n.reportActionLabel,
          // 본인 entry → 시각적으로 비활성. 탭은 받되 토스트만 띄움.
          color: isOwnEntry ? AppColors.mutedText : AppColors.textPrimary,
          onTap: onReport,
        ),
        const SizedBox(height: 4),
      ],
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14.r),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 16),
        child: Row(
          children: [
            Icon(icon, size: 22.sp, color: color),
            SizedBox(width: 12.w),
            Text(
              label,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReasonList extends StatelessWidget {
  const _ReasonList({super.key, required this.onSelected});

  final ValueChanged<ReportReason> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 8.w),
          child: Text(
            context.l10n.reportReasonSheetTitle,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 8),
        for (final reason in ReportReason.values)
          InkWell(
            onTap: () => onSelected(reason),
            borderRadius: BorderRadius.circular(12.r),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _reasonLabel(context, reason),
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    size: 20.sp,
                    color: AppColors.mutedText,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
