import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:url_launcher/url_launcher.dart';

import '../providers/app_providers.dart';
import '../theme/app_theme.dart';

/// 강제 업데이트 화면. minRequiredBuild 미만 빌드에서 다른 모든 navigation 위에
/// 덮어씌워 사용자가 스토어로만 이동하도록 강제. dismiss 불가.
class ForceUpdateScreen extends ConsumerWidget {
  const ForceUpdateScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(appRuntimeConfigProvider).asData?.value;
    final storeUrl = _resolveStoreUrl(
      androidUrl: config?.androidStoreUrl ?? '',
      iosUrl: config?.iosStoreUrl ?? '',
    );

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 32.w),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(
                  Icons.system_update_rounded,
                  size: 64,
                  color: AppColors.primary,
                ),
                const SizedBox(height: 24),
                Text(
                  '업데이트가 필요해요',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '계속 사용하려면 최신 버전으로 업데이트 해주세요.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.mutedText,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 32),
                FilledButton(
                  onPressed: storeUrl.isEmpty
                      ? null
                      : () => _openStore(context, storeUrl),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('지금 업데이트'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _resolveStoreUrl({
    required String androidUrl,
    required String iosUrl,
  }) {
    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS:
        return iosUrl;
      case TargetPlatform.android:
        return androidUrl;
      default:
        return '';
    }
  }

  Future<void> _openStore(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('스토어를 열 수 없어요')));
    }
  }
}
