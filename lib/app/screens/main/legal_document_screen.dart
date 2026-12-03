import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../l10n/l10n.dart';
import '../../providers/app_providers.dart';
import '../../services/legal_document_service.dart';
import '../../widgets/app_loading_overlay.dart';

class LegalDocumentScreen extends ConsumerWidget {
  const LegalDocumentScreen({super.key, required this.type});

  final LegalDocumentType type;

  String _title(BuildContext context) {
    return switch (type) {
      LegalDocumentType.termsOfService => context.l10n.termsOfServiceButton,
      LegalDocumentType.privacyPolicy => context.l10n.privacyPolicyButton,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final languageCode = Localizations.localeOf(context).languageCode;
    return Scaffold(
      appBar: AppBar(centerTitle: true, title: Text(_title(context))),
      body: FutureBuilder<String?>(
        future: ref
            .read(legalDocumentServiceProvider)
            .getDocumentUrl(type: type, languageCode: languageCode),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: AppLoadingIndicator(showProgressLabel: false),
            );
          }
          final url = snapshot.data;
          if (snapshot.hasError || url == null || url.isEmpty) {
            return Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.w),
                child: Text(
                  context.l10n.legalDocumentLoadFailedMessage,
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          final controller = WebViewController()
            ..setJavaScriptMode(JavaScriptMode.unrestricted)
            ..loadRequest(Uri.parse(url));
          return SafeArea(child: WebViewWidget(controller: controller));
        },
      ),
    );
  }
}
