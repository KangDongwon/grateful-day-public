import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../l10n/l10n.dart';
import '../providers/app_providers.dart';
import '../theme/app_theme.dart';
import 'dew_drop_icon.dart';

Future<void> showDewIapBottomSheet({required BuildContext context}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const DewIapBottomSheet(),
  );
}

class DewIapBottomSheet extends ConsumerWidget {
  const DewIapBottomSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(dewIapProductsProvider);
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
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFD8D8D8),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Text(
              context.l10n.dewIapSheetTitle,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 20),
            productsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: CircularProgressIndicator(),
              ),
              error: (e, _) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  context.l10n.dewIapSheetLoadFailed,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: AppColors.mutedText),
                ),
              ),
              data: (products) {
                if (products.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      context.l10n.dewIapSheetEmpty,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.mutedText,
                      ),
                    ),
                  );
                }
                return Column(
                  children: [
                    for (final product in products) ...[
                      _DewProductRow(product: product),
                      const SizedBox(height: 10),
                    ],
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _DewProductRow extends ConsumerWidget {
  const _DewProductRow({required this.product});

  final ProductDetails product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: EdgeInsets.fromLTRB(16.w, 6, 16.w, 6),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF6FB),
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Row(
        children: [
          const DewDropIcon(size: 24),
          SizedBox(width: 6.w),
          Text(
            product.title.isEmpty ? product.id : product.title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: const Color(0xFF2F6C90),
            ),
          ),
          Spacer(),
          FilledButton(
            onPressed: () async {
              final uid = ref
                  .read(currentUserProfileProvider)
                  .asData
                  ?.value
                  ?.uid;
              if (uid == null) return;

              final notifier = ref.read(dewIapUiStateProvider.notifier);
              final service = ref.read(dewIapServiceProvider);

              notifier.state = DewIapUiState(
                progress: DewIapProgress.confirming,
                message: context.l10n.dewIapPreparingPurchase,
              );

              await service.buy(product: product, uid: uid);

              if (context.mounted) Navigator.of(context).pop();
            },
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF3D8FB9),
              padding: EdgeInsets.symmetric(horizontal: 18.w),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10.r),
              ),
            ),
            child: Text(
              product.price,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
