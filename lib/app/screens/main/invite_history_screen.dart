import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../l10n/app_date_formatter.dart';
import '../../l10n/l10n.dart';
import '../../models/invite_history_item.dart';
import '../../providers/app_providers.dart';
import '../../widgets/app_loading_overlay.dart';

class InviteHistoryScreen extends ConsumerWidget {
  const InviteHistoryScreen({super.key});

  String _formatDate(BuildContext context, DateTime value) {
    return context.dateFormatter.formatMediumDate(value);
  }

  String _statusLabel(BuildContext context, InviteHistoryItem item) {
    return switch (item.targetStatus) {
      'blocked' => context.l10n.accountStatusBlocked,
      _ => context.l10n.accountStatusActive,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(context.l10n.inviteHistoryTitle),
      ),
      body: SafeArea(
        child: FutureBuilder<List<InviteHistoryItem>>(
          future: ref.read(inviteCodeServiceProvider).fetchInviteHistory(),
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(
                child: AppLoadingIndicator(showProgressLabel: false),
              );
            }

            final items = snapshot.data ?? const <InviteHistoryItem>[];
            if (items.isEmpty) {
              return Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20.w),
                  child: Text(
                    context.l10n.inviteHistoryEmptyMessage,
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }

            return ListView.separated(
              padding: EdgeInsets.fromLTRB(20.w, 12, 20.w, 120),
              itemBuilder: (context, index) {
                final item = items[index];
                return Container(
                  padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFFFF),
                    borderRadius: BorderRadius.circular(18.r),
                    border: Border.all(color: const Color(0xFFD7DDD2)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.targetUid.trim().isNotEmpty
                                  ? item.targetUid
                                  : context
                                        .l10n
                                        .localJournalCommentAuthorAnonymous,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _formatDate(context, item.createdAt),
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: const Color(0xFF707789)),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Text(
                        _statusLabel(context, item),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: item.targetStatus == 'blocked'
                              ? const Color(0xFFB85E3B)
                              : const Color(0xFF6B8A7A),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                );
              },
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemCount: items.length,
            );
          },
        ),
      ),
    );
  }
}
