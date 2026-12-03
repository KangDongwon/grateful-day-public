import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../l10n/app_date_formatter.dart';
import '../../l10n/l10n.dart';
import '../../models/journal_entry.dart';
import '../../providers/app_providers.dart';
import '../../widgets/extend_public_period.dart';
import '../../widgets/styled_read_only_text_field.dart';

const _kBgColor = Color(0xFFF5EFE4);
const _kBrownStrong = Color(0xFF7B6553);
const _kBrownMuted = Color(0xFF715E47);
const _kBrown = Color(0xFF8C7663);

class ExpiringEntryScreen extends ConsumerWidget {
  const ExpiringEntryScreen({super.key, required this.entry});

  final JournalEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final dewBalance = ref.watch(currentUserDewBalanceProvider).asData?.value;

    return Scaffold(
      backgroundColor: _kBgColor,
      appBar: AppBar(
        backgroundColor: _kBgColor,
        surfaceTintColor: _kBgColor,
        centerTitle: true,
        title: Text(
          l10n.expiringEntryScreenTitle,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: _kBrownStrong,
            fontWeight: FontWeight.w700,
          ),
        ),
        iconTheme: const IconThemeData(color: _kBrownMuted),
      ),
      body: Padding(
        padding: EdgeInsets.fromLTRB(16.w, 20, 16.w, 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _EntryCard(entry: entry)),
            const SizedBox(height: 10),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 10.w),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('🌿', style: TextStyle(fontSize: 14, height: 1.6)),
                  const SizedBox(width: 2),
                  Expanded(
                    child: Text(
                      l10n.expiringEntryScreenMessage,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: _kBrownMuted,
                        height: 1.6,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: ColoredBox(
        color: _kBgColor,
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20.w, 12, 20.w, 16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: _kBrown,
                  foregroundColor: Colors.white,
                ),
                onPressed: dewBalance == null
                    ? null
                    : () => showExtendPublicPeriodFlow(
                        context,
                        dewBalance: dewBalance,
                        entry: entry,
                      ),
                child: Text(l10n.expiringEntryScreenButton),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({required this.entry});

  final JournalEntry entry;

  @override
  Widget build(BuildContext context) {
    final dateLabel = context.dateFormatter.formatMonthDayWeekdayTime(
      entry.writtenAt,
    );

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(14.w, 20, 14.w, 20),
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
          Text(
            dateLabel,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: const Color(0xFF715E47),
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 2),
          Container(
            width: double.infinity,
            height: 1,
            color: const Color(0xFFB39B7D),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: SingleChildScrollView(
              child: StyledReadOnlyTextField(
                text: entry.content,
                styleRanges: entry.contentStyleRanges,
                maxLines: null,
                fillColor: const Color(0xFFF7F0E4),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  height: 1.85,
                  color: const Color(0xFF3E3428),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
