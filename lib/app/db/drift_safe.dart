import 'package:flutter/foundation.dart';

/// drift write 보호용 — 1 회 즉시 재시도. 일시적 락 경합/I-O 끼임 흡수.
/// 두 번째도 실패하면 자연 복구 경로 (TTL refresh, doc-없음 cleanup, 다음 동기화
/// 등) 에 맡기고 throw 하지 않음.
class DriftSafe {
  const DriftSafe._();

  static Future<void> run(String desc, Future<void> Function() op) async {
    try {
      await op();
    } catch (error, stackTrace) {
      debugPrint('$desc: drift write failed (1st attempt): $error');
      debugPrintStack(stackTrace: stackTrace);
      try {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        await op();
        debugPrint('$desc: drift write succeeded on retry');
      } catch (retryError, retryStackTrace) {
        debugPrint('$desc: drift write failed on retry: $retryError');
        debugPrintStack(stackTrace: retryStackTrace);
      }
    }
  }
}
